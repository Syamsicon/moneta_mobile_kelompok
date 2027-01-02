import 'dart:async';

import 'package:get/get.dart';

import '../models/auth_user.dart';
import '../models/transaction_model.dart';
import '../models/transaction_summary_model.dart';
import '../network/api_exception.dart';
import '../routes/app_routes.dart';
import '../services/auth_service.dart';
import '../services/planning_service.dart';
import '../services/transaction_service.dart';

class DashboardController extends GetxController {
  final TransactionService? _injectedService;
  final PlanningService? _injectedPlanningService;

  DashboardController({
    TransactionService? service,
    PlanningService? planningService,
  }) : _injectedService = service,
       _injectedPlanningService = planningService;

  late final TransactionService _service =
      _injectedService ??
      (Get.isRegistered<TransactionService>()
          ? Get.find<TransactionService>()
          : TransactionService());

  late final PlanningService _planningService =
      _injectedPlanningService ??
      (Get.isRegistered<PlanningService>()
          ? Get.find<PlanningService>()
          : PlanningService());

  static const List<String> _days = [
    'Senin',
    'Selasa',
    'Rabu',
    'Kamis',
    'Jumat',
    'Sabtu',
    'Minggu',
  ];

  static const List<String> _months = [
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];

  static const List<String> _shortMonths = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];

  static String formatIndonesianDate(DateTime date) {
    final dayName = _days[date.weekday - 1];
    final monthName = _months[date.month - 1];
    return '$dayName, ${date.day} $monthName ${date.year}';
  }

  // Profil
  final userName = ''.obs;
  final currentDate = formatIndonesianDate(DateTime.now()).obs;
  final userInitial = ''.obs;

  // Navigasi (dipakai MonetaBottomNav lewat parameter currentIndex)
  final selectedNavIndex = 0.obs;

  final transactions = <TransactionModel>[].obs;
  final summary = Rxn<TransactionSummaryModel>();
  final isLoading = false.obs;
  final isUsingDummyData = false.obs;
  final errorMessage = RxnString();
  Worker? _authUserWorker;
  Worker? _activePlanWorker;

  DateTime get activeMonth {
    final periodStart = summary.value?.periodStartDate;
    if (periodStart != null) return periodStart;
    DateTime? latest;
    for (final t in transactions) {
      final dt = t.parsedDate;
      if (dt != null && (latest == null || dt.isAfter(latest))) {
        latest = dt;
      }
    }
    return latest ?? DateTime.now();
  }

  String get bulanLabel => _months[activeMonth.month - 1];
  String get bulanLabelShort => _shortMonths[activeMonth.month - 1];

  List<TransactionModel> get _activeMonthTransactions {
    final anchor = activeMonth;
    return transactions.where((t) {
      final dt = t.parsedDate;
      return dt != null && dt.year == anchor.year && dt.month == anchor.month;
    }).toList();
  }

  // Saldo & arus kas bulan aktif (prioritaskan hasil `GET /transactions/summary`)
  double get masuk =>
      summary.value?.totalIncome ??
      _activeMonthTransactions
          .where((t) => t.amount > 0)
          .fold(0.0, (sum, t) => sum + t.amount);

  double get keluar =>
      summary.value?.totalExpense ??
      _activeMonthTransactions
          .where((t) => t.amount < 0)
          .fold(0.0, (sum, t) => sum + t.amount.abs());

  double get selisihBulan => summary.value?.netBalance ?? (masuk - keluar);

  double get totalSaldo =>
      summary.value?.overallBalance ??
      transactions.fold(0.0, (sum, t) => sum + t.amount);

  // Rencana vs Realita (prioritaskan `budget_comparison` dari `/transactions/summary`)
  double get rencana =>
      summary.value?.budgetComparison?.plannedTotal ??
      _planningService.activePlanning?.totalAlokasi ??
      0.0;

  double get realita =>
      summary.value?.budgetComparison?.actualExpense ?? keluar;

  bool get isOverBudget => rencana > 0 && realita > rencana;

  double get realitaFraction =>
      rencana <= 0 ? 0.0 : (realita / rencana).clamp(0.0, 1.0);

  int get realitaPercent {
    final serverUsage = summary.value?.budgetComparison?.usagePercentage;
    if (serverUsage != null && rencana > 0) {
      return serverUsage.round();
    }
    return rencana <= 0 ? 0 : ((realita / rencana) * 100).round();
  }

  @override
  void onInit() {
    super.onInit();
    currentDate.value = formatIndonesianDate(DateTime.now());
    if (Get.isRegistered<AuthService>()) {
      final authService = Get.find<AuthService>();
      _authUserWorker = ever<AuthUser?>(authService.user, _updateUserHeader);
      _updateUserHeader(authService.user.value);
    }
    _activePlanWorker = ever<String?>(_planningService.activePlanningId, (
      planId,
    ) {
      if (planId != null && planId.isNotEmpty) {
        unawaited(loadSummary(budgetPlanId: planId));
      }
    });
    unawaited(_loadInitialData());
  }

  Future<void> _loadInitialData() async {
    await Future.wait([loadTransactions(), loadActivePlan()]);
    await loadSummary(budgetPlanId: _planningService.activePlanning?.id);
  }

  /// Memuat perencanaan aktif untuk kartu Rencana | Realita.
  Future<void> loadActivePlan({List<dynamic>? testPayload}) async {
    if (testPayload == null && _planningService.plannings.isNotEmpty) return;
    try {
      await _planningService.fetchPlannings(testPayload: testPayload);
    } catch (_) {
      // Biarkan rencana bernilai 0 jika perencanaan belum tersedia.
    }
  }

  /// Memuat ringkasan transaksi dari `GET /transactions/summary` untuk bulan aktif.
  Future<void> loadSummary({
    DateTime? startDate,
    DateTime? endDate,
    String? budgetPlanId,
    Map<String, dynamic>? testPayload,
  }) async {
    final now = DateTime.now();
    final effectiveStart = startDate ?? DateTime(now.year, now.month, 1);
    final effectiveEnd = endDate ?? DateTime(now.year, now.month + 1, 0);
    final effectivePlanId = budgetPlanId ?? _planningService.activePlanning?.id;

    try {
      final result = await _service.fetchSummary(
        startDate: effectiveStart,
        endDate: effectiveEnd,
        budgetPlanId: effectivePlanId,
        testPayload: testPayload,
      );
      summary.value = result;
    } on ApiException catch (e) {
      if (e.isUnauthorized) {
        summary.value = null;
        errorMessage.value = 'Sesi berakhir, silakan login ulang';
      }
    } catch (_) {
      // Biarkan fallback kalkulasi lokal jika summary gagal dimuat.
    }
  }

  void _updateUserHeader(AuthUser? user) {
    if (user == null) {
      userName.value = '';
      userInitial.value = '';
      return;
    }
    final trimmed = user.username.trim();
    userName.value = trimmed;
    userInitial.value = trimmed.isEmpty
        ? ''
        : trimmed.substring(0, trimmed.length > 1 ? 2 : 1).toUpperCase();
  }

  @override
  void onClose() {
    _authUserWorker?.dispose();
    _activePlanWorker?.dispose();
    super.onClose();
  }

  /// Memuat daftar transaksi melalui [TransactionService].
  Future<void> loadTransactions({
    Map<String, dynamic>? query,
    List<dynamic>? testPayload,
  }) async {
    isLoading.value = true;
    errorMessage.value = null;
    try {
      final result = await _service.fetchTransactions(
        query: query,
        testPayload: testPayload,
      );
      transactions.assignAll(result.transactions);
      isUsingDummyData.value = result.isFallbackDummy;
    } on ApiException catch (e) {
      if (e.isUnauthorized) {
        transactions.clear();
        summary.value = null;
        isUsingDummyData.value = false;
        errorMessage.value = 'Sesi berakhir, silakan login ulang';
      } else {
        errorMessage.value = e.message;
      }
    } catch (_) {
      errorMessage.value = 'Gagal memuat data transaksi';
    } finally {
      isLoading.value = false;
    }
  }

  /// Memuat daftar transaksi langsung dari payload JSON mentah (untuk pengujian).
  void loadFromPayload(List<dynamic> payload) {
    summary.value = null;
    transactions.assignAll(_service.parseTransactionList(payload));
    isUsingDummyData.value = false;
    errorMessage.value = null;
  }

  void onSettingsClick() => Get.toNamed(AppRoutes.setelan);
  void onQuickAddClick() => Get.toNamed(AppRoutes.pencatatan);
}
