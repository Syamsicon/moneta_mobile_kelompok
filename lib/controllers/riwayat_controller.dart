import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../models/kategori_catalog.dart';
import '../models/kategori_model.dart';
import '../models/transaction_model.dart';
import '../models/transaction_summary_model.dart';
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
  static const int defaultPageSize = 50;

  final TransactionService? _injectedService;
  final int pageSize;

  RiwayatController({
    TransactionService? service,
    this.pageSize = defaultPageSize,
  }) : _injectedService = service;

  TransactionService get _service =>
      _injectedService ??
      (Get.isRegistered<TransactionService>()
          ? Get.find<TransactionService>()
          : TransactionService());

  final selectedNavIndex = 0.obs; // 0 = Riwayat, 1 = Dashboard, 2 = Alokasi
  final transactions = <TransactionModel>[].obs;
  final summary = Rxn<TransactionSummaryModel>();
  final selectedDateRange = Rxn<DateTimeRange>();
  final selectedTypeFilter = Rxn<KategoriType>();
  final isLoading = false.obs;
  final isLoadingMore = false.obs;
  final hasMore = false.obs;
  final isUsingDummyData = false.obs;
  final errorMessage = RxnString();

  int _currentOffset = 0;

  @override
  void onInit() {
    super.onInit();
    unawaited(loadTransactions());
    unawaited(loadSummary());
  }

  /// Memuat halaman pertama daftar transaksi melalui [TransactionService].
  Future<void> loadTransactions({
    Map<String, dynamic>? query,
    List<dynamic>? testPayload,
  }) async {
    isLoading.value = true;
    errorMessage.value = null;
    _currentOffset = 0;
    try {
      final effectiveQuery = query ?? activeDateQuery;
      final result = await _service.fetchTransactions(
        query: effectiveQuery,
        limit: pageSize,
        offset: 0,
        append: false,
        testPayload: testPayload,
      );
      transactions.assignAll(result.transactions);
      _currentOffset = result.transactions.length;
      hasMore.value = result.hasMore;
      isUsingDummyData.value = result.isFallbackDummy;
    } on ApiException catch (e) {
      if (e.isUnauthorized) {
        transactions.clear();
        summary.value = null;
        hasMore.value = false;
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

  /// Memuat halaman transaksi berikutnya menggunakan `limit` & `offset`.
  Future<void> loadMoreTransactions() async {
    if (isLoading.value || isLoadingMore.value || !hasMore.value) return;

    isLoadingMore.value = true;
    errorMessage.value = null;
    try {
      final result = await _service.fetchTransactions(
        query: activeDateQuery,
        limit: pageSize,
        offset: _currentOffset,
        append: true,
      );
      final existingIds = transactions.map((t) => t.id).toSet();
      for (final tx in result.transactions) {
        if (existingIds.add(tx.id)) {
          transactions.add(tx);
        }
      }
      _currentOffset += result.transactions.length;
      hasMore.value = result.hasMore;
      isUsingDummyData.value = result.isFallbackDummy;
    } on ApiException catch (e) {
      errorMessage.value = e.isUnauthorized
          ? 'Sesi berakhir, silakan login ulang'
          : e.message;
    } catch (_) {
      errorMessage.value = 'Gagal memuat transaksi lainnya';
    } finally {
      isLoadingMore.value = false;
    }
  }

  /// Memuat ringkasan transaksi dari `GET /transactions/summary` sesuai rentang tanggal aktif.
  Future<void> loadSummary({Map<String, dynamic>? testPayload}) async {
    final range = _normalizedDateRange;
    try {
      final result = await _service.fetchSummary(
        startDate: range?.start,
        endDate: range?.end,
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

  /// Memuat daftar transaksi langsung dari payload JSON mentah (untuk pengujian).
  void loadFromPayload(List<dynamic> payload) {
    summary.value = null;
    transactions.assignAll(_service.parseTransactionList(payload));
    _currentOffset = transactions.length;
    hasMore.value = false;
    isUsingDummyData.value = false;
    errorMessage.value = null;
  }

  /// Menghapus transaksi melalui [TransactionService] dan menyinkronkan state.
  Future<bool> deleteTransaction(String transactionId) async {
    errorMessage.value = null;
    try {
      await _service.deleteTransaction(transactionId);
      transactions.removeWhere((t) => t.id == transactionId);
      _currentOffset = transactions.length;
      if (Get.isRegistered<DashboardController>()) {
        final dashboard = Get.find<DashboardController>();
        dashboard.transactions.removeWhere((t) => t.id == transactionId);
        unawaited(dashboard.loadSummary());
      }
      unawaited(loadSummary());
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
      unawaited(loadTransactions(query: activeDateQuery));
      unawaited(loadSummary());
    }
  }

  void clearDateRange({bool fetchFromApi = false}) {
    setDateRange(null, fetchFromApi: fetchFromApi);
  }

  void setTypeFilter(KategoriType? type) {
    selectedTypeFilter.value = type;
  }

  DateTimeRange? get _normalizedDateRange {
    final range = selectedDateRange.value;
    if (range == null) return null;
    final rawStart = _dateOnly(range.start);
    final rawEnd = _dateOnly(range.end);
    final start = rawStart.isAfter(rawEnd) ? rawEnd : rawStart;
    final end = rawStart.isAfter(rawEnd) ? rawStart : rawEnd;
    return DateTimeRange(start: start, end: end);
  }

  Map<String, dynamic>? get activeDateQuery {
    final range = _normalizedDateRange;
    if (range == null) return null;
    String fmt(DateTime d) {
      final y = d.year.toString().padLeft(4, '0');
      final m = d.month.toString().padLeft(2, '0');
      final day = d.day.toString().padLeft(2, '0');
      return '$y-$m-$day';
    }

    return {'start_date': fmt(range.start), 'end_date': fmt(range.end)};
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
    final range = _normalizedDateRange;
    if (range == null) return transactions.toList();

    return transactions.where((t) {
      final dt = t.parsedDate;
      if (dt == null) return false;
      final d = _dateOnly(dt);
      return !d.isBefore(range.start) && !d.isAfter(range.end);
    }).toList();
  }

  List<TransactionModel> get filteredTransactions {
    final byDate = _dateFilteredTransactions;
    final typeFilter = selectedTypeFilter.value;
    if (typeFilter == null) return byDate;
    return byDate.where((t) => t.transactionType == typeFilter).toList();
  }

  double get totalExpense {
    final serverSummary = summary.value;
    if (serverSummary != null) return serverSummary.totalExpense;
    return _dateFilteredTransactions
        .where((t) => t.amount < 0)
        .fold(0.0, (sum, t) => sum + t.amount.abs());
  }

  List<ExpenseCategorySummary> get expenseDistribution {
    final serverSummary = summary.value;
    if (serverSummary != null) {
      return _buildDistributionFromBreakdown(
        serverSummary.expenseByCategory,
        totalOverride: serverSummary.totalExpense,
      );
    }

    final expenses = _dateFilteredTransactions
        .where((t) => t.amount < 0)
        .toList();
    if (expenses.isEmpty) return [];

    final grouped = <String, double>{};
    for (final t in expenses) {
      final kategori = KategoriCatalog.byId(t.kategoriId);
      grouped[kategori.id] = (grouped[kategori.id] ?? 0) + t.amount.abs();
    }

    return _buildDistributionFromMap(grouped);
  }

  List<ExpenseCategorySummary> _buildDistributionFromBreakdown(
    List<ExpenseCategoryBreakdown> items, {
    required double totalOverride,
  }) {
    if (items.isEmpty || totalOverride <= 0) return [];
    final grouped = <String, double>{};
    for (final item in items) {
      if (item.totalAmount <= 0) continue;
      final kategori = KategoriCatalog.byId(item.categoryId);
      grouped[kategori.id] = (grouped[kategori.id] ?? 0) + item.totalAmount;
    }
    return _buildDistributionFromMap(grouped, totalOverride: totalOverride);
  }

  List<ExpenseCategorySummary> _buildDistributionFromMap(
    Map<String, double> grouped, {
    double? totalOverride,
  }) {
    final double total =
        totalOverride ?? grouped.values.fold<double>(0.0, (sum, v) => sum + v);
    if (total <= 0 || grouped.isEmpty) return [];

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
    final range = _normalizedDateRange;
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

    final start = range.start;
    final end = range.end;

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
