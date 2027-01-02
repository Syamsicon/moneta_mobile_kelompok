import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';

import '../models/kategori_catalog.dart';
import '../models/kategori_model.dart';
import '../models/transaction_model.dart';
import '../network/api_exception.dart';
import '../services/transaction_service.dart';
import '../theme/app_colors.dart';
import '../utils/photo_compressor.dart';
import '../widgets/app_snackbar.dart';
import 'dashboard_controller.dart';
import 'riwayat_controller.dart';

/// Controller pencatatan transaksi baru.
///
/// Batas panjang karakter sesuai DTO BE (`CreateTransactionDto` & `LocationDto`):
/// - `title <= 150`
/// - `location.name <= 150` (dipotong otomatis jika melebihi, mis. hasil reverse geocode OSM)
/// - `description <= 1000`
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

  final judulController = TextEditingController();
  final nominalController = TextEditingController();
  final deskripsiController = TextEditingController();
  final lokasiController = TextEditingController();

  final selectedDate = Rxn<DateTime>();
  final selectedType = KategoriType.expense.obs;
  final selectedKategori = Rxn<KategoriModel>();
  final selectedLocationLatitude = RxnDouble();
  final selectedLocationLongitude = RxnDouble();
  final isAdvancedOpen = false.obs;
  final buktiPath = RxnString();
  final buktiPreviewUrl = RxnString();
  final isLoadingBukti = false.obs;
  final isSaving = false.obs;
  final errorMessage = RxnString();

  bool get isIncome => selectedType.value == KategoriType.income;

  List<KategoriModel> get daftarKategori =>
      KategoriCatalog.byType(selectedType.value);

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
              primary: AppColors.brandPrimary,
              onPrimary: AppColors.brandOnPrimary,
              surface: AppColors.bgSurface,
              onSurface: AppColors.textPrimary,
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

  void pilihTipe(KategoriType type) {
    if (selectedType.value == type) return;
    selectedType.value = type;
    if (selectedKategori.value != null &&
        selectedKategori.value!.type != type) {
      selectedKategori.value = null;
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
          AppSnackbar.warning(
            'Peringatan',
            'Ukuran foto melebihi batas 500 KB, silakan pilih foto lain',
          );
          return;
        }

        buktiPath.value = compressedPath;
        buktiPreviewUrl.value = null;
        isLoadingBukti.value = false;
      }
    } catch (e) {
      AppSnackbar.error('Gagal', 'Gagal mengambil foto');
    }
  }

  void hapusFoto() {
    buktiPath.value = null;
    buktiPreviewUrl.value = null;
    isLoadingBukti.value = false;
  }

  void pilihLokasiDummy() {
    if (lokasiController.text.trim().isEmpty) {
      lokasiController.text = 'Telkom University, Bandung';
    }
    AppSnackbar.info(
      'Lokasi Dipilih',
      'Titik lokasi: ${lokasiController.text}',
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
    final deskripsi = deskripsiController.text.trim();
    final nominalText =
        nominalController.text.replaceAll(RegExp(r'[^0-9]'), '');
    final nominal = double.tryParse(nominalText) ?? 0;

    if (judul.isEmpty) {
      AppSnackbar.warning('Peringatan', 'Judul Transaksi wajib diisi');
      return;
    }

    if (judul.length > TransactionModel.maxTitleLength) {
      AppSnackbar.warning(
        'Peringatan',
        'Judul transaksi maksimal ${TransactionModel.maxTitleLength} karakter',
      );
      return;
    }

    if (deskripsi.length > TransactionModel.maxDescriptionLength) {
      AppSnackbar.warning(
        'Peringatan',
        'Deskripsi maksimal ${TransactionModel.maxDescriptionLength} karakter',
      );
      return;
    }

    if (nominal <= 0) {
      AppSnackbar.warning('Peringatan', 'Nominal Wajib Diisi');
      return;
    }

    // Kosongkan lokasi saat user tidak mengisi agar payload mengirim `location: null`
    // (konsisten dengan EditTransaksiController), dan potong nama lokasi <= 150 karakter.
    final lokasi = TransactionModel.clampLocationName(lokasiController.text);

    final defaultCategoryId = isIncome
        ? KategoriCatalog.pemasukanLainnya.id
        : KategoriCatalog.lainnya.id;

    final transaksiBaru = TransactionModel(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      merchantName: judul,
      date: formatIsoDate(selectedDate.value ?? DateTime.now()),
      location: lokasi,
      latitude: selectedLocationLatitude.value,
      longitude: selectedLocationLongitude.value,
      amount: isIncome ? nominal : -nominal,
      iconUrl: buktiPath.value,
      description: deskripsi,
      kategoriId: selectedKategori.value?.id ?? defaultCategoryId,
    );

    isSaving.value = true;
    errorMessage.value = null;
    try {
      final saved = await transactionService.createTransaction(transaksiBaru);

      if (Get.isRegistered<DashboardController>()) {
        final dashboard = Get.find<DashboardController>();
        final list = dashboard.transactions;
        list.removeWhere((t) => t.id == saved.id);
        list.insert(0, saved);
        unawaited(dashboard.loadSummary());
      }
      if (Get.isRegistered<RiwayatController>()) {
        final riwayat = Get.find<RiwayatController>();
        final list = riwayat.transactions;
        list.removeWhere((t) => t.id == saved.id);
        list.insert(0, saved);
        unawaited(riwayat.loadSummary());
      }

      if (Get.key.currentState != null) {
        Get.back(result: saved);
      }
      AppSnackbar.success(
        'Berhasil',
        'Transaksi "$judul" berhasil disimpan',
      );
    } on ApiException catch (e) {
      errorMessage.value = e.isUnauthorized
          ? 'Sesi berakhir, silakan login ulang'
          : e.message;
      AppSnackbar.error('Gagal', errorMessage.value!);
    } catch (_) {
      errorMessage.value = 'Gagal menyimpan transaksi';
      AppSnackbar.error('Gagal', errorMessage.value!);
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
