import 'package:get/get.dart';
import 'package:moneta/models/planning_model.dart';
import 'package:moneta/network/api_client.dart';
import 'package:moneta/network/api_exception.dart';

class PlanningFetchResult {
  final List<PlanningModel> plannings;
  final bool isFallbackDummy;

  const PlanningFetchResult({
    required this.plannings,
    this.isFallbackDummy = false,
  });
}

class PlanningService extends GetxService {
  final ApiClient? apiClient;
  final String endpoint;
  final bool requireAuth;
  final bool useDummyFallback;

  /// Optional test hook allowing callers/tests to inject raw responses
  /// before the backend server is ready.
  Future<dynamic> Function()? testFetcher;

  /// Local fallback cache to preserve plan selection & edits across tabs while
  /// the backend is not prepared.
  List<PlanningModel>? _fallbackCache;

  /// Shared reactive planning list & active plan ID across controllers.
  final plannings = <PlanningModel>[].obs;
  final activePlanningId = RxnString();

  PlanningModel? get activePlanning {
    if (plannings.isEmpty) return null;
    final selected = plannings.firstWhereOrNull(
      (p) => p.id == activePlanningId.value,
    );
    return selected ?? plannings.first;
  }

  PlanningService({
    this.apiClient,
    this.endpoint = '/budget-plans',
    this.requireAuth = true,
    this.useDummyFallback = true,
    this.testFetcher,
  });

  /// Membersihkan seluruh state in-memory agar tidak bocor lintas akun saat logout.
  void resetState() {
    plannings.clear();
    activePlanningId.value = null;
    _fallbackCache = null;
  }

  List<PlanningModel> _ensureFallbackCache() {
    return _fallbackCache ??= getDummyPlannings();
  }

  List<PlanningModel> _clonePlannings(List<PlanningModel> items) =>
      [for (final p in items) p.copyWith()];

  void syncLocalState(
    List<PlanningModel> items, {
    String? activeId,
    bool updateFallbackCache = false,
  }) {
    plannings.assignAll(items);
    if (activeId != null && plannings.any((p) => p.id == activeId)) {
      activePlanningId.value = activeId;
    } else if (activePlanningId.value == null ||
        !plannings.any((p) => p.id == activePlanningId.value)) {
      activePlanningId.value =
          plannings.isNotEmpty ? plannings.first.id : null;
    }
    if (updateFallbackCache || _fallbackCache != null) {
      _fallbackCache = _clonePlannings(items);
    }
  }

  void _upsertInList(List<PlanningModel> list, PlanningModel item) {
    final idx = list.indexWhere((p) => p.id == item.id);
    if (idx != -1) {
      list[idx] = item;
    } else {
      list.add(item);
    }
  }

  ApiClient? get _client {
    if (apiClient != null) return apiClient;
    if (Get.isRegistered<ApiClient>()) return Get.find<ApiClient>();
    return null;
  }

  /// Fetches plannings from:
  /// 1. [testPayload] when provided directly for testing,
  /// 2. [testFetcher] when configured for testing,
  /// 3. Live [ApiClient] when initialized,
  /// 4. Dummy data fallback while backend is not prepared (except on HTTP 401).
  Future<PlanningFetchResult> fetchPlannings({
    List<dynamic>? testPayload,
  }) async {
    if (testPayload != null) {
      final parsed = parsePlanningList(testPayload);
      syncLocalState(parsed);
      return PlanningFetchResult(
        plannings: parsed,
        isFallbackDummy: false,
      );
    }

    if (testFetcher != null) {
      final raw = await testFetcher!();
      final parsed = parsePlanningList(raw);
      syncLocalState(parsed);
      return PlanningFetchResult(
        plannings: parsed,
        isFallbackDummy: false,
      );
    }

    final client = _client;
    if (client == null || !client.isInitialized) {
      if (useDummyFallback) {
        final fallback = _clonePlannings(_ensureFallbackCache());
        syncLocalState(fallback, updateFallbackCache: true);
        return PlanningFetchResult(
          plannings: fallback,
          isFallbackDummy: true,
        );
      }
      throw const ApiException('ApiClient belum diinisialisasi');
    }

    try {
      final raw = await client.getData(
        endpoint,
        requireAuth: requireAuth,
      );
      final parsed = parsePlanningList(raw);
      syncLocalState(parsed);
      return PlanningFetchResult(
        plannings: parsed,
        isFallbackDummy: false,
      );
    } on ApiException catch (e) {
      if (e.isUnauthorized || !useDummyFallback) rethrow;
      final fallback = _clonePlannings(_ensureFallbackCache());
      syncLocalState(fallback, updateFallbackCache: true);
      return PlanningFetchResult(
        plannings: fallback,
        isFallbackDummy: true,
      );
    } catch (_) {
      if (!useDummyFallback) rethrow;
      final fallback = _clonePlannings(_ensureFallbackCache());
      syncLocalState(fallback, updateFallbackCache: true);
      return PlanningFetchResult(
        plannings: fallback,
        isFallbackDummy: true,
      );
    }
  }

