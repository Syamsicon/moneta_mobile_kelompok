import 'package:get/get.dart';
import 'package:moneta/models/alokasi_model.dart';
import 'package:moneta/models/planning_model.dart';
import 'package:moneta/models/rekomendasi_model.dart';
import 'package:moneta/network/api_exception.dart';
import 'package:moneta/services/planning_service.dart';

class AlokasiController extends GetxController {
  final PlanningService? _injectedService;

  AlokasiController({PlanningService? service}) : _injectedService = service;

  PlanningService get _service =>
      _injectedService ??
      (Get.isRegistered<PlanningService>()
          ? Get.find<PlanningService>()
          : PlanningService());

  final applyVersion = 0.obs;

  final planningList = <PlanningModel>[].obs;
  final selectedPlanningId = RxnString();

  final isLoading = false.obs;
  final isSaving = false.obs;
  final isUsingDummyData = false.obs;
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

  /// Loads allocation plannings via [PlanningService].
  /// Accepts optional [testPayload] for direct test input; falls back to dummy
  /// data automatically while the backend is not prepared.
  Future<void> loadPlannings({List<dynamic>? testPayload}) async {
    isLoading.value = true;
    errorMessage.value = null;
    try {
      final result = await _service.fetchPlannings(testPayload: testPayload);
      isUsingDummyData.value = result.isFallbackDummy;
      _applyPlannings(result.plannings);
    } on ApiException catch (e) {
      if (e.isUnauthorized) {
        planningList.clear();
        selectedPlanningId.value = null;
        isUsingDummyData.value = false;
        errorMessage.value = 'Sesi berakhir, silakan login ulang';
      } else {
        errorMessage.value = e.message;
      }
    } catch (_) {
      errorMessage.value = 'Gagal memuat perencanaan alokasi';
    } finally {
      isLoading.value = false;
    }
  }

  /// Parses an incoming raw JSON list payload directly into reactive state
  /// (useful for manual or automated payload testing).
  void loadFromPayload(List<dynamic> payload) {
    isUsingDummyData.value = false;
    _applyPlannings(_service.parsePlanningList(payload));
  }

  /// Persists the active planning via [PlanningService].
  Future<bool> saveActivePlanning({Map<String, dynamic>? testPayload}) async {
    final current = activePlanning;
    if (current == null) return false;

    isSaving.value = true;
    errorMessage.value = null;
    try {
      final updated = await _service.updatePlanning(
        current,
        testPayload: testPayload,
      );
      final idx = planningList.indexWhere((p) => p.id == current.id);
      if (idx != -1) {
        planningList[idx] = updated;
        selectedPlanningId.value = updated.id;
        planningList.refresh();
        applyVersion.value++;
      }
      return true;
    } on ApiException catch (e) {
      errorMessage.value = e.isUnauthorized
          ? 'Sesi berakhir, silakan login ulang'
          : e.message;
      return false;
    } catch (_) {
      errorMessage.value = 'Gagal menyimpan perencanaan alokasi';
      return false;
    } finally {
      isSaving.value = false;
    }
  }

  /// Creates a new planning via [PlanningService] and selects it.
  Future<PlanningModel?> createPlanning(
    String title, {
    List<AlokasiModel>? allocations,
    Map<String, dynamic>? testPayload,
  }) async {
    final trimmed = title.trim();
    if (trimmed.isEmpty) return null;

    isSaving.value = true;
    errorMessage.value = null;
    try {
      final draft = allocations != null
          ? PlanningModel(
              id: 'plan_${DateTime.now().millisecondsSinceEpoch}',
              title: trimmed,
              allocations: allocations,
            ).withFullCatalog()
          : PlanningModel.empty(
              id: 'plan_${DateTime.now().millisecondsSinceEpoch}',
              title: trimmed,
            );

      final created = await _service.createPlanning(
        draft,
        testPayload: testPayload,
      );
      final existingIdx = planningList.indexWhere((p) => p.id == created.id);
      if (existingIdx != -1) {
        planningList[existingIdx] = created;
        planningList.refresh();
      } else {
        planningList.add(created);
      }
      selectedPlanningId.value = created.id;
      applyVersion.value++;
      return created;
    } on ApiException catch (e) {
      errorMessage.value = e.isUnauthorized
          ? 'Sesi berakhir, silakan login ulang'
          : e.message;
      return null;
    } catch (_) {
      errorMessage.value = 'Gagal membuat perencanaan alokasi';
      return null;
    } finally {
      isSaving.value = false;
    }
  }

  /// Deletes a planning via [PlanningService] and updates the active selection.
  Future<bool> deletePlanning(String planningId) async {
    isSaving.value = true;
    errorMessage.value = null;
    try {
      await _service.deletePlanning(planningId);
      planningList.removeWhere((p) => p.id == planningId);
      if (selectedPlanningId.value == planningId) {
        selectedPlanningId.value =
            planningList.isNotEmpty ? planningList.first.id : null;
      }
      applyVersion.value++;
      return true;
    } on ApiException catch (e) {
      errorMessage.value = e.isUnauthorized
          ? 'Sesi berakhir, silakan login ulang'
          : e.message;
      return false;
    } catch (_) {
      errorMessage.value = 'Gagal menghapus perencanaan alokasi';
      return false;
    } finally {
      isSaving.value = false;
    }
  }

  /// Serializes all plannings into ERD JSON payloads for API sync/testing.
  List<Map<String, dynamic>> exportPlanningsPayload({
    bool selectedOnly = true,
  }) =>
      PlanningModel.listToJson(planningList, selectedOnly: selectedOnly);

  /// Serializes the active planning into an ERD JSON payload for API sync/testing.
  Map<String, dynamic>? exportActivePlanningPayload({
    bool selectedOnly = true,
  }) =>
      activePlanning?.toJson(selectedOnly: selectedOnly);

  void selectPlanning(String? planningId) {
    if (planningId == null || planningId == selectedPlanningId.value) return;
    if (!planningList.any((p) => p.id == planningId)) return;
    selectedPlanningId.value = planningId;
    _syncServiceState();
  }

  void updateAlokasi(String id, double nominal) {
    final a = _find(id);
    if (a == null) return;
    a.amount = nominal;
    planningList.refresh();
    _syncServiceState();
  }

  void toggleSelection(String id, bool? value) {
    final a = _find(id);
    if (a == null) return;
    final selected = value ?? false;
    a.isSelected = selected;
    if (!selected) a.amount = 0.0;
    planningList.refresh();
    _syncServiceState();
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
    _syncServiceState();
  }

  void _applyPlannings(List<PlanningModel> plannings) {
    planningList.assignAll(plannings);
    final preferredId =
        selectedPlanningId.value ?? _service.activePlanningId.value;
    if (preferredId != null && planningList.any((p) => p.id == preferredId)) {
      selectedPlanningId.value = preferredId;
    } else {
      selectedPlanningId.value =
          planningList.isNotEmpty ? planningList.first.id : null;
    }
    applyVersion.value++;
    _syncServiceState();
  }

  void _syncServiceState() {
    _service.syncLocalState(
      planningList,
      activeId: selectedPlanningId.value,
      updateFallbackCache: isUsingDummyData.value,
    );
  }

  AlokasiModel? _find(String id) =>
      activePlanning?.allocations.firstWhereOrNull((a) => a.id == id);
}

