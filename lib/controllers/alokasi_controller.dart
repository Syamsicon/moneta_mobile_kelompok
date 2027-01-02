import 'dart:async';

import 'package:get/get.dart';
import 'package:moneta/models/alokasi_model.dart';
import 'package:moneta/models/planning_model.dart';
import 'package:moneta/models/rekomendasi_model.dart';
import 'package:moneta/network/api_exception.dart';
import 'package:moneta/services/planning_service.dart';
import 'package:moneta/widgets/app_snackbar.dart';

class AlokasiController extends GetxController {
  final PlanningService? _injectedService;
  final Duration saveDebounceDuration;

  AlokasiController({
    PlanningService? service,
    this.saveDebounceDuration = const Duration(milliseconds: 500),
  }) : _injectedService = service;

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

  final Map<String, int> _editRevisions = {};
  Timer? _saveDebounceTimer;
  String? _pendingSavePlanningId;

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
        _setError('Sesi berakhir, silakan login ulang');
      } else {
        _setError(e.message);
      }
    } catch (_) {
      _setError('Gagal memuat perencanaan alokasi');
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
    return savePlanning(
      current.id,
      testPayload: testPayload,
      bumpApplyVersion: true,
    );
  }

  /// Persists a specific planning snapshot via [PlanningService] while
  /// guarding against stale in-flight responses overwriting newer local edits.
  Future<bool> savePlanning(
    String planningId, {
    Map<String, dynamic>? testPayload,
    bool bumpApplyVersion = false,
  }) async {
    _cancelPendingSaveFor(planningId);
    final current = planningList.firstWhereOrNull((p) => p.id == planningId);
    if (current == null) return false;

    final snapshot = current.copyWith();
    final revision = _editRevisions[planningId] ?? 0;

    isSaving.value = true;
    errorMessage.value = null;
    try {
      final updated = await _service.updatePlanning(
        snapshot,
        testPayload: testPayload,
      );
      final idx = planningList.indexWhere((p) => p.id == planningId);
      final hasNewerLocalEdit = (_editRevisions[planningId] ?? 0) != revision;
      if (idx != -1 && !hasNewerLocalEdit) {
        planningList[idx] = updated;
        if (selectedPlanningId.value == planningId) {
          selectedPlanningId.value = updated.id;
        }
        planningList.refresh();
        if (bumpApplyVersion) {
          applyVersion.value++;
        }
        _syncServiceState();
      }
      return true;
    } on ApiException catch (e) {
      _setError(
        e.isUnauthorized ? 'Sesi berakhir, silakan login ulang' : e.message,
      );
      return false;
    } catch (_) {
      _setError('Gagal menyimpan perencanaan alokasi');
      return false;
    } finally {
      isSaving.value = false;
    }
  }

  /// Immediately persists any debounced edit still waiting to be saved.
  Future<bool> flushPendingSave() {
    _saveDebounceTimer?.cancel();
    _saveDebounceTimer = null;
    final targetId = _pendingSavePlanningId;
    _pendingSavePlanningId = null;
    if (targetId == null) return Future<bool>.value(true);
    return savePlanning(targetId);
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
      _syncServiceState();
      return created;
    } on ApiException catch (e) {
      _setError(
        e.isUnauthorized ? 'Sesi berakhir, silakan login ulang' : e.message,
      );
      return null;
    } catch (_) {
      _setError('Gagal membuat perencanaan alokasi');
      return null;
    } finally {
      isSaving.value = false;
    }
  }

  /// Renames any planning (active or inactive) via [PlanningService] while
  /// preserving its allocations and the currently selected active planning.
  Future<bool> renamePlanning(
    String planningId,
    String newTitle, {
    Map<String, dynamic>? testPayload,
  }) async {
    final trimmed = newTitle.trim();
    if (trimmed.isEmpty) return false;

    final current = planningList.firstWhereOrNull((p) => p.id == planningId);
    if (current == null) return false;
    if (current.title == trimmed) return true;

    _cancelPendingSaveFor(planningId);
    final revision = _bumpRevision(planningId);

    isSaving.value = true;
    errorMessage.value = null;
    try {
      final updated = await _service.updatePlanning(
        current.copyWith(title: trimmed),
        testPayload: testPayload,
      );
      final idx = planningList.indexWhere((p) => p.id == planningId);
      final hasNewerLocalEdit = (_editRevisions[planningId] ?? 0) != revision;
      if (idx != -1 && !hasNewerLocalEdit) {
        planningList[idx] = updated;
        if (selectedPlanningId.value == planningId) {
          selectedPlanningId.value = updated.id;
        }
        planningList.refresh();
        applyVersion.value++;
        _syncServiceState();
      }
      return true;
    } on ApiException catch (e) {
      _setError(
        e.isUnauthorized ? 'Sesi berakhir, silakan login ulang' : e.message,
      );
      return false;
    } catch (_) {
      _setError('Gagal mengubah nama perencanaan alokasi');
      return false;
    } finally {
      isSaving.value = false;
    }
  }

  /// Deletes a planning via [PlanningService] and updates the active selection.
  Future<bool> deletePlanning(String planningId) async {
    _cancelPendingSaveFor(planningId);
    _editRevisions.remove(planningId);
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
      _syncServiceState();
      return true;
    } on ApiException catch (e) {
      _setError(
        e.isUnauthorized ? 'Sesi berakhir, silakan login ulang' : e.message,
      );
      return false;
    } catch (_) {
      _setError('Gagal menghapus perencanaan alokasi');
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
    if (_pendingSavePlanningId != null &&
        _pendingSavePlanningId != planningId) {
      unawaited(flushPendingSave());
    }
    selectedPlanningId.value = planningId;
    _syncServiceState();
  }

  void updateAlokasi(String id, double nominal) {
    final planning = activePlanning;
    final a = _find(id);
    if (planning == null || a == null) return;
    a.amount = nominal;
    _bumpRevision(planning.id);
    planningList.refresh();
    _syncServiceState();
    _scheduleSave(planning.id);
  }

  void toggleSelection(String id, bool? value) {
    final planning = activePlanning;
    final a = _find(id);
    if (planning == null || a == null) return;
    final selected = value ?? false;
    a.isSelected = selected;
    if (!selected) a.amount = 0.0;
    _bumpRevision(planning.id);
    planningList.refresh();
    _syncServiceState();
    unawaited(savePlanning(planning.id));
  }

  void hideKategori(String id) => toggleSelection(id, false);

  // Berskala berdasarkan pendapatan pada perencanaan aktif
  Future<bool> terapkan(RekomendasiModel r) async {
    final planning = activePlanning;
    if (planning == null) return false;

    final income = monthlyIncome.value > 0 ? monthlyIncome.value : r.basis;
    final byId = {for (final a in r.skalakan(income)) a.id: a};

    for (final a in planning.allocations) {
      final rec = byId[a.id];
      a.amount = rec?.amount ?? 0;
      a.isSelected = rec != null && rec.amount > 0;
    }
    monthlyIncome.value = income;
    _bumpRevision(planning.id);
    planningList.refresh();
    applyVersion.value++;
    _syncServiceState();
    return savePlanning(planning.id);
  }

  int _bumpRevision(String planningId) {
    final next = (_editRevisions[planningId] ?? 0) + 1;
    _editRevisions[planningId] = next;
    return next;
  }

  void _cancelPendingSaveFor(String planningId) {
    if (_pendingSavePlanningId == planningId) {
      _saveDebounceTimer?.cancel();
      _saveDebounceTimer = null;
      _pendingSavePlanningId = null;
    }
  }

  void _scheduleSave(String planningId) {
    final previousPending = _pendingSavePlanningId;
    if (previousPending != null && previousPending != planningId) {
      _saveDebounceTimer?.cancel();
      _saveDebounceTimer = null;
      _pendingSavePlanningId = null;
      unawaited(savePlanning(previousPending));
    } else {
      _saveDebounceTimer?.cancel();
      _saveDebounceTimer = null;
    }

    if (saveDebounceDuration <= Duration.zero) {
      unawaited(savePlanning(planningId));
      return;
    }

    _pendingSavePlanningId = planningId;
    _saveDebounceTimer = Timer(saveDebounceDuration, () {
      final targetId = _pendingSavePlanningId;
      _saveDebounceTimer = null;
      _pendingSavePlanningId = null;
      if (targetId != null) {
        unawaited(savePlanning(targetId));
      }
    });
  }

  @override
  void onClose() {
    unawaited(flushPendingSave());
    super.onClose();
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

  void _setError(String message) {
    errorMessage.value = message;
    if (Get.testMode) return;
    try {
      if (Get.overlayContext != null) {
        AppSnackbar.error('Gagal', message);
      }
    } catch (_) {
      // Abaikan jika WidgetsBinding / overlay belum terinisialisasi.
    }
  }

  void clearError() {
    errorMessage.value = null;
  }

  AlokasiModel? _find(String id) =>
      activePlanning?.allocations.firstWhereOrNull((a) => a.id == id);
}

