import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../models/transaction_model.dart';
import '../theme/app_colors.dart';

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
  final selectedNavIndex = 0.obs; // 0 = Riwayat, 1 = Dashboard, 2 = Alokasi
  final transactions = <TransactionModel>[].obs;
  final selectedDateRange = Rxn<DateTimeRange>();

  @override
  void onInit() {
    super.onInit();
    // Data dummy lokal (belum terintegrasi dengan sumber data transaksi global).
    final dummy = <List<dynamic>>[
      ['Kopi Kenangan', '2026-10-30', 'makan_minum', -28000.0],
      ['GoRide Kantor', '2026-10-29', 'transportasi', -18500.0],
      ['Superindo Groceries', '2026-10-28', 'lainnya', -185000.0],
      ['Spotify Family', '2026-10-27', 'hiburan', -86900.0],
      ['Warteg Bahari', '2026-10-26', 'makan_minum', -24000.0],
      ['Top Up E-Money', '2026-10-25', 'transportasi', -100000.0],
    ];
    transactions.assignAll([
      for (var i = 0; i < dummy.length; i++)
        TransactionModel(
          id: '${i + 1}',
          merchantName: dummy[i][0] as String,
          date: dummy[i][1] as String,
          kategoriId: dummy[i][2] as String,
          amount: dummy[i][3] as double,
          location: ''
        ),
    ]);
  }

  void setDateRange(DateTimeRange? range) {
    selectedDateRange.value = range;
  }

  DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  List<TransactionModel> get filteredTransactions {
    final range = selectedDateRange.value;
    if (range == null) return transactions.toList();

    final start = _dateOnly(range.start);
    final end = _dateOnly(range.end);

    return transactions.where((t) {
      final dt = t.parsedDate;
      if (dt == null) return false;
      final d = _dateOnly(dt);
      return !d.isBefore(start) && !d.isAfter(end);
    }).toList();
  }

  double get totalExpense {
    return filteredTransactions
        .where((t) => t.amount < 0)
        .fold(0.0, (sum, t) => sum + t.amount.abs());
  }

  List<ExpenseCategorySummary> get expenseDistribution {
    final expenses = filteredTransactions.where((t) => t.amount < 0).toList();
    if (expenses.isEmpty) return [];

    final grouped = <String, double>{};
    for (final t in expenses) {
      final rawCategory = (t.kategoriId != null && t.kategoriId!.isNotEmpty)
          ? t.kategoriId!
          : t.location;
      grouped[rawCategory] = (grouped[rawCategory] ?? 0) + t.amount.abs();
    }

    final total = grouped.values.fold(0.0, (sum, v) => sum + v);
    if (total <= 0) return [];

    final sorted = grouped.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final displayEntries = <MapEntry<String, double>>[];
    if (sorted.length <= 4) {
      displayEntries.addAll(sorted);
    } else {
      displayEntries.addAll(sorted.take(3));
      final othersTotal = sorted
          .skip(3)
          .fold(0.0, (sum, entry) => sum + entry.value);
      displayEntries.add(MapEntry('Lain-lain', othersTotal));
    }

    return [
      for (var i = 0; i < displayEntries.length; i++)
        ExpenseCategorySummary(
          category: displayEntries[i].key,
          amount: displayEntries[i].value,
          percentage: (displayEntries[i].value / total) * 100,
          color: _colorForCategory(displayEntries[i].key, i),
        ),
    ];
  }

  Color _colorForCategory(String category, int index) {
    final lower = category.toLowerCase();
    if (lower.contains('makan')) return AppColors.chartMakan;
    if (lower.contains('transport')) return AppColors.chartTransport;
    if (lower.contains('langganan')) return AppColors.chartLangganan;
    if (lower.contains('kebutuhan') || lower.contains('lain')) {
      return AppColors.chartLain;
    }

    const palette = [
      AppColors.chartLain,
      AppColors.chartMakan,
      AppColors.chartTransport,
      AppColors.chartLangganan,
    ];
    return palette[index % palette.length];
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

    if (range.start.year == range.end.year &&
        range.start.month == range.end.month) {
      return months[range.start.month - 1];
    }

    final startLabel = '${range.start.day} ${shortMonths[range.start.month - 1]}';
    final endLabel = '${range.end.day} ${shortMonths[range.end.month - 1]}';
    return '$startLabel - $endLabel';
  }

  void changeNavIndex(int index) {
    selectedNavIndex.value = index;
  }

  void onSettingsClick() {
    Get.snackbar('Pengaturan', 'Fitur pengaturan segera hadir');
  }

  void onQuickAddClick() {
    Get.snackbar('Quick Add', 'Fitur Quick Add segera hadir');
  }
}
