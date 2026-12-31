import 'package:get/get.dart';
import 'package:moneta/models/alokasi_model.dart';
import 'package:moneta/models/planning_model.dart';
import 'package:moneta/network/api_client.dart';
import 'package:moneta/network/api_exception.dart';

class AlokasiFetchResult {
  final List<PlanningModel> plannings;
  final bool isFallbackDummy;

  const AlokasiFetchResult({
    required this.plannings,
    this.isFallbackDummy = false,
  });
}

class AlokasiService extends GetxService {
  final ApiClient? apiClient;
  final String endpoint;
  final bool requireAuth;
  final bool useDummyFallback;

  /// Optional test hook untuk inject raw response sebelum backend siap.
  Future<dynamic> Function()? testFetcher;

  AlokasiService({
    this.apiClient,
    this.endpoint = '/budget-plans',
    this.requireAuth = true,
    this.useDummyFallback = true,
    this.testFetcher,
  });

  ApiClient? get _client {
    if (apiClient != null) return apiClient;
    if (Get.isRegistered<ApiClient>()) return Get.find<ApiClient>();
    return null;
  }

  /// Ambil seluruh budget plan beserta item alokasinya dari satu endpoint.
  Future<AlokasiFetchResult> fetchAlokasiPlans({
    List<dynamic>? testPayload,
  }) async {
    if (testPayload != null) {
      return AlokasiFetchResult(
        plannings: parsePlanList(testPayload),
        isFallbackDummy: false,
      );
    }

    if (testFetcher != null) {
      final raw = await testFetcher!();
      return AlokasiFetchResult(
        plannings: parsePlanList(raw),
        isFallbackDummy: false,
      );
    }

    final client = _client;
    if (client == null || !client.isInitialized) {
      if (useDummyFallback) {
        return AlokasiFetchResult(
          plannings: getDummyPlans(),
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
      return AlokasiFetchResult(
        plannings: parsePlanList(raw),
        isFallbackDummy: false,
      );
    } on ApiException catch (e) {
      if (e.isUnauthorized || !useDummyFallback) rethrow;
      return AlokasiFetchResult(
        plannings: getDummyPlans(),
        isFallbackDummy: true,
      );
    } catch (_) {
      if (!useDummyFallback) rethrow;
      return AlokasiFetchResult(
        plannings: getDummyPlans(),
        isFallbackDummy: true,
      );
    }
  }

  /// Buat budget plan + alokasi baru.
  Future<PlanningModel> createAlokasiPlan(
    PlanningModel planning, {
    Map<String, dynamic>? testPayload,
  }) async {
    if (testPayload != null) {
      return parsePlanItem(testPayload);
    }

    final client = _client;
    if (client == null || !client.isInitialized) {
      if (useDummyFallback) return planning.withFullCatalog();
      throw const ApiException('ApiClient belum diinisialisasi');
    }

    try {
      final raw = await client.postData(
        endpoint,
        body: planning.toJson(),
        requireAuth: requireAuth,
      );
      return parsePlanItem(raw, fallback: planning);
    } on ApiException catch (e) {
      if (e.isUnauthorized || !useDummyFallback) rethrow;
      return planning.withFullCatalog();
    } catch (_) {
      if (!useDummyFallback) rethrow;
      return planning.withFullCatalog();
    }
  }

  /// Update budget plan beserta daftar item alokasinya.
  Future<PlanningModel> updateAlokasiPlan(
    PlanningModel planning, {
    Map<String, dynamic>? testPayload,
  }) async {
    if (testPayload != null) {
      return parsePlanItem(testPayload);
    }

    final client = _client;
    if (client == null || !client.isInitialized) {
      if (useDummyFallback) return planning.withFullCatalog();
      throw const ApiException('ApiClient belum diinisialisasi');
    }

    try {
      final raw = await client.putData(
        '$endpoint/${planning.id}',
        body: planning.toJson(),
        requireAuth: requireAuth,
      );
      return parsePlanItem(raw, fallback: planning);
    } on ApiException catch (e) {
      if (e.isUnauthorized || !useDummyFallback) rethrow;
      return planning.withFullCatalog();
    } catch (_) {
      if (!useDummyFallback) rethrow;
      return planning.withFullCatalog();
    }
  }

  /// Helper: simpan perubahan daftar item alokasi pada satu plan lewat endpoint yang sama.
  Future<PlanningModel> saveAllocations(
    PlanningModel planning,
    List<AlokasiModel> allocations, {
    Map<String, dynamic>? testPayload,
  }) {
    final updatedPlan = planning
        .copyWith(allocations: allocations)
        .withFullCatalog();
    return updateAlokasiPlan(updatedPlan, testPayload: testPayload);
  }

  /// Helper: update satu item kategori alokasi lalu persist ke backend.
  Future<PlanningModel> updateSingleAllocation(
    PlanningModel planning,
    AlokasiModel updatedItem, {
    Map<String, dynamic>? testPayload,
  }) {
    final normalized = planning.withFullCatalog();
    final nextAllocations = normalized.allocations
        .map((a) => a.id == updatedItem.id ? updatedItem.copyWith() : a)
        .toList();
    return updateAlokasiPlan(
      normalized.copyWith(allocations: nextAllocations),
      testPayload: testPayload,
    );
  }

  /// Hapus budget plan beserta alokasinya.
  Future<void> deleteAlokasiPlan(String planningId) async {
    final client = _client;
    if (client == null || !client.isInitialized) {
      if (useDummyFallback) return;
      throw const ApiException('ApiClient belum diinisialisasi');
    }

    try {
      await client.deleteData(
        '$endpoint/$planningId',
        requireAuth: requireAuth,
      );
    } on ApiException catch (e) {
      if (e.isUnauthorized || !useDummyFallback) rethrow;
    } catch (_) {
      if (!useDummyFallback) rethrow;
    }
  }

  List<PlanningModel> getDummyPlans() => parsePlanList(dummyAlokasiPayloads);

  List<PlanningModel> parsePlanList(dynamic raw) {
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

  PlanningModel parsePlanItem(
    dynamic raw, {
    PlanningModel? fallback,
  }) {
    final map = _extractMap(raw);
    if (map != null) {
      return PlanningModel.fromJson(map).withFullCatalog();
    }
    if (fallback != null) return fallback.withFullCatalog();
    throw const ApiException('Format respons alokasi tidak valid');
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

  /// Dummy fallback payloads sesuai ERD `budget_plans` & `allocation_items`.
  static const List<Map<String, dynamic>> dummyAlokasiPayloads = [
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