  Future<PlanningModel> createPlanning(
    PlanningModel planning, {
    Map<String, dynamic>? testPayload,
  }) async {
    if (testPayload != null) {
      final created = parsePlanningItem(testPayload);
      _upsertInList(plannings, created);
      activePlanningId.value = created.id;
      plannings.refresh();
      return created;
    }

    final client = _client;
    if (client == null || !client.isInitialized) {
      if (useDummyFallback) {
        final normalized = planning.withFullCatalog();
        final cache = _ensureFallbackCache();
        _upsertInList(cache, normalized.copyWith());
        syncLocalState(
          _clonePlannings(cache),
          activeId: normalized.id,
          updateFallbackCache: true,
        );
        return normalized;
      }
      throw const ApiException('ApiClient belum diinisialisasi');
    }

    try {
      final raw = await client.postData(
        endpoint,
        body: _writePayload(planning),
        requireAuth: requireAuth,
      );
      final created = parsePlanningItem(raw, fallback: planning);
      _upsertInList(plannings, created);
      activePlanningId.value = created.id;
      plannings.refresh();
      return created;
    } on ApiException catch (e) {
      if (e.isUnauthorized || !useDummyFallback) rethrow;
      final normalized = planning.withFullCatalog();
      final cache = _ensureFallbackCache();
      _upsertInList(cache, normalized.copyWith());
      syncLocalState(
        _clonePlannings(cache),
        activeId: normalized.id,
        updateFallbackCache: true,
      );
      return normalized;
    } catch (_) {
      if (!useDummyFallback) rethrow;
      final normalized = planning.withFullCatalog();
      final cache = _ensureFallbackCache();
      _upsertInList(cache, normalized.copyWith());
      syncLocalState(
        _clonePlannings(cache),
        activeId: normalized.id,
        updateFallbackCache: true,
      );
      return normalized;
    }
  }

  Future<PlanningModel> updatePlanning(
    PlanningModel planning, {
    Map<String, dynamic>? testPayload,
  }) async {
    if (testPayload != null) {
      final updated = parsePlanningItem(testPayload);
      _upsertInList(plannings, updated);
      plannings.refresh();
      return updated;
    }

    final client = _client;
    if (client == null || !client.isInitialized) {
      if (useDummyFallback) {
        final normalized = planning.withFullCatalog();
        final cache = _ensureFallbackCache();
        _upsertInList(cache, normalized.copyWith());
        syncLocalState(
          _clonePlannings(cache),
          activeId: activePlanningId.value ?? normalized.id,
          updateFallbackCache: true,
        );
        return normalized;
      }
      throw const ApiException('ApiClient belum diinisialisasi');
    }

    try {
      final raw = await client.putData(
        '$endpoint/${planning.id}',
        body: _writePayload(planning),
        requireAuth: requireAuth,
      );
      final updated = parsePlanningItem(raw, fallback: planning);
      _upsertInList(plannings, updated);
      plannings.refresh();
      return updated;
    } on ApiException catch (e) {
      if (e.isUnauthorized || !useDummyFallback) rethrow;
      final normalized = planning.withFullCatalog();
      final cache = _ensureFallbackCache();
      _upsertInList(cache, normalized.copyWith());
      syncLocalState(
        _clonePlannings(cache),
        activeId: activePlanningId.value ?? normalized.id,
        updateFallbackCache: true,
      );
      return normalized;
    } catch (_) {
      if (!useDummyFallback) rethrow;
      final normalized = planning.withFullCatalog();
      final cache = _ensureFallbackCache();
      _upsertInList(cache, normalized.copyWith());
      syncLocalState(
        _clonePlannings(cache),
        activeId: activePlanningId.value ?? normalized.id,
        updateFallbackCache: true,
      );
      return normalized;
    }
  }

  Future<void> deletePlanning(String planningId) async {
    final client = _client;
    if (client == null || !client.isInitialized) {
      if (useDummyFallback) {
        final cache = _ensureFallbackCache();
        cache.removeWhere((p) => p.id == planningId);
        syncLocalState(_clonePlannings(cache), updateFallbackCache: true);
        return;
      }
      throw const ApiException('ApiClient belum diinisialisasi');
    }

    try {
      await client.deleteData(
        '$endpoint/$planningId',
        requireAuth: requireAuth,
      );
      plannings.removeWhere((p) => p.id == planningId);
      if (activePlanningId.value == planningId) {
        activePlanningId.value =
            plannings.isNotEmpty ? plannings.first.id : null;
      }
    } on ApiException catch (e) {
      if (e.isUnauthorized || !useDummyFallback) rethrow;
      final cache = _ensureFallbackCache();
      cache.removeWhere((p) => p.id == planningId);
      syncLocalState(_clonePlannings(cache), updateFallbackCache: true);
    } catch (_) {
      if (!useDummyFallback) rethrow;
      final cache = _ensureFallbackCache();
      cache.removeWhere((p) => p.id == planningId);
      syncLocalState(_clonePlannings(cache), updateFallbackCache: true);
    }
  }

