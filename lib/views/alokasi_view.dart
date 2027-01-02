import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:moneta/controllers/alokasi_controller.dart';
import 'package:moneta/models/planning_model.dart';
import 'package:moneta/routes/app_routes.dart';
import 'package:moneta/theme/app_colors.dart';
import 'package:moneta/widgets/bottom_nav_bar.dart';

class AlokasiView extends GetView<AlokasiController> {
  static const String _addPlanValue = '__add_new_plan__';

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
                      Obx(() {
                        final error = controller.errorMessage.value;
                        if (error == null || error.isEmpty) {
                          return const SizedBox.shrink();
                        }
                        return Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.expenseSubtle,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: AppColors.expense),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.error_outline,
                                size: 18,
                                color: AppColors.expense,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  error,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.expense,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                              TextButton(
                                onPressed: controller.loadPlannings,
                                style: TextButton.styleFrom(
                                  foregroundColor: AppColors.expense,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                  ),
                                  minimumSize: const Size(0, 28),
                                  tapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap,
                                ),
                                child: const Text('Coba Lagi'),
                              ),
                              IconButton(
                                onPressed: controller.clearError,
                                icon: const Icon(
                                  Icons.close,
                                  size: 16,
                                  color: AppColors.expense,
                                ),
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints(
                                  minWidth: 28,
                                  minHeight: 28,
                                ),
                                tooltip: 'Tutup pesan error',
                              ),
                            ],
                          ),
                        );
                      }),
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
                                    borderRadius: BorderRadius.circular(12),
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
                                    selectedItemBuilder: (_) => [
                                      for (final planning in plannings)
                                        Align(
                                          alignment: Alignment.centerLeft,
                                          child: Text(
                                            planning.title,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontSize: 14,
                                              fontWeight: FontWeight.w500,
                                              color: AppColors.textPrimary,
                                            ),
                                          ),
                                        ),
                                      const SizedBox.shrink(),
                                    ],
                                    items: [
                                      ...plannings.map(
                                        (planning) => DropdownMenuItem<String>(
                                          value: planning.id,
                                          child: Row(
                                            children: [
                                              Expanded(
                                                child: Text(
                                                  planning.title,
                                                  maxLines: 1,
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
                                              IconButton(
                                                tooltip: 'Edit perencanaan',
                                                icon: const Icon(
                                                  Icons.edit_outlined,
                                                  size: 18,
                                                  color: AppColors.textMuted,
                                                ),
                                                padding: EdgeInsets.zero,
                                                constraints:
                                                    const BoxConstraints(
                                                      minWidth: 32,
                                                      minHeight: 32,
                                                    ),
                                                visualDensity:
                                                    VisualDensity.compact,
                                                onPressed: () {
                                                  Navigator.of(context).pop();
                                                  _showPlanNameDialog(
                                                    context,
                                                    planning: planning,
                                                  );
                                                },
                                              ),
                                              IconButton(
                                                tooltip: 'Hapus perencanaan',
                                                icon: const Icon(
                                                  Icons.delete_outline,
                                                  size: 18,
                                                  color: AppColors.expense,
                                                ),
                                                padding: EdgeInsets.zero,
                                                constraints:
                                                    const BoxConstraints(
                                                      minWidth: 32,
                                                      minHeight: 32,
                                                    ),
                                                visualDensity:
                                                    VisualDensity.compact,
                                                onPressed: () {
                                                  Navigator.of(context).pop();
                                                  _showDeletePlanDialog(
                                                    context,
                                                    planning,
                                                  );
                                                },
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                      DropdownMenuItem<String>(
                                        value: _addPlanValue,
                                        child: Container(
                                          padding: const EdgeInsets.only(top: 6),
                                          decoration: plannings.isNotEmpty
                                              ? const BoxDecoration(
                                                  border: Border(
                                                    top: BorderSide(
                                                      color: AppColors
                                                          .borderDefault,
                                                    ),
                                                  ),
                                                )
                                              : null,
                                          child: const Row(
                                            children: [
                                              Icon(
                                                Icons.add_circle_outline,
                                                size: 18,
                                                color: AppColors.brandPrimary,
                                              ),
                                              SizedBox(width: 8),
                                              Expanded(
                                                child: Text(
                                                  'Tambah perencanaan',
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: TextStyle(
                                                    fontSize: 14,
                                                    fontWeight: FontWeight.w600,
                                                    color:
                                                        AppColors.brandPrimary,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ],
                                    onChanged: (value) {
                                      if (value == null) return;
                                      if (value == _addPlanValue) {
                                        _showPlanNameDialog(context);
                                        return;
                                      }
                                      controller.selectPlanning(value);
                                    },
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
                                              final digits = val.replaceAll(
                                                RegExp(r'[^0-9]'),
                                                '',
                                              );
                                              final amount = digits.isEmpty
                                                  ? 0.0
                                                  : (double.tryParse(digits) ??
                                                        0.0);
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

  Future<void> _showPlanNameDialog(
    BuildContext context, {
    PlanningModel? planning,
  }) async {
    final title = await showDialog<String>(
      context: context,
      builder: (_) => _PlanNameDialog(initialTitle: planning?.title),
    );
    if (title == null || title.trim().isEmpty) return;

    if (planning == null) {
      await controller.createPlanning(title);
    } else {
      await controller.renamePlanning(planning.id, title);
    }
  }

  Future<void> _showDeletePlanDialog(
    BuildContext context,
    PlanningModel planning,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.bgSurface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        title: const Text(
          'Hapus Perencanaan',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        content: Text(
          'Apakah Anda yakin ingin menghapus perencanaan "${planning.title}"? Semua alokasi di dalamnya akan ikut terhapus.',
          style: const TextStyle(
            fontSize: 14,
            color: AppColors.textMuted,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            style: TextButton.styleFrom(
              foregroundColor: AppColors.textMuted,
            ),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.expense,
              foregroundColor: AppColors.brandOnPrimary,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await controller.deletePlanning(planning.id);
    }
  }

  void _showCategoryOverlay(BuildContext context) {
    Get.bottomSheet(
      Material(
        color: AppColors.bgSurface,
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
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
                Flexible(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 300),
                    child: Obx(() {
                      if (controller.activePlanning == null) {
                        return const Center(
                          child: Text(
                            'Buat atau pilih perencanaan terlebih dahulu.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: AppColors.textMuted),
                          ),
                        );
                      }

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
                              style: const TextStyle(
                                color: AppColors.textPrimary,
                              ),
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
        ),
      ),
      isScrollControlled: true,
    );
  }
}

class _PlanNameDialog extends StatefulWidget {
  final String? initialTitle;

  const _PlanNameDialog({this.initialTitle});

  @override
  State<_PlanNameDialog> createState() => _PlanNameDialogState();
}

class _PlanNameDialogState extends State<_PlanNameDialog> {
  late final TextEditingController _titleController;
  String? _errorText;

  bool get _isEdit => widget.initialTitle != null;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.initialTitle ?? '');
  }

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  void _submit() {
    final trimmed = _titleController.text.trim();
    if (trimmed.isEmpty) {
      setState(() {
        _errorText = 'Nama perencanaan tidak boleh kosong';
      });
      return;
    }
    Navigator.of(context).pop(trimmed);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.bgSurface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      insetPadding: const EdgeInsets.symmetric(horizontal: 24),
      title: Text(
        _isEdit ? 'Edit Nama Perencanaan' : 'Tambah Perencanaan',
        style: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w700,
          color: AppColors.textPrimary,
        ),
      ),
      content: TextField(
        controller: _titleController,
        autofocus: true,
        textInputAction: TextInputAction.done,
        onSubmitted: (_) => _submit(),
        onChanged: (_) {
          if (_errorText != null) {
            setState(() {
              _errorText = null;
            });
          }
        },
        style: const TextStyle(
          fontSize: 14,
          color: AppColors.textPrimary,
        ),
        decoration: InputDecoration(
          hintText: 'Contoh: Dana Bulanan',
          hintStyle: const TextStyle(
            fontSize: 14,
            color: AppColors.textPlaceholder,
          ),
          errorText: _errorText,
          isDense: true,
          filled: true,
          fillColor: AppColors.bgInput,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: AppColors.borderInput),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: AppColors.borderInput),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(
              color: AppColors.brandPrimary,
              width: 1.5,
            ),
          ),
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: AppColors.expense),
          ),
          focusedErrorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(
              color: AppColors.expense,
              width: 1.5,
            ),
          ),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 10,
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          style: TextButton.styleFrom(
            foregroundColor: AppColors.textMuted,
          ),
          child: const Text('Batal'),
        ),
        ElevatedButton(
          onPressed: _submit,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.brandPrimary,
            foregroundColor: AppColors.brandOnPrimary,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
          child: Text(_isEdit ? 'Simpan' : 'Tambah'),
        ),
      ],
    );
  }
}
