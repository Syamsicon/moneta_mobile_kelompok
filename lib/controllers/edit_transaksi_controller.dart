import 'dart:async';

import 'package:get/get.dart';
import '../models/kategori_catalog.dart';
import '../models/transaction_model.dart';
import '../network/api_exception.dart';
import '../widgets/app_snackbar.dart';
import 'dashboard_controller.dart';
import 'pencatatan_controller.dart';
import 'riwayat_controller.dart';

/// Controller ubah/hapus transaksi.
///
/// Batas panjang karakter sesuai DTO BE (`CreateTransactionDto` & `LocationDto`):
/// - `title <= 150`
/// - `location.name <= 150` (dipotong otomatis agar tidak ditolak 400 Bad Request)
/// - `description <= 1000`
class EditTransaksiController extends PencatatanController {
  EditTransaksiController({super.service});

  late TransactionModel transaksiLama;

  @override
  void onInit() {
    super.onInit();

    transaksiLama = Get.arguments as TransactionModel;

    judulController.text = transaksiLama.merchantName;
    nominalController.text = transaksiLama.amount.abs().toInt().toString();
    lokasiController.text = transaksiLama.location;
    selectedLocationLatitude.value = transaksiLama.latitude;
    selectedLocationLongitude.value = transaksiLama.longitude;
    deskripsiController.text = transaksiLama.description ?? '';
    selectedDate.value = transaksiLama.parsedDate;
    final rawReceipt = transaksiLama.iconUrl?.trim();
    buktiPath.value =
        rawReceipt == null || rawReceipt.isEmpty ? null : rawReceipt;
    if (TransactionModel.isRemoteUrl(buktiPath.value)) {
      buktiPreviewUrl.value = buktiPath.value;
    } else if (TransactionModel.isStoragePath(buktiPath.value)) {
      unawaited(_loadReceiptPreview(buktiPath.value!));
    }
    selectedType.value = transaksiLama.transactionType;
    final resolvedKategori = transaksiLama.kategori;
    selectedKategori.value = resolvedKategori.type == selectedType.value
        ? resolvedKategori
        : (isIncome
            ? KategoriCatalog.pemasukanLainnya
            : KategoriCatalog.lainnya);

    isAdvancedOpen.value = true;
  }

  @override
  Future<void> simpanTransaksi() async {
    if (isSaving.value) return;

    final judul = judulController.text.trim();
    final deskripsi = deskripsiController.text.trim();
    final nominal = double.tryParse(
          nominalController.text.replaceAll(RegExp(r'[^0-9]'), ''),
        ) ??
        0;

    if (judul.isEmpty || nominal <= 0) {
      AppSnackbar.warning('Peringatan', 'Judul dan Nominal wajib diisi');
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

    final signedAmount = isIncome ? nominal : -nominal;
    final defaultCategoryId = isIncome
        ? KategoriCatalog.pemasukanLainnya.id
        : KategoriCatalog.lainnya.id;
    final transaksiBaru = TransactionModel(
      id: transaksiLama.id,
      merchantName: judul,
      date: formatIsoDate(selectedDate.value ?? DateTime.now()),
      location: TransactionModel.clampLocationName(lokasiController.text),
      latitude: selectedLocationLatitude.value,
      longitude: selectedLocationLongitude.value,
      amount: signedAmount,
      iconUrl: buktiPath.value,
      description: deskripsi,
      kategoriId: selectedKategori.value?.id ?? defaultCategoryId,
    );

    isSaving.value = true;
    errorMessage.value = null;
    try {
      final updated = await transactionService.updateTransaction(transaksiBaru);

      if (Get.isRegistered<RiwayatController>()) {
        final riwayat = Get.find<RiwayatController>();
        _ganti(riwayat.transactions, updated);
        unawaited(riwayat.loadSummary());
      }
      if (Get.isRegistered<DashboardController>()) {
        final dashboard = Get.find<DashboardController>();
        _ganti(dashboard.transactions, updated);
        unawaited(dashboard.loadSummary());
      }

      if (Get.key.currentState != null) {
        Get.back(result: updated);
      }
      AppSnackbar.success(
        'Berhasil',
        'Transaksi "$judul" berhasil diperbarui',
      );
    } on ApiException catch (e) {
      errorMessage.value = e.isUnauthorized
          ? 'Sesi berakhir, silakan login ulang'
          : e.message;
      AppSnackbar.error('Gagal', errorMessage.value!);
    } catch (_) {
      errorMessage.value = 'Gagal memperbarui transaksi';
      AppSnackbar.error('Gagal', errorMessage.value!);
    } finally {
      isSaving.value = false;
    }
  }

  Future<void> hapusTransaksi() async {
    if (isSaving.value) return;

    isSaving.value = true;
    errorMessage.value = null;
    try {
      await transactionService.deleteTransaction(transaksiLama.id);

      if (Get.isRegistered<RiwayatController>()) {
        final riwayat = Get.find<RiwayatController>();
        riwayat.transactions.removeWhere((t) => t.id == transaksiLama.id);
        unawaited(riwayat.loadSummary());
      }
      if (Get.isRegistered<DashboardController>()) {
        final dashboard = Get.find<DashboardController>();
        dashboard.transactions.removeWhere((t) => t.id == transaksiLama.id);
        unawaited(dashboard.loadSummary());
      }

      if (Get.key.currentState != null) {
        Get.back(result: true);
      }
      AppSnackbar.success(
        'Berhasil',
        'Transaksi "${transaksiLama.merchantName}" berhasil dihapus',
      );
    } on ApiException catch (e) {
      errorMessage.value = e.isUnauthorized
          ? 'Sesi berakhir, silakan login ulang'
          : e.message;
      AppSnackbar.error('Gagal', errorMessage.value!);
    } catch (_) {
      errorMessage.value = 'Gagal menghapus transaksi';
      AppSnackbar.error('Gagal', errorMessage.value!);
    } finally {
      isSaving.value = false;
    }
  }

  Future<void> _loadReceiptPreview(String storagePath) async {
    isLoadingBukti.value = true;
    try {
      final readUrl = await transactionService.getReceiptReadUrl(storagePath);
      if (buktiPath.value == storagePath) {
        buktiPreviewUrl.value = readUrl;
      }
    } catch (_) {
      if (buktiPath.value == storagePath) {
        buktiPreviewUrl.value = null;
      }
    } finally {
      if (buktiPath.value == storagePath) {
        isLoadingBukti.value = false;
      }
    }
  }

  void _ganti(RxList<TransactionModel> list, TransactionModel baru) {
    final index = list.indexWhere((t) => t.id == baru.id);
    if (index != -1) list[index] = baru;
  }
}
