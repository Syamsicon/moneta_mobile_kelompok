import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../models/kategori_catalog.dart';
import '../models/kategori_model.dart';
import '../models/transaction_model.dart';
import '../network/api_exception.dart';
import '../services/transaction_service.dart';
import '../widgets/app_snackbar.dart';
import 'dashboard_controller.dart';

class ExpenseCategorySummary {
  final String category;
  final double amount;
  final double percentage;
  final Color color;

  const ExpenseCategorySummary({
    required this.category,
    required this.amount,
    required this.percentage,
    required this.color,
  });
}

class RiwayatController extends GetxController {
  final TransactionService? _injectedService;

  RiwayatController({TransactionService? service}) : _injectedService = service;

  TransactionService get _service =>
      _injectedService ??
      (Get.isRegistered<TransactionService>()
          ? Get.find<TransactionService>()
          : TransactionService());

  final selectedNavIndex = 0.obs; // 0 = Riwayat, 1 = Dashboard, 2 = Alokasi
  final transactions = <TransactionModel>[].obs;
  final selectedDateRange = Rxn<DateTimeRange>();
  final selectedTypeFilter = Rxn<KategoriType>();
  final isLoading = false.obs;
  final isUsingDummyData = false.obs;
  final errorMessage = RxnString();

  @override
  void onInit() {
    super.onInit();
    loadTransactions();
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
      errorMessage.value = 'Gagal memuat riwayat transaksi';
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

  /// Menghapus transaksi melalui [TransactionService] dan menyinkronkan state.
  Future<bool> deleteTransaction(String transactionId) async {
    errorMessage.value = null;
    try {
      await _service.deleteTransaction(transactionId);
      transactions.removeWhere((t) => t.id == transactionId);
      if (Get.isRegistered<DashboardController>()) {
        Get.find<DashboardController>()
            .transactions
            .removeWhere((t) => t.id == transactionId);
      }
      return true;
    } on ApiException catch (e) {
      errorMessage.value = e.isUnauthorized
          ? 'Sesi berakhir, silakan login ulang'
          : e.message;
      return false;
    } catch (_) {
      errorMessage.value = 'Gagal menghapus transaksi';
      return false;
    }
  }

  void setDateRange(DateTimeRange? range, {bool fetchFromApi = false}) {
    selectedDateRange.value = range;
    if (fetchFromApi) {
      loadTransactions(query: activeDateQuery);
    }
  }

  void clearDateRange({bool fetchFromApi = false}) {
    setDateRange(null, fetchFromApi: fetchFromApi);
  }

  void setTypeFilter(KategoriType? type) {
    selectedTypeFilter.value = type;
  }

  Map<String, dynamic>? get activeDateQuery {
    final range = selectedDateRange.value;
    if (range == null) return null;
    String fmt(DateTime d) {
      final y = d.year.toString().padLeft(4, '0');
      final m = d.month.toString().padLeft(2, '0');
      final day = d.day.toString().padLeft(2, '0');
      return '$y-$m-$day';
    }

    final rawStart = _dateOnly(range.start);
    final rawEnd = _dateOnly(range.end);
    final start = rawStart.isAfter(rawEnd) ? rawEnd : rawStart;
    final end = rawStart.isAfter(rawEnd) ? rawStart : rawEnd;
    return {
      'start_date': fmt(start),
      'end_date': fmt(end),
    };
  }

  DateTimeRange? get defaultPickerDateRange {
    DateTime? earliest;
    DateTime? latest;
    for (final t in transactions) {
      final dt = t.parsedDate;
      if (dt == null) continue;
      final d = _dateOnly(dt);
      if (earliest == null || d.isBefore(earliest)) earliest = d;
      if (latest == null || d.isAfter(latest)) latest = d;
    }
    if (earliest == null || latest == null) return null;
    return DateTimeRange(start: earliest, end: latest);
  }

  DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  List<TransactionModel> get _dateFilteredTransactions {
    final range = selectedDateRange.value;
    if (range == null) return transactions.toList();

    final rawStart = _dateOnly(range.start);
    final rawEnd = _dateOnly(range.end);
    final start = rawStart.isAfter(rawEnd) ? rawEnd : rawStart;
    final end = rawStart.isAfter(rawEnd) ? rawStart : rawEnd;

    return transactions.where((t) {
      final dt = t.parsedDate;
      if (dt == null) return false;
      final d = _dateOnly(dt);
      return !d.isBefore(start) && !d.isAfter(end);
    }).toList();
  }

  List<TransactionModel> get filteredTransactions {
    final byDate = _dateFilteredTransactions;
    final typeFilter = selectedTypeFilter.value;
    if (typeFilter == null) return byDate;
    return byDate.where((t) => t.transactionType == typeFilter).toList();
  }

  double get totalExpense {
    return _dateFilteredTransactions
        .where((t) => t.amount < 0)
        .fold(0.0, (sum, t) => sum + t.amount.abs());
  }

  List<ExpenseCategorySummary> get expenseDistribution {
    final expenses =
        _dateFilteredTransactions.where((t) => t.amount < 0).toList();
    if (expenses.isEmpty) return [];

    final grouped = <String, double>{};
    for (final t in expenses) {
      final kategori = KategoriCatalog.byId(t.kategoriId);
      grouped[kategori.id] = (grouped[kategori.id] ?? 0) + t.amount.abs();
    }

    final total = grouped.values.fold(0.0, (sum, v) => sum + v);
    if (total <= 0) return [];

    final sorted = grouped.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final displayEntries = <MapEntry<String, double>>[];
    if (sorted.length <= 4) {
      displayEntries.addAll(sorted);
    } else {
      final nonLainnya = sorted
          .where((e) => e.key != KategoriCatalog.lainnya.id)
          .toList();
      final topThree = nonLainnya.take(3).toList();
      final topIds = topThree.map((e) => e.key).toSet();
      final othersTotal = sorted
          .where((e) => !topIds.contains(e.key))
          .fold(0.0, (sum, entry) => sum + entry.value);

      displayEntries.addAll(topThree);
      if (othersTotal > 0) {
        displayEntries.add(MapEntry(KategoriCatalog.lainnya.id, othersTotal));
      }
    }

    return displayEntries.map((entry) {
      final kategori = KategoriCatalog.byId(entry.key);
      return ExpenseCategorySummary(
        category: kategori.name,
        amount: entry.value,
        percentage: (entry.value / total) * 100,
        color: kategori.color,
      );
    }).toList();
  }

  String get rangeBadgeLabel {
    final range = selectedDateRange.value;
    if (range == null) return 'Semua';

    const months = [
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
    const shortMonths = [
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

    final rawStart = _dateOnly(range.start);
    final rawEnd = _dateOnly(range.end);
    final start = rawStart.isAfter(rawEnd) ? rawEnd : rawStart;
    final end = rawStart.isAfter(rawEnd) ? rawStart : rawEnd;

    if (start == end) {
      return '${start.day} ${shortMonths[start.month - 1]}';
    }

    final lastDayOfMonth = DateTime(start.year, start.month + 1, 0).day;
    if (start.year == end.year &&
        start.month == end.month &&
        start.day == 1 &&
        end.day == lastDayOfMonth) {
      return months[start.month - 1];
    }

    if (start.year != end.year) {
      final startLabel =
          '${start.day} ${shortMonths[start.month - 1]} ${start.year}';
      final endLabel = '${end.day} ${shortMonths[end.month - 1]} ${end.year}';
      return '$startLabel - $endLabel';
    }

    final startLabel = '${start.day} ${shortMonths[start.month - 1]}';
    final endLabel = '${end.day} ${shortMonths[end.month - 1]}';
    return '$startLabel - $endLabel';
  }

  void changeNavIndex(int index) {
    selectedNavIndex.value = index;
  }

  void onSettingsClick() {
    AppSnackbar.info('Pengaturan', 'Fitur pengaturan segera hadir');
  }

  void onQuickAddClick() {
    AppSnackbar.info('Quick Add', 'Fitur Quick Add segera hadir');
  }
}
