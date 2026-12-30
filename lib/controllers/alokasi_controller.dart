import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:moneta/models/alokasi_model.dart';
import 'package:moneta/models/kategori_catalog.dart';
import 'package:moneta/models/rekomendasi_model.dart';

class AlokasiController extends GetxController {
  final applyVersion = 0.obs;

  final kategoriList = <AlokasiModel>[].obs;

  final incomeController = TextEditingController();
  final selectedNavIndex = 2.obs; // 0 = Riwayat, 1 = Dashboard, 2 = Alokasi

  RxDouble monthlyIncome = 0.0.obs;

  List<AlokasiModel> get selectedKategori =>
      kategoriList.where((c) => c.isSelected).toList();

  double get totalAlokasi =>
      selectedKategori.fold(0.0, (sum, c) => sum + c.amount);

  @override
  void onInit() {
    super.onInit();
    const defaultSelected = {'makan_minum', 'tabungan'};
    kategoriList.assignAll([
      for (final k in KategoriCatalog.all)
        AlokasiModel(kategori: k, isSelected: defaultSelected.contains(k.id)),
    ]);
  }

  void changeNavIndex(int index) => selectedNavIndex.value = index;

  void updateAlokasi(String id, double nominal) {
    updateAmount(id, nominal);
  }

  void toggleSelection(String id, bool? value) => toggle(id, value ?? false);

  void hideKategori(String id) => toggleSelection(id, false);
  void showKategori(String id) => toggleSelection(id, true);

  void updateAmount(String id, double nominal) {
    final a = _find(id);
    if (a == null) return;
    a.amount = nominal;
    kategoriList.refresh();
  }

  void toggle(String id, bool selected) {
    final a = _find(id);
    if (a == null) return;
    a.isSelected = selected;
    if (!selected) a.amount = 0;
    kategoriList.refresh();
  }

  //Berskala berdasarkan pendapatan
  void terapkan(RekomendasiModel r) {
    final income = monthlyIncome.value > 0 ? monthlyIncome.value : r.basis;
    final byId = {for (final a in r.skalakan(income)) a.id: a};

    for (final a in kategoriList) {
      final rec = byId[a.id];
      a.amount = rec?.amount ?? 0;
      a.isSelected = rec != null && rec.amount > 0;
    }
    monthlyIncome.value = income;
    kategoriList.refresh();
    applyVersion.value++;
  }

  AlokasiModel? _find(String id) =>
      kategoriList.firstWhereOrNull((a) => a.id == id);

  @override
  void onClose() {
    super.onClose();
  }
}