  List<PlanningModel> getDummyPlannings() =>
      parsePlanningList(dummyPlanningPayloads);

  List<PlanningModel> parsePlanningList(dynamic raw) {
    final list = _extractList(raw);
    final seenIds = <String>{};
    final result = <PlanningModel>[];

    for (final plan in PlanningModel.listFromJson(list)) {
      final effectiveId =
          plan.id.isNotEmpty ? plan.id : 'plan_${result.length + 1}';
      if (!seenIds.add(effectiveId)) continue;
      final normalized = plan.id.isNotEmpty
          ? plan.withFullCatalog()
          : plan.copyWith(id: effectiveId).withFullCatalog();
      result.add(normalized);
    }
    return result;
  }

  PlanningModel parsePlanningItem(
    dynamic raw, {
    PlanningModel? fallback,
  }) {
    final map = _extractMap(raw);
    if (map != null) {
      final hasId = map['id'] != null && map['id'].toString().isNotEmpty;
      final rawName = map['name'] ?? map['title'];
      final hasName = rawName != null && rawName.toString().isNotEmpty;
      final hasAllocations =
          map.containsKey('allocation_items') || map.containsKey('allocations');

      if (!hasId && !hasName && !hasAllocations && fallback != null) {
        return fallback.withFullCatalog();
      }

      final parsed = PlanningModel.fromJson(map);
      if (fallback == null) return parsed.withFullCatalog();

      return parsed
          .copyWith(
            id: parsed.id.isNotEmpty ? parsed.id : fallback.id,
            userId: parsed.userId ?? fallback.userId,
            title: parsed.title.isNotEmpty ? parsed.title : fallback.title,
            allocations: hasAllocations
                ? parsed.allocations
                : [for (final a in fallback.allocations) a.copyWith()],
          )
          .withFullCatalog();
    }
    if (fallback != null) return fallback.withFullCatalog();
    throw const ApiException('Format respons perencanaan tidak valid');
  }

  List<dynamic> _extractList(dynamic raw) {
    if (raw is List) return raw;
    if (raw is Map) {
      final data = raw['data'] ?? raw['budget_plans'] ?? raw['plannings'];
      if (data is List) return data;
    }
    return const [];
  }

  Map<String, dynamic>? _extractMap(dynamic raw) {
    if (raw is Map) {
      final inner = raw['data'];
      if (inner is Map) return Map<String, dynamic>.from(inner);
      return Map<String, dynamic>.from(raw);
    }
    return null;
  }

  // Kontrak BE: ValidationPipe memakai `forbidNonWhitelisted: true`, sehingga
  // field read-only (`id`, `user_id`, `updated_at`) wajib di-strip sebelum POST/PUT,
  // dan seluruh payload/item (`name`, `allocation_items`, `category_id`, `base_amount`)
  // wajib memakai konvensi `snake_case`.
  Map<String, dynamic> _writePayload(PlanningModel planning) {
    final payload = planning.toJson();
    payload.remove('id');
    payload.remove('user_id');
    payload.remove('updated_at');
    return payload;
  }

  /// Dummy fallback payloads shaped after ERD `budget_plans` & `allocation_items`.
  static const List<Map<String, dynamic>> dummyPlanningPayloads = [
    {
      'id': 'plan_bulanan',
      'name': 'Bulanan Utama',
      'allocation_items': [
        {'category_id': 'makan_minum', 'base_amount': 1500000},
        {'category_id': 'tempat_tinggal', 'base_amount': 1200000},
        {'category_id': 'transportasi', 'base_amount': 500000},
        {'category_id': 'tagihan', 'base_amount': 400000},
        {'category_id': 'tabungan', 'base_amount': 1000000},
      ],
    },
    {
      'id': 'plan_hemat',
      'name': 'Mode Hemat',
      'allocation_items': [
        {'category_id': 'makan_minum', 'base_amount': 900000},
        {'category_id': 'transportasi', 'base_amount': 300000},
        {'category_id': 'tabungan', 'base_amount': 1800000},
      ],
    },
    {
      'id': 'plan_liburan',
      'name': 'Dana Liburan',
      'allocation_items': [
        {'category_id': 'makan_minum', 'base_amount': 1000000},
        {'category_id': 'hiburan', 'base_amount': 1500000},
        {'category_id': 'transportasi', 'base_amount': 800000},
        {'category_id': 'tabungan', 'base_amount': 700000},
      ],
    },
  ];
}
