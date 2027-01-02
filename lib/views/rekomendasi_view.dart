import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:moneta/controllers/rekomendasi_controller.dart';
import 'package:moneta/models/alokasi_model.dart';
import 'package:moneta/models/rekomendasi_model.dart';
import 'package:moneta/theme/app_colors.dart';


class RekomendasiView extends GetView<RekomendasiController> {
  const RekomendasiView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgHeader,
      appBar: AppBar(
        backgroundColor: AppColors.bgSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleSpacing: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.chevron_left,
            color: AppColors.textPrimary,
            size: 28,
          ),
          onPressed: () {
            Get.back();
          },
        ),
        title: const Text(
          'Rekomendasi',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      body: Container(
        decoration: const BoxDecoration(color: AppColors.bgCanvas),
        child: Obx(() {
          if (controller.isLoading.value) {
            return const Center(
              child: CircularProgressIndicator(color: AppColors.brandPrimary),
            );
          }

          if (controller.errorMessage.value != null) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    controller.errorMessage.value!,
                    style: const TextStyle(color: AppColors.textMuted),
                  ),
                  TextButton(
                    onPressed: controller.load,
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.brandPrimary,
                    ),
                    child: const Text('Coba lagi'),
                  ),
                ],
              ),
            );
          }

          final dipakai = controller.sedangDipakai.value;

          Widget section(String judul, List<RekomendasiModel> items) {
            if (items.isEmpty) return const SizedBox.shrink();
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _SectionHeader(judul),
                for (final item in items) ...[
                  _RekomendasiCard(
                    rekomendasi: item,
                    isLoading: identical(dipakai, item),
                    enabled: dipakai == null,
                    onPakai: () => controller.konfirmasiPakai(item),
                  ),
                  const Divider(
                    height: 1,
                    thickness: 1,
                    color: AppColors.borderDefault,
                  ),
                ],
              ],
            );
          }

          return RefreshIndicator(
            color: AppColors.brandPrimary,
            onRefresh: controller.load,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                section(
                  'Berdasarkan Pendapatan',
                  controller.berdasarkanPendapatan,
                ),
                section(
                  'Berdasarkan Pengeluaran',
                  controller.berdasarkanPengeluaran,
                ),
              ],
            ),
          );
        }),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader(this.judul);

  final String judul;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.bgSectionBar,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Text(
        judul,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: AppColors.textPrimary,
        ),
      ),
    );
  }
}

String _trimDecimal(double value) {
  final fixed = value.toStringAsFixed(1).replaceAll('.', ',');
  return fixed.endsWith(',0') ? fixed.substring(0, fixed.length - 2) : fixed;
}

String _formatCompactRupiah(double amount) {
  final abs = amount.abs();
  final prefix = amount < 0 ? '-Rp ' : 'Rp ';
  if (abs >= 1000000000) {
    return '$prefix${_trimDecimal(abs / 1000000000)}M';
  }
  if (abs >= 1000000) {
    return '$prefix${_trimDecimal(abs / 1000000)}jt';
  }
  if (abs >= 1000) {
    return '$prefix${_trimDecimal(abs / 1000)}rb';
  }
  return '$prefix${abs.round()}';
}

class _RekomendasiCard extends StatelessWidget {
  const _RekomendasiCard({
    required this.rekomendasi,
    required this.onPakai,
    this.isLoading = false,
    this.enabled = true,
  });

  final RekomendasiModel rekomendasi;
  final VoidCallback onPakai;
  final bool isLoading;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final entries = rekomendasi.daftarAlokasi.where((e) => e.amount > 0).toList()
      ..sort((a, b) => b.amount.compareTo(a.amount));
    final warna = [for (final kategori in entries) kategori.color];
    final totalText = _formatCompactRupiah(rekomendasi.total);

    return Container(
      color: AppColors.bgSurface,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  rekomendasi.nama,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.bgSubtle,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.borderAccent),
                ),
                child: Text(
                  'Total $totalText',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppColors.brandPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _AlokasiPieChart(data: entries, colors: warna, size: 96),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  children: [
                    for (var i = 0; i < entries.length; i++)
                      _LegendRow(
                        nama: entries[i].name,
                        warna: warna[i],
                        amount: entries[i].amount,
                      ),
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 4),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerRight,
            child: _PakaiButton(
              onPressed: enabled ? onPakai : null,
              isLoading: isLoading,
            ),
          ),
        ],
      ),
    );
  }
}

class _LegendRow extends StatelessWidget {
  const _LegendRow({
    required this.nama,
    required this.warna,
    required this.amount,
  });

  final String nama;
  final Color warna;
  final double amount;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: warna,
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.borderDefault, width: 0.5),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              nama,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            _formatCompactRupiah(amount),
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class _AlokasiPieChart extends StatelessWidget {
  const _AlokasiPieChart({required this.data, required this.colors, this.size = 96});

  final List<AlokasiModel> data;
  final List<Color> colors;
  final double size;

  @override
  Widget build(BuildContext context) {
    if (data.isEmpty) return SizedBox(width: size, height: size);

    return SizedBox(
      width: size,
      height: size,
      child: PieChart(
        PieChartData(
          startDegreeOffset: 90,
          sectionsSpace: 2,
          borderData: FlBorderData(show: true),
          pieTouchData: PieTouchData(enabled: false),
          sections: [
            for (var i = 0; i < data.length; i++)
              PieChartSectionData(
                value: data[i].amount,
                color: colors[i],
                radius: size / 2,
                showTitle: false,
              ),
          ],
        ),
      ),
    );
  }
}


class _PakaiButton extends StatelessWidget {
  const _PakaiButton({required this.onPressed, required this.isLoading});

  final VoidCallback? onPressed;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 26,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.brandPrimary,
          foregroundColor: AppColors.brandOnPrimary,
          disabledBackgroundColor: AppColors.trackBar,
          disabledForegroundColor: AppColors.textMuted,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 28),
          shape: const StadiumBorder(),
          textStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
        ),
        child: isLoading
            ? const SizedBox(
                width: 12,
                height: 12,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppColors.brandOnPrimary,
                ),
              )
            : const Text('Pakai'),
      ),
    );
  }
}
