import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:moneta/controllers/alokasi_controller.dart';
import 'package:moneta/models/alokasi_model.dart';
import 'package:moneta/models/kategori_catalog.dart';
import 'package:moneta/models/rekomendasi_model.dart';
import 'package:moneta/services/transaction_service.dart';
import 'package:moneta/theme/app_colors.dart';

class RekomendasiController extends GetxController {
  /// Fallback wajar ketika user belum memiliki catatan pemasukan/pengeluaran.
  static const int defaultPendapatan = 5000000;
  static const int defaultPengeluaran = 4200000;

  final TransactionService? _injectedTransactionService;

  RekomendasiController({TransactionService? transactionService})
    : _injectedTransactionService = transactionService;

  TransactionService? get _transactionService =>
      _injectedTransactionService ??
      (Get.isRegistered<TransactionService>()
          ? Get.find<TransactionService>()
          : null);

  final _alokasi = Get.find<AlokasiController>();

  final berdasarkanPendapatan = <RekomendasiModel>[].obs;
  final berdasarkanPengeluaran = <RekomendasiModel>[].obs;
  final sedangDipakai = Rxn<RekomendasiModel>();
  final isLoading = false.obs;
  final errorMessage = RxnString();

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> load({Map<String, dynamic>? testSummaryPayload}) async {
    isLoading.value = true;
    errorMessage.value = null;
    try {
      int pendapatan = defaultPendapatan;
      int pengeluaran = defaultPengeluaran;

      final service = _transactionService;
      if (service != null) {
        try {
          final now = DateTime.now();
          final summary = await service.fetchSummary(
            startDate: DateTime(now.year, now.month, 1),
            endDate: DateTime(now.year, now.month + 1, 0),
            testPayload: testSummaryPayload,
          );
          if (summary.totalIncome > 0) {
            pendapatan = summary.totalIncome.round();
          }
          if (summary.totalExpense > 0) {
            pengeluaran = summary.totalExpense.round();
          }
        } catch (_) {
          // Gunakan fallback default jika ringkasan transaksi belum tersedia.
        }
      }

      berdasarkanPendapatan.assignAll([
        _dariPersen('50/30/20', pendapatan, 50, 30, 20),
        _dariPersen('60/30/10', pendapatan, 60, 30, 10),
        _dariPersen('70/20/10', pendapatan, 70, 20, 10),
      ]);
      berdasarkanPengeluaran.assignAll([
        _dariPersen('Dari pola pengeluaranmu', pengeluaran, 55, 25, 20),
      ]);
    } catch (_) {
      errorMessage.value = 'Gagal memuat rekomendasi';
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> pakai(RekomendasiModel rekomendasi) async {
    sedangDipakai.value = rekomendasi;
    errorMessage.value = null;
    try {
      final saved = await _alokasi.terapkan(rekomendasi);
      if (saved) {
        if (Get.key.currentState != null) {
          Get.back();
        }
      } else {
        errorMessage.value =
            _alokasi.errorMessage.value ??
            'Gagal menyimpan rekomendasi alokasi';
      }
    } finally {
      sedangDipakai.value = null;
    }
  }

  Future<void> konfirmasiPakai(RekomendasiModel rekomendasi) async {
    if (sedangDipakai.value != null) return; // ignore double taps

    final ok = await Get.dialog<bool>(
      AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: .circular(8.0)),
        backgroundColor: AppColors.background,
        title: const Text('OverWrite', style: TextStyle(fontWeight: .w500)),
        content: const Text(
          'Apakah anda yakin ingin mengganti keseluruhan alokasi anda?',
        ),
        actions: [
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () => Get.back(result: false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.grey),
            onPressed: () => Get.back(result: true),
            child: const Text('Ya, pakai'),
          ),
        ],
      ),
    );

    if (ok != true) return;

    await pakai(rekomendasi);
  }
}

/// Membagi 100% [total] basis dana ke kategori kebutuhan, keinginan, dan tabungan
/// tanpa menyisakan dana tak teralokasi.
RekomendasiModel _dariPersen(
  String nama,
  int total,
  int kebutuhan,
  int keinginan,
  int tabungan,
) {
  final k = total * kebutuhan ~/ 100;
  final w = total * keinginan ~/ 100;
  final s = total - k - w;

  final makanMinum = k * 40 ~/ 100;
  final tempatTinggal = k * 30 ~/ 100;
  final transportasi = k * 15 ~/ 100;
  final tagihan = k - makanMinum - tempatTinggal - transportasi;

  final hiburan = w * 60 ~/ 100;
  final lainnya = w - hiburan;

  final nominal = [
    (KategoriCatalog.makanMinum, makanMinum),
    (KategoriCatalog.tempatTinggal, tempatTinggal),
    (KategoriCatalog.transportasi, transportasi),
    (KategoriCatalog.tagihan, tagihan),
    (KategoriCatalog.hiburan, hiburan),
    (KategoriCatalog.lainnya, lainnya),
    (KategoriCatalog.tabungan, s),
  ];

  return RekomendasiModel(
    nama: nama,
    basis: total.toDouble(),
    daftarAlokasi: [
      for (final (kategori, nom) in nominal)
        AlokasiModel(
          kategori: kategori,
          amount: nom.toDouble(),
          isSelected: true,
        ),
    ],
  );
}
