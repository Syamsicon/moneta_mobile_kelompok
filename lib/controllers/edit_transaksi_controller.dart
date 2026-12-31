import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../models/kategori_catalog.dart';
import '../models/transaction_model.dart';
import '../network/api_exception.dart';
import 'dashboard_controller.dart';
import 'pencatatan_controller.dart';
import 'riwayat_controller.dart';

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
    deskripsiController.text = transaksiLama.description ?? '';
    selectedDate.value = transaksiLama.parsedDate;
    buktiPath.value = transaksiLama.iconUrl;
    selectedKategori.value = KategoriCatalog.byId(transaksiLama.kategoriId);

    isAdvancedOpen.value = true;
  }

  @override
  Future<void> simpanTransaksi() async {
    if (isSaving.value) return;

    final judul = judulController.text.trim();
    final nominal = double.tryParse(
          nominalController.text.replaceAll(RegExp(r'[^0-9]'), ''),
        ) ??
        0;

    if (judul.isEmpty || nominal <= 0 || selectedKategori.value == null) {
      Get.snackbar(
        'Peringatan',
        'Judul dan Nominal wajib diisi',
        snackPosition: SnackPosition.BOTTOM,
        margin: const EdgeInsets.all(16),
      );
      return;
    }

    final signedAmount = transaksiLama.amount >= 0 ? nominal : -nominal;
    final transaksiBaru = TransactionModel(
      id: transaksiLama.id,
      merchantName: judul,
      date: formatIsoDate(selectedDate.value ?? DateTime.now()),
      location: lokasiController.text.trim(),
      amount: signedAmount,
      iconUrl: buktiPath.value,
      description: deskripsiController.text.trim(),
      kategoriId: selectedKategori.value!.id,
    );

    isSaving.value = true;
    errorMessage.value = null;
    try {
      final updated = await transactionService.updateTransaction(transaksiBaru);

      if (Get.isRegistered<RiwayatController>()) {
        _ganti(Get.find<RiwayatController>().transactions, updated);
      }
      if (Get.isRegistered<DashboardController>()) {
        _ganti(Get.find<DashboardController>().transactions, updated);
      }

      Get.back(result: updated);
      Get.snackbar(
        'Berhasil',
        'Transaksi "$judul" berhasil diperbarui',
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
      errorMessage.value = 'Gagal memperbarui transaksi';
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

  Future<void> hapusTransaksi() async {
    if (isSaving.value) return;

    isSaving.value = true;
    errorMessage.value = null;
    try {
      await transactionService.deleteTransaction(transaksiLama.id);

      if (Get.isRegistered<RiwayatController>()) {
        Get.find<RiwayatController>()
            .transactions
            .removeWhere((t) => t.id == transaksiLama.id);
      }
      if (Get.isRegistered<DashboardController>()) {
        Get.find<DashboardController>()
            .transactions
            .removeWhere((t) => t.id == transaksiLama.id);
      }

      Get.back(result: true);
      Get.snackbar(
        'Berhasil',
        'Transaksi "${transaksiLama.merchantName}" berhasil dihapus',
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
      errorMessage.value = 'Gagal menghapus transaksi';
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

  void _ganti(RxList<TransactionModel> list, TransactionModel baru) {
    final index = list.indexWhere((t) => t.id == baru.id);
    if (index != -1) list[index] = baru;
  }
}
