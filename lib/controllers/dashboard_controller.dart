import 'package:get/get.dart';

import '../models/transaction_model.dart';
import '../models/auth_user.dart';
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
  })  : _injectedService = service,
        _injectedPlanningService = planningService;

  late final TransactionService _service = _injectedService ??
      (Get.isRegistered<TransactionService>()
          ? Get.find<TransactionService>()
          : TransactionService());

  late final PlanningService _planningService = _injectedPlanningService ??
      (Get.isRegistered<PlanningService>()
          ? Get.find<PlanningService>()
          : PlanningService());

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

  // Profil
  final userName = 'Sutarman, T'.obs;
  final currentDate = 'Kamis, 13 November 2026'.obs;
  final userInitial = 'ST'.obs;

  // Navigasi (dipakai MonetaBottomNav lewat parameter currentIndex)
  final selectedNavIndex = 0.obs;

  final transactions = <TransactionModel>[].obs;
  final isLoading = false.obs;
  final isUsingDummyData = false.obs;
  final errorMessage = RxnString();
  Worker? _authUserWorker;

  DateTime get activeMonth {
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

  // Saldo & arus kas bulan aktif (reaktif dari daftar transaksi)
  double get masuk => _activeMonthTransactions
      .where((t) => t.amount > 0)
      .fold(0.0, (sum, t) => sum + t.amount);

  double get keluar => _activeMonthTransactions
      .where((t) => t.amount < 0)
      .fold(0.0, (sum, t) => sum + t.amount.abs());

  double get selisihBulan => masuk - keluar;

  double get totalSaldo =>
      transactions.fold(0.0, (sum, t) => sum + t.amount);

  // Rencana vs Realita (terhubung ke PlanningService aktif & transaksi bulan aktif)
  double get rencana => _planningService.activePlanning?.totalAlokasi ?? 0.0;
  double get realita => keluar;

  bool get isOverBudget => rencana > 0 && realita > rencana;

  double get realitaFraction =>
      rencana <= 0 ? 0.0 : (realita / rencana).clamp(0.0, 1.0);

  int get realitaPercent =>
      rencana <= 0 ? 0 : ((realita / rencana) * 100).round();

  DateTime get activeMonth {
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

  // Saldo & arus kas bulan aktif (reaktif dari daftar transaksi)
  double get masuk => _activeMonthTransactions
      .where((t) => t.amount > 0)
      .fold(0.0, (sum, t) => sum + t.amount);

  double get keluar => _activeMonthTransactions
      .where((t) => t.amount < 0)
      .fold(0.0, (sum, t) => sum + t.amount.abs());

  double get selisihBulan => masuk - keluar;

  double get totalSaldo =>
      transactions.fold(0.0, (sum, t) => sum + t.amount);

  // Rencana vs Realita (terhubung ke PlanningService aktif & transaksi bulan aktif)
  double get rencana => _planningService.activePlanning?.totalAlokasi ?? 0.0;
  double get realita => keluar;

  bool get isOverBudget => rencana > 0 && realita > rencana;

  double get realitaFraction =>
      rencana <= 0 ? 0.0 : (realita / rencana).clamp(0.0, 1.0);

  int get realitaPercent =>
      rencana <= 0 ? 0 : ((realita / rencana) * 100).round();

  @override
  void onInit() {
    super.onInit();
    if (Get.isRegistered<AuthService>()) {
      final authService = Get.find<AuthService>();
      _authUserWorker = ever<AuthUser?>(authService.user, _updateUserHeader);
      _updateUserHeader(authService.user.value);
    }
    loadTransactions();
    loadActivePlan();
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

  void _updateUserHeader(AuthUser? user) {
    if (user == null) return;
    userName.value = user.username;
    userInitial.value = user.username
        .substring(0, user.username.length > 1 ? 2 : 1)
        .toUpperCase();
  }

  @override
  void onClose() {
    _authUserWorker?.dispose();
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
    transactions.assignAll(_service.parseTransactionList(payload));
    isUsingDummyData.value = false;
    errorMessage.value = null;
  }

  void onSettingsClick() => Get.toNamed(AppRoutes.setelan);
  void onQuickAddClick() => Get.toNamed(AppRoutes.pencatatan);
}
