import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import '../controllers/riwayat_controller.dart';
import '../models/kategori_model.dart';
import '../routes/app_routes.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import '../widgets/bottom_nav_bar.dart';
import '../widgets/date_range_picker.dart';
import '../widgets/transaction_item.dart';

class RiwayatView extends GetView<RiwayatController> {
  const RiwayatView({super.key});

  String _formatRupiah(double amount) {
    final digits = amount.abs().toStringAsFixed(0);
    final withDots = digits.replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (m) => '.',
    );
    return 'Rp$withDots';
  }

  String _formatCompactRupiah(double amount) {
    final abs = amount.abs();
    if (abs >= 1000000) {
      final jt = abs / 1000000;
      final str = jt % 1 == 0
          ? jt.toStringAsFixed(0)
          : jt.toStringAsFixed(1).replaceAll('.', ',');
      return 'Rp$str jt';
    }
    if (abs >= 100000) {
      return 'Rp${(abs / 1000).round()} rb';
    }
    if (abs >= 1000) {
      final rb = abs / 1000;
      final str = rb % 1 == 0
          ? rb.toStringAsFixed(0)
          : rb.toStringAsFixed(1).replaceAll('.', ',');
      return 'Rp$str rb';
    }
    return 'Rp${abs.toStringAsFixed(0)}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // bottom nav bar yang baru
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      floatingActionButton: const MonetaFab(),
      bottomNavigationBar: const MonetaBottomNav(currentIndex: 1),
      backgroundColor: AppColors.bgCanvas,
      body: SafeArea(
        child: Column(
          children: [
            // Main White Sheet (Scrollable)
            Expanded(
              child: Container(
                width: double.infinity,
                decoration: const BoxDecoration(
                  color: AppColors.sheetWhite,
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(12),
                    topRight: Radius.circular(12),
                  ),
                ),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.only(bottom: 100),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 12),
                      Center(
                        child: Text(
                          'Riwayat',
                          style: AppTextStyles.title,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Obx(
                          () => DateRangePickerScreen(
                            selectedDateRange:
                                controller.selectedDateRange.value,
                            defaultInitialDateRange:
                                controller.defaultPickerDateRange,
                            onDateRangeSelected: (range) =>
                                controller.setDateRange(
                                  range,
                                  fetchFromApi: true,
                                ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Obx(() => _buildTypeFilterChips()),
                      ),
                      const SizedBox(height: 14),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Obx(() => _buildExpenseChartCard()),
                      ),
                      const SizedBox(height: 12),
                      Obx(() {
                        final items = controller.filteredTransactions;
                        if (controller.isLoading.value && items.isEmpty) {
                          return const Padding(
                            padding: EdgeInsets.symmetric(vertical: 32),
                            child: Center(child: CircularProgressIndicator()),
                          );
                        }
                        final error = controller.errorMessage.value;
                        if (error != null && items.isEmpty) {
                          return Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 32,
                            ),
                            child: Center(
                              child: Column(
                                children: [
                                  Text(
                                    error,
                                    style: AppTextStyles.merchantDetail,
                                    textAlign: TextAlign.center,
                                  ),
                                  const SizedBox(height: 8),
                                  TextButton(
                                    onPressed: controller.loadTransactions,
                                    child: const Text('Coba Lagi'),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }
                        if (items.isEmpty) {
                          return Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 32,
                            ),
                            child: Center(
                              child: Text(
                                'Tidak ada transaksi pada rentang tanggal ini.',
                                style: AppTextStyles.merchantDetail,
                                textAlign: TextAlign.center,
                              ),
                            ),
                          );
                        }

                        return Column(
                          children: [
                            ...items.map(
                              (t) => TransactionItem(
                                transaction: t,
                                // Pencet baris -> masuk halaman Edit
                                onTap: () => Get.toNamed(
                                  AppRoutes.editTransaksi,
                                  arguments: t,
                                ),
                              ),
                            ),
                            if (controller.hasMore.value)
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 12,
                                ),
                                child: controller.isLoadingMore.value
                                    ? const Center(
                                        child: SizedBox(
                                          width: 24,
                                          height: 24,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: AppColors.brandPrimary,
                                          ),
                                        ),
                                      )
                                    : OutlinedButton(
                                        onPressed:
                                            controller.loadMoreTransactions,
                                        style: OutlinedButton.styleFrom(
                                          foregroundColor:
                                              AppColors.brandPrimary,
                                          side: const BorderSide(
                                            color: AppColors.borderAccent,
                                          ),
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(
                                              12,
                                            ),
                                          ),
                                        ),
                                        child: const Text('Muat Lebih Banyak'),
                                      ),
                              ),
                          ],
                        );
                      }),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTypeFilterChips() {
    final activeType = controller.selectedTypeFilter.value;

    Widget buildChip({
      required String label,
      required KategoriType? type,
      Color activeBg = AppColors.bgSubtle,
      Color activeBorder = AppColors.borderAccent,
      Color activeText = AppColors.brandPrimary,
    }) {
      final isSelected = activeType == type;
      return Expanded(
        child: InkWell(
          onTap: () => controller.setTypeFilter(type),
          borderRadius: BorderRadius.circular(999),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 8),
            decoration: BoxDecoration(
              color: isSelected ? activeBg : AppColors.bgSurface,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: isSelected ? activeBorder : AppColors.borderDefault,
              ),
            ),
            alignment: Alignment.center,
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.inter(
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                color: isSelected ? activeText : AppColors.textMuted,
              ),
            ),
          ),
        ),
      );
    }

    return Row(
      children: [
        buildChip(label: 'Semua', type: null),
        const SizedBox(width: 8),
        buildChip(
          label: 'Pengeluaran',
          type: KategoriType.expense,
          activeBg: AppColors.expenseSubtle,
          activeBorder: AppColors.expense,
          activeText: AppColors.expense,
        ),
        const SizedBox(width: 8),
        buildChip(
          label: 'Pemasukan',
          type: KategoriType.income,
        ),
      ],
    );
  }

  Widget _buildExpenseChartCard() {
    final distribution = controller.expenseDistribution;
    final total = controller.totalExpense;
    final badgeLabel = controller.rangeBadgeLabel;

    final sections = distribution.isEmpty
        ? [
            PieChartSectionData(
              value: 1,
              color: AppColors.borderDefault,
              radius: 13,
              showTitle: false,
            ),
          ]
        : distribution
              .map(
                (item) => PieChartSectionData(
                  value: item.amount,
                  color: item.color,
                  radius: 13,
                  showTitle: false,
                ),
              )
              .toList();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.bgSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderDefault),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A0F172A),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Persebaran Pengeluaran',
                style: AppTextStyles.sectionTitle,
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: AppColors.bgSubtle,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: AppColors.borderAccent),
                ),
                child: Text(
                  badgeLabel,
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppColors.brandPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              SizedBox(
                width: 112,
                height: 112,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    PieChart(
                      PieChartData(
                        centerSpaceRadius: 38,
                        sectionsSpace: distribution.length > 1 ? 3 : 0,
                        startDegreeOffset: -90,
                        pieTouchData: PieTouchData(enabled: false),
                        sections: sections,
                      ),
                    ),
                    SizedBox(
                      width: 64,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              _formatCompactRupiah(total),
                              maxLines: 1,
                              style: GoogleFonts.inter(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                          Text(
                            'Keluar',
                            style: GoogleFonts.inter(
                              fontSize: 10,
                              fontWeight: FontWeight.w500,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: distribution.isEmpty
                    ? Text(
                        'Belum ada pengeluaran pada rentang tanggal ini.',
                        style: AppTextStyles.merchantDetail,
                      )
                    : Column(
                        children: distribution
                            .map((item) => _buildLegendRow(item))
                            .toList(),
                      ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLegendRow(ExpenseCategorySummary item) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: item.color,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              item.category,
              style: GoogleFonts.inter(
                fontSize: 11,
                fontWeight: FontWeight.w500,
                color: AppColors.textMuted,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            '${item.percentage.round()}%',
            style: GoogleFonts.inter(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(width: 8),
          Text(
            _formatRupiah(item.amount),
            style: GoogleFonts.inter(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: AppColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}
