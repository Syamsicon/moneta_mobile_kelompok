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

  PlanningService({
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

  /// Fetches plannings from:
  /// 1. [testPayload] when provided directly for testing,
  /// 2. [testFetcher] when configured for testing,
  /// 3. Live [ApiClient] when initialized,
  /// 4. Dummy data fallback while backend is not prepared (except on HTTP 401).
  Future<PlanningFetchResult> fetchPlannings({
    List<dynamic>? testPayload,
  }) async {
    if (testPayload != null) {
      return PlanningFetchResult(
        plannings: parsePlanningList(testPayload),
        isFallbackDummy: false,
      );
    }

    if (testFetcher != null) {
      final raw = await testFetcher!();
      return PlanningFetchResult(
        plannings: parsePlanningList(raw),
        isFallbackDummy: false,
      );
    }

    final client = _client;
    if (client == null || !client.isInitialized) {
      if (useDummyFallback) {
        return PlanningFetchResult(
          plannings: getDummyPlannings(),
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
      return PlanningFetchResult(
        plannings: parsePlanningList(raw),
        isFallbackDummy: false,
      );
    } on ApiException catch (e) {
      if (e.isUnauthorized || !useDummyFallback) rethrow;
      return PlanningFetchResult(
        plannings: getDummyPlannings(),
        isFallbackDummy: true,
      );
    } catch (_) {
      if (!useDummyFallback) rethrow;
      return PlanningFetchResult(
        plannings: getDummyPlannings(),
        isFallbackDummy: true,
      );
    }
  }

  Future<PlanningModel> createPlanning(
    PlanningModel planning, {
    Map<String, dynamic>? testPayload,
  }) async {
    if (testPayload != null) {
      return parsePlanningItem(testPayload);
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
      return parsePlanningItem(raw, fallback: planning);
    } on ApiException catch (e) {
      if (e.isUnauthorized || !useDummyFallback) rethrow;
      return planning.withFullCatalog();
    } catch (_) {
      if (!useDummyFallback) rethrow;
      return planning.withFullCatalog();
    }
  }

  Future<PlanningModel> updatePlanning(
    PlanningModel planning, {
    Map<String, dynamic>? testPayload,
  }) async {
    if (testPayload != null) {
      return parsePlanningItem(testPayload);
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
      return parsePlanningItem(raw, fallback: planning);
    } on ApiException catch (e) {
      if (e.isUnauthorized || !useDummyFallback) rethrow;
      return planning.withFullCatalog();
    } catch (_) {
      if (!useDummyFallback) rethrow;
      return planning.withFullCatalog();
    }
  }

  Future<void> deletePlanning(String planningId) async {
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
      return PlanningModel.fromJson(map).withFullCatalog();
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
