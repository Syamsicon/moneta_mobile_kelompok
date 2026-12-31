import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import '../models/kategori_catalog.dart';
import '../models/kategori_model.dart';
import '../models/transaction_model.dart';
import '../network/api_exception.dart';
import '../services/transaction_service.dart';
import '../utils/photo_compressor.dart';
import '../utils/temp_photo_size_logger.dart';
import 'dashboard_controller.dart';
import 'riwayat_controller.dart';

class PencatatanController extends GetxController {
  final TransactionService? _injectedService;

  PencatatanController({TransactionService? service})
      : _injectedService = service;

  @protected
  TransactionService get transactionService =>
      _injectedService ??
      (Get.isRegistered<TransactionService>()
          ? Get.find<TransactionService>()
          : TransactionService());

  final selectedNavIndex = 1.obs; 

  final judulController = TextEditingController();
  final nominalController = TextEditingController();
  final deskripsiController = TextEditingController();
  final lokasiController = TextEditingController();

  final selectedDate = Rxn<DateTime>();
  final selectedKategori = Rxn<KategoriModel>();
  final isAdvancedOpen = false.obs;
  final buktiPath = RxnString();
  final isSaving = false.obs;
  final errorMessage = RxnString();

  List<KategoriModel> get daftarKategori => KategoriCatalog.all;

  static const List<String> _namaBulan = [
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

  String get formattedDate {
    final date = selectedDate.value;
    if (date == null) return 'belum dipilih...';
    return '${date.day} ${_namaBulan[date.month - 1]} ${date.year}';
  }

  String get shortDate {
    final date = selectedDate.value ?? DateTime.now();
    return '${date.day} ${_namaBulan[date.month - 1]}';
  }

  void changeNavIndex(int index) {
    selectedNavIndex.value = index;
  }

  void toggleAdvanced() {
    isAdvancedOpen.value = !isAdvancedOpen.value;
  }

  Future<void> pilihTanggal(BuildContext context) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: selectedDate.value ?? now,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: Colors.black,
              onPrimary: Colors.white,
              onSurface: Colors.black,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      selectedDate.value = picked;
    }
  }

  void pilihKategori(KategoriModel? kategori) {
    selectedKategori.value = kategori;
  }

  final ImagePicker _picker = ImagePicker();

  Future<void> ambilFoto(ImageSource source) async {
    try {
      final XFile? foto = await _picker.pickImage(
        source: source,
        imageQuality: 75,
        maxWidth: 1080,
        maxHeight: 1440,
      );
      if (foto != null) {
        final compressedPath = await PhotoCompressor.compressToMaxSize(
          foto.path,
        );
        if (compressedPath == null) {
          Get.snackbar(
            'Peringatan',
            'Ukuran foto melebihi batas 500 KB, silakan pilih foto lain',
            snackPosition: SnackPosition.BOTTOM,
            margin: const EdgeInsets.all(16),
          );
          return;
        }

        buktiPath.value = compressedPath;
        // TODO(temp): remove TempPhotoSizeLogger after checking photo sizes.
        if (compressedPath != foto.path) {
          unawaited(
            TempPhotoSizeLogger.logPhotoSize(
              foto.path,
              source: 'image_picker_${source.name}_before',
            ),
          );
        }
        unawaited(
          TempPhotoSizeLogger.logPhotoSize(
            compressedPath,
            source: compressedPath != foto.path
                ? 'image_picker_${source.name}_compressed'
                : 'image_picker_${source.name}',
          ),
        );
      }
    } catch (e) {
      Get.snackbar(
        'Gagal',
        'Gagal mengambil foto',
        snackPosition: SnackPosition.BOTTOM,
        margin: const EdgeInsets.all(16),
      );
    }
  }

  void hapusFoto() {
    buktiPath.value = null;
  }

  void pilihLokasiDummy() {
    if (lokasiController.text.trim().isEmpty) {
      lokasiController.text = 'Telkom University, Bandung';
    }
    Get.snackbar(
      'Lokasi Dipilih',
      'Titik lokasi: ${lokasiController.text}',
      snackPosition: SnackPosition.BOTTOM,
      margin: const EdgeInsets.all(16),
    );
  }

  @protected
  String formatIsoDate(DateTime date) {
    final year = date.year.toString().padLeft(4, '0');
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '$year-$month-$day';
  }

  Future<void> simpanTransaksi() async {
    if (isSaving.value) return;

    final judul = judulController.text.trim();
    final nominalText =
        nominalController.text.replaceAll(RegExp(r'[^0-9]'), '');
    final nominal = double.tryParse(nominalText) ?? 0;

    if (judul.isEmpty) {
      Get.snackbar(
        'Peringatan',
        'Judul Transaksi wajib diisi',
        snackPosition: SnackPosition.BOTTOM,
        margin: const EdgeInsets.all(16),
      );
      return;
    }

    if (nominal <= 0) {
      Get.snackbar(
        'Peringatan',
        'Nominal Wajib Diisi',
        snackPosition: SnackPosition.BOTTOM,
        margin: const EdgeInsets.all(16),
      );
      return;
    }

    final lokasi = lokasiController.text.trim().isEmpty
        ? (selectedKategori.value?.name ?? 'Lokasi')
        : lokasiController.text.trim();

    final transaksiBaru = TransactionModel(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      merchantName: judul,
      date: formatIsoDate(selectedDate.value ?? DateTime.now()),
      location: lokasi,
      amount: -nominal,
      iconUrl: buktiPath.value,
      description: deskripsiController.text.trim(),
      kategoriId: selectedKategori.value?.id ?? KategoriCatalog.lainnya.id,
    );

    isSaving.value = true;
    errorMessage.value = null;
    try {
      final saved = await transactionService.createTransaction(transaksiBaru);

      if (Get.isRegistered<DashboardController>()) {
        final list = Get.find<DashboardController>().transactions;
        list.removeWhere((t) => t.id == saved.id);
        list.insert(0, saved);
      }
      if (Get.isRegistered<RiwayatController>()) {
        final list = Get.find<RiwayatController>().transactions;
        list.removeWhere((t) => t.id == saved.id);
        list.insert(0, saved);
      }

      Get.back(result: saved);
      Get.snackbar(
        'Berhasil',
        'Transaksi "$judul" berhasil disimpan',
        snackPosition: SnackPosition.BOTTOM,
        margin: const EdgeInsets.all(16),
      );
    } on ApiException catch (e) {
      errorMessage.value = e.isUnauthorized
          ? 'Sesi berakhir, silakan login ulang'
          : e.message;
      Get.snackbar(
        'Gagal',
        errorMessage.value!,
        snackPosition: SnackPosition.BOTTOM,
        margin: const EdgeInsets.all(16),
      );
    } catch (_) {
      errorMessage.value = 'Gagal menyimpan transaksi';
      Get.snackbar(
        'Gagal',
        errorMessage.value!,
        snackPosition: SnackPosition.BOTTOM,
        margin: const EdgeInsets.all(16),
      );
    } finally {
      isSaving.value = false;
    }
  }

  @override
  void onClose() {
    judulController.dispose();
    nominalController.dispose();
    deskripsiController.dispose();
    lokasiController.dispose();
    super.onClose();
  }
}
