import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:moneta/controllers/alokasi_controller.dart';
import 'package:moneta/routes/app_routes.dart';
import 'package:moneta/theme/app_colors.dart';
import 'package:moneta/widgets/bottom_nav_bar.dart';

class AlokasiView extends GetView<AlokasiController> {
  const AlokasiView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      floatingActionButton: const MonetaFab(),
      bottomNavigationBar: const MonetaBottomNav(currentIndex: 2),
      backgroundColor: AppColors.bgCanvas,
      body: SafeArea(
        child: Column(
          children: [
            // main content
            Expanded(
              child: Container(
                width: double.infinity,
                decoration: const BoxDecoration(
                  color: AppColors.bgCanvas,
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(16),
                    topRight: Radius.circular(16),
                  ),
                ),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 8),
                      SizedBox(
                        height: 200,
                        child: Obx(() {
                          final selected = controller.selectedKategori;
                          final totalAllocated = controller.totalAlokasi;

                          if (totalAllocated <= 0) {
                            return Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: const [
                                  Icon(
                                    Icons.pie_chart_outline,
                                    size: 48,
                                    color: AppColors.textMuted,
                                  ),
                                  SizedBox(height: 8),
                                  Text(
                                    'Masukkan pendapatan terlebih dahulu',
                                    style: TextStyle(
                                      color: AppColors.textMuted,
                                      fontSize: 14,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }

                          List<PieChartSectionData> sections = [];

                          for (int i = 0; i < selected.length; i++) {
                            final item = selected[i];
                            double percentage =
                                (item.amount / totalAllocated) * 100;

                            sections.add(
                              PieChartSectionData(
                                color: item.color,
                                value: item.amount,
                                title: item.amount > 0
                                    ? '${percentage.toStringAsFixed(0)}%'
                                    : '',
                                radius: 45,
                                titleStyle: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.brandOnPrimary,
                                ),
                              ),
                            );
                          }

                          return PieChart(
                            PieChartData(
                              sectionsSpace: 2,
                              centerSpaceRadius: 45,
                              sections: sections,
                            ),
                          );
                        }),
                      ),

                      const SizedBox(height: 12),

                      Obx(() {
                        final selected = controller.selectedKategori;
                        if (selected.isEmpty) return const SizedBox.shrink();

                        return Wrap(
                          spacing: 12,
                          runSpacing: 6,
                          alignment: WrapAlignment.start,
                          children: [
                            ...List.generate(selected.length, (index) {
                              final item = selected[index];
                              return Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 10,
                                    height: 10,
                                    decoration: BoxDecoration(
                                      color: item.color,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    item.name,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                ],
                              );
                            }),
                          ],
                        );
                      }),

                      const SizedBox(height: 20),

                      Row(
                        spacing: 8.0,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          IconButton.filled(
                            onPressed: () => _showCategoryOverlay(context),
                            style: IconButton.styleFrom(
                              backgroundColor: AppColors.brandPrimary,
                              foregroundColor: AppColors.brandOnPrimary,
                              fixedSize: const Size(44, 44),
                              minimumSize: const Size(44, 44),
                              padding: EdgeInsets.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            tooltip: 'Tambah kategori',
                            icon: const Icon(Icons.add),
                          ),
                          Expanded(
                            child: Obx(() {
                              final plannings = controller.planningList;
                              final selectedId =
                                  controller.selectedPlanningId.value;
                              final validValue =
                                  plannings.any((p) => p.id == selectedId)
                                      ? selectedId
                                      : null;

                              return Container(
                                height: 44,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.bgSurface,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: AppColors.borderInput,
                                  ),
                                ),
                                child: DropdownButtonHideUnderline(
                                  child: DropdownButton<String>(
                                    value: validValue,
                                    isExpanded: true,
                                    dropdownColor: AppColors.bgSurface,
                                    hint: const Text(
                                      'Pilih perencanaan',
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 14,
                                        color: AppColors.textPlaceholder,
                                      ),
                                    ),
                                    icon: const Icon(
                                      Icons.keyboard_arrow_down,
                                      color: AppColors.textPrimary,
                                    ),
                                    items: plannings
                                        .map(
                                          (planning) =>
                                              DropdownMenuItem<String>(
                                                value: planning.id,
                                                child: Text(
                                                  planning.title,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: const TextStyle(
                                                    fontSize: 14,
                                                    fontWeight: FontWeight.w500,
                                                    color:
                                                        AppColors.textPrimary,
                                                  ),
                                                ),
                                              ),
                                        )
                                        .toList(),
                                    onChanged: controller.selectPlanning,
                                  ),
                                ),
                              );
                            }),
                          ),
                          IconButton(
                            onPressed: () {
                              Get.toNamed(AppRoutes.rekomendasi);
                            },
                            style: IconButton.styleFrom(
                              backgroundColor: AppColors.bgSubtle,
                              foregroundColor: AppColors.brandPrimary,
                              fixedSize: const Size(44, 44),
                              minimumSize: const Size(44, 44),
                              padding: EdgeInsets.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              side: const BorderSide(
                                color: AppColors.borderAccent,
                              ),
                            ),
                            tooltip: 'Rekomendasi',
                            icon: const Icon(
                              Icons.lightbulb,
                              size: 20,
                            ),
                          ),
                        ],
                      ),

                      Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: 16,
                          horizontal: 16,
                        ),
                        child: Center(
                          child: Obx(() {
                            final totalAllocated = controller.totalAlokasi;

                            return Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Text(
                                  'Total Alokasi',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textMuted,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Rp ${NumberFormat.currency(locale: 'id_ID', symbol: '').format(totalAllocated)}',
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                              ],
                            );
                          }),
                        ),
                      ),

                      const Text(
                        'Alokasi per kategori',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 8),
 
                      Obx(() {
                        final selected = controller.selectedKategori;
                        if (selected.isEmpty) {
                          return const Padding(
                            padding: EdgeInsets.symmetric(vertical: 20),
                            child: Center(
                              child: Text(
                                'Belum ada kategori aktif. Klik tombol "Kategori" di atas.',
                                textAlign: TextAlign.center,
                                style: TextStyle(color: AppColors.textMuted),
                              ),
                            ),
                          );
                        }
                        return ListView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: selected.length,
                          itemBuilder: (context, index) {
                            final item = selected[index];

                            return Card(
                              color: AppColors.bgSurface,
                              margin: const EdgeInsets.symmetric(vertical: 4),
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                                side: const BorderSide(
                                  color: AppColors.borderDefault,
                                ),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.all(10.0),
                                child: Row(
                                  spacing: 8.0,
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  children: [
                                    Icon(item.icon, color: item.color),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        spacing: 4.0,
                                        children: [
                                          Text(
                                            item.name,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w500,
                                              color: AppColors.textPrimary,
                                            ),
                                          ),
                                          TextFormField(
                                            key: ValueKey(
                                              '${controller.selectedPlanningId.value}_${item.id}_${controller.applyVersion.value}',
                                            ),
                                            initialValue: item.amount
                                                .toInt()
                                                .toString(),
                                            keyboardType: TextInputType.number,
                                            style: const TextStyle(
                                              color: AppColors.textPrimary,
                                            ),
                                            decoration: const InputDecoration(
                                              isDense: true,
                                              filled: true,
                                              fillColor: AppColors.bgInput,
                                              border: OutlineInputBorder(
                                                borderSide: BorderSide(
                                                  color: AppColors.borderInput,
                                                ),
                                              ),
                                              enabledBorder: OutlineInputBorder(
                                                borderSide: BorderSide(
                                                  color: AppColors.borderInput,
                                                ),
                                              ),
                                              focusedBorder: OutlineInputBorder(
                                                borderSide: BorderSide(
                                                  color: AppColors.brandPrimary,
                                                  width: 1.5,
                                                ),
                                              ),
                                              prefixText: 'Rp ',
                                              prefixStyle: TextStyle(
                                                color: AppColors.textMuted,
                                              ),
                                              contentPadding:
                                                  EdgeInsets.symmetric(
                                                    horizontal: 10,
                                                    vertical: 8,
                                                  ),
                                            ),
                                            onChanged: (val) {
                                              double amount =
                                                  double.tryParse(val) ?? 0.0;
                                              controller.updateAlokasi(
                                                item.id,
                                                amount,
                                              );
                                            },
                                          ),
                                        ],
                                      ),
                                    ),
                                    IconButton(
                                      icon: const Icon(
                                        Icons.delete_outline,
                                        color: AppColors.expense,
                                      ),
                                      onPressed: () =>
                                          controller.hideKategori(item.id),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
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

  void _showCategoryOverlay(BuildContext context) {
    Get.bottomSheet(
      Container(
        color: AppColors.bgSurface,
        padding: const EdgeInsets.all(16),
        child: Wrap(
          children: [
            const Text(
              'Pilih Kategori Alokasi',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
            const Divider(color: AppColors.borderDefault),
            SizedBox(
              height: 300,
              child: Obx(() {
                return ListView.builder(
                  shrinkWrap: true,
                  physics: const AlwaysScrollableScrollPhysics(),
                  itemCount: controller.kategoriList.length,
                  itemBuilder: (context, index) {
                    final kat = controller.kategoriList[index];
                    return CheckboxListTile(
                      activeColor: AppColors.brandPrimary,
                      checkColor: AppColors.brandOnPrimary,
                      secondary: Icon(kat.icon, color: kat.color),
                      title: Text(
                        kat.name,
                        style: const TextStyle(color: AppColors.textPrimary),
                      ),
                      value: kat.isSelected,
                      onChanged: (bool? value) {
                        controller.toggleSelection(kat.id, value);
                      },
                    );
                  },
                );
              }),
            ),
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerRight,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.brandPrimary,
                  foregroundColor: AppColors.brandOnPrimary,
                  elevation: 0,
                ),
                onPressed: () => Get.back(),
                child: const Text('Selesai'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
