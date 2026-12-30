import 'package:get/get.dart';
import 'package:moneta/models/alokasi_model.dart';
import 'package:moneta/models/planning_model.dart';
import 'package:moneta/models/rekomendasi_model.dart';

class AlokasiController extends GetxController {
  final applyVersion = 0.obs;

  final planningList = <PlanningModel>[].obs;
  final selectedPlanningId = RxnString();

  final isLoading = false.obs;
  final isSaving = false.obs;
  final errorMessage = RxnString();

  final monthlyIncome = 0.0.obs;

  PlanningModel? get activePlanning =>
      planningList.firstWhereOrNull((p) => p.id == selectedPlanningId.value);

  List<AlokasiModel> get kategoriList => activePlanning?.allocations ?? const [];

  List<AlokasiModel> get selectedKategori =>
      activePlanning?.selectedAllocations ?? const [];

  double get totalAlokasi => activePlanning?.totalAlokasi ?? 0.0;

  @override
  void onInit() {
    super.onInit();
    loadPlannings();
  }

  /// Loads allocation plannings. Currently populated with dummy JSON payloads
  /// for UI testing; replace with future API service fetch call.
  Future<void> loadPlannings() async {
    isLoading.value = true;
    errorMessage.value = null;
    try {
      // TODO: Replace dummy payloads with API service response.
      loadFromPayload(_dummyPlanningPayloads);
    } catch (_) {
      errorMessage.value = 'Gagal memuat perencanaan alokasi';
    } finally {
      isLoading.value = false;
    }
  }

  /// Parses an incoming API JSON list payload into reactive planning state.
  void loadFromPayload(List<dynamic> payload) {
    final parsed = PlanningModel.listFromJson(payload)
        .map((p) => p.withFullCatalog())
        .toList();
    planningList.assignAll(parsed);

    final currentId = selectedPlanningId.value;
    if (currentId == null || !planningList.any((p) => p.id == currentId)) {
      selectedPlanningId.value =
          planningList.isNotEmpty ? planningList.first.id : null;
    }
    applyVersion.value++;
  }

  /// Serializes all plannings into JSON payloads for future API sync.
  List<Map<String, dynamic>> exportPlanningsPayload({
    bool selectedOnly = false,
  }) =>
      PlanningModel.listToJson(planningList, selectedOnly: selectedOnly);

  /// Serializes the active planning into a JSON payload for future API sync.
  Map<String, dynamic>? exportActivePlanningPayload({
    bool selectedOnly = false,
  }) =>
      activePlanning?.toJson(selectedOnly: selectedOnly);

  void selectPlanning(String? planningId) {
    if (planningId == null || planningId == selectedPlanningId.value) return;
    if (!planningList.any((p) => p.id == planningId)) return;
    selectedPlanningId.value = planningId;
  }

  void updateAlokasi(String id, double nominal) {
    final a = _find(id);
    if (a == null) return;
    a.amount = nominal;
    planningList.refresh();
  }

  void toggleSelection(String id, bool? value) {
    final a = _find(id);
    if (a == null) return;
    final selected = value ?? false;
    a.isSelected = selected;
    if (!selected) a.amount = 0.0;
    planningList.refresh();
  }

  void hideKategori(String id) => toggleSelection(id, false);

  // Berskala berdasarkan pendapatan pada perencanaan aktif
  void terapkan(RekomendasiModel r) {
    final planning = activePlanning;
    if (planning == null) return;

    final income = monthlyIncome.value > 0 ? monthlyIncome.value : r.basis;
    final byId = {for (final a in r.skalakan(income)) a.id: a};

    for (final a in planning.allocations) {
      final rec = byId[a.id];
      a.amount = rec?.amount ?? 0;
      a.isSelected = rec != null && rec.amount > 0;
    }
    monthlyIncome.value = income;
    planningList.refresh();
    applyVersion.value++;
  }

  AlokasiModel? _find(String id) =>
      activePlanning?.allocations.firstWhereOrNull((a) => a.id == id);

  static const List<Map<String, dynamic>> _dummyPlanningPayloads = [
    {
      'id': 'plan_bulanan',
      'title': 'Bulanan Utama',
      'allocations': [
        {'kategoriId': 'makan_minum', 'isSelected': true, 'amount': 1500000},
        {'kategoriId': 'tempat_tinggal', 'isSelected': true, 'amount': 1200000},
        {'kategoriId': 'transportasi', 'isSelected': true, 'amount': 500000},
        {'kategoriId': 'tagihan', 'isSelected': true, 'amount': 400000},
        {'kategoriId': 'tabungan', 'isSelected': true, 'amount': 1000000},
      ],
    },
    {
      'id': 'plan_hemat',
      'title': 'Mode Hemat',
      'allocations': [
        {'kategoriId': 'makan_minum', 'isSelected': true, 'amount': 900000},
        {'kategoriId': 'transportasi', 'isSelected': true, 'amount': 300000},
        {'kategoriId': 'tabungan', 'isSelected': true, 'amount': 1800000},
      ],
    },
    {
      'id': 'plan_liburan',
      'title': 'Dana Liburan',
      'allocations': [
        {'kategoriId': 'makan_minum', 'isSelected': true, 'amount': 1000000},
        {'kategoriId': 'hiburan', 'isSelected': true, 'amount': 1500000},
        {'kategoriId': 'transportasi', 'isSelected': true, 'amount': 800000},
        {'kategoriId': 'tabungan', 'isSelected': true, 'amount': 700000},
      ],
    },
  ];
}
