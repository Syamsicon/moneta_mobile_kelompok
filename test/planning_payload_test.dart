import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:moneta/controllers/alokasi_controller.dart';
import 'package:moneta/models/alokasi_model.dart';
import 'package:moneta/models/kategori_catalog.dart';
import 'package:moneta/models/planning_model.dart';
import 'package:moneta/network/api_client.dart';
import 'package:moneta/network/api_exception.dart';
import 'package:moneta/services/planning_service.dart';

/// Distinct ERD-shaped payloads that share no IDs, titles, or categories
/// with [PlanningService.dummyPlanningPayloads].
const List<Map<String, dynamic>> testErdPlanningPayloads = [
  {
    'id': 'api_plan_darurat',
    'user_id': 'user_test_99',
    'name': 'Dana Darurat 2026',
    'updated_at': '2026-12-30T10:00:00.000Z',
    'allocation_items': [
      {'category_id': 'kesehatan', 'base_amount': '750000.00'},
      {'category_id': 'pendidikan', 'base_amount': 1250000},
      {'category_id': 'donasi', 'base_amount': 250000},
    ],
  },
  {
    'id': 'api_plan_proyek',
    'user_id': 'user_test_99',
    'name': 'Anggaran Proyek Akhir',
    'updated_at': '2026-12-30T11:30:00.000Z',
    'allocation_items': [
      {'category_id': 'kebersihan', 'base_amount': 350000},
      {'category_id': 'lainnya', 'base_amount': 650000},
    ],
  },
];

void main() {
  setUp(() {
    Get.testMode = true;
    Get.reset();
  });

  tearDown(() {
    Get.reset();
  });

  group('PlanningModel & AlokasiModel JSON payload translation', () {
    test('parses ERD payload including decimal strings and round-trips to JSON',
        () {
      final parsed = PlanningModel.listFromJson(testErdPlanningPayloads);

      expect(parsed.length, 2);

      final first = parsed[0];
      expect(first.id, 'api_plan_darurat');
      expect(first.userId, 'user_test_99');
      expect(first.title, 'Dana Darurat 2026');
      expect(first.updatedAt, DateTime.parse('2026-12-30T10:00:00.000Z'));
      expect(first.selectedAllocations.length, 3);
      expect(first.totalAlokasi, 2250000.0);

      final kesehatan = first.allocations.firstWhere((a) => a.id == 'kesehatan');
      expect(kesehatan.isSelected, isTrue);
      expect(kesehatan.amount, 750000.0);

      final full = first.withFullCatalog();
      expect(full.allocations.length, KategoriCatalog.expenseCategories.length);
      expect(full.allocations.any((a) => a.kategori.isIncome), isFalse);
      expect(full.selectedAllocations.length, 3);
      expect(full.totalAlokasi, 2250000.0);

      final exportedSelectedOnly = full.toJson(selectedOnly: true);
      expect(exportedSelectedOnly['id'], 'api_plan_darurat');
      expect(exportedSelectedOnly['user_id'], 'user_test_99');
      expect(exportedSelectedOnly['name'], 'Dana Darurat 2026');
      final exportedItems =
          exportedSelectedOnly['allocation_items'] as List<dynamic>;
      expect(exportedItems.length, 3);
      expect(exportedItems.first, {
        'category_id': 'kesehatan',
        'base_amount': 750000.0,
      });

      final exportedAll = full.toJson(selectedOnly: false);
      final allItems = exportedAll['allocation_items'] as List<dynamic>;
      expect(allItems.length, KategoriCatalog.expenseCategories.length);
      expect(allItems.first.containsKey('isSelected'), isTrue);
    });

    test('stays backwards-compatible with legacy camelCase payload keys', () {
      final legacy = PlanningModel.fromJson({
        'id': 'legacy_plan_1',
        'title': 'Rencana Lama',
        'allocations': [
          {'kategoriId': 'kesehatan', 'isSelected': true, 'amount': 450000},
          {'kategoriId': 'donasi', 'isSelected': false, 'amount': 100000},
        ],
      });

      expect(legacy.id, 'legacy_plan_1');
      expect(legacy.title, 'Rencana Lama');
      expect(legacy.selectedAllocations.length, 1);
      expect(legacy.selectedAllocations.first.id, 'kesehatan');
      expect(legacy.totalAlokasi, 450000.0);
    });
  });

  group('PlanningService payload flow & dummy fallback differentiation', () {
    test('loads distinct test payload via wrapped envelope without dummy data',
        () async {
      final service = PlanningService(
        testFetcher: () async => {'data': testErdPlanningPayloads},
      );

      final result = await service.fetchPlannings();

      expect(result.isFallbackDummy, isFalse);
      expect(
        result.plannings.map((p) => p.title).toList(),
        ['Dana Darurat 2026', 'Anggaran Proyek Akhir'],
      );
      expect(
        result.plannings.any((p) => p.title == 'Bulanan Utama'),
        isFalse,
      );
      expect(
        result.plannings.any((p) => p.title == 'Mode Hemat'),
        isFalse,
      );
    });

    test('deduplicates duplicate planning IDs from incoming payloads', () {
      final service = PlanningService();
      final parsed = service.parsePlanningList([
        testErdPlanningPayloads[0],
        {
          'id': 'api_plan_darurat',
          'name': 'Duplikat Harus Diabaikan',
          'allocation_items': [],
        },
        testErdPlanningPayloads[1],
      ]);

      expect(parsed.length, 2);
      expect(parsed.map((p) => p.id).toList(), [
        'api_plan_darurat',
        'api_plan_proyek',
      ]);
      expect(parsed.first.title, 'Dana Darurat 2026');
    });

    test('falls back to dummy plannings when ApiClient is not initialized',
        () async {
      final service = PlanningService();
      final result = await service.fetchPlannings();

      expect(result.isFallbackDummy, isTrue);
      expect(
        result.plannings.map((p) => p.title).toList(),
        ['Bulanan Utama', 'Mode Hemat', 'Dana Liburan'],
      );
    });
  });

  group('ApiClient unauthorized guard & token deletion on damp session', () {
    test('clears token and immediately throws 401 when required token is empty',
        () async {
      var tokenCleared = false;
      final client = await ApiClient().init(
        baseUrl: 'http://localhost:9999',
        tokenProvider: () async => null,
        tokenClearer: () async {
          tokenCleared = true;
        },
      );

      await expectLater(
        () => client.getData('/budget-plans', requireAuth: true),
        throwsA(
          isA<ApiException>()
              .having((e) => e.isUnauthorized, 'isUnauthorized', isTrue)
              .having((e) => e.statusCode, 'statusCode', 401),
        ),
      );
      expect(tokenCleared, isTrue);
    });

    test('AlokasiController does not mask 401 with dummy fallback', () async {
      var tokenCleared = false;
      final client = await ApiClient().init(
        baseUrl: 'http://localhost:9999',
        tokenProvider: () async => '',
        tokenClearer: () async {
          tokenCleared = true;
        },
      );
      final service = PlanningService(
        apiClient: client,
        requireAuth: true,
        useDummyFallback: true,
      );
      final controller = AlokasiController(service: service);

      await controller.loadPlannings();

      expect(tokenCleared, isTrue);
      expect(controller.planningList, isEmpty);
      expect(controller.selectedPlanningId.value, isNull);
      expect(controller.isUsingDummyData.value, isFalse);
      expect(controller.errorMessage.value, 'Sesi berakhir, silakan login ulang');
    });
  });

  group('AlokasiController payload mutations & outgoing sync', () {
    test('applies testPayload, switches plans, mutates amounts, and exports ERD JSON',
        () async {
      final service = PlanningService();
      final controller = AlokasiController(service: service);

      await controller.loadPlannings(testPayload: testErdPlanningPayloads);

      expect(controller.isUsingDummyData.value, isFalse);
      expect(controller.activePlanning?.id, 'api_plan_darurat');
      expect(controller.totalAlokasi, 2250000.0);

      controller.updateAlokasi('kesehatan', 1000000);
      expect(controller.totalAlokasi, 2500000.0);

      final exported = controller.exportActivePlanningPayload();
      expect(exported?['id'], 'api_plan_darurat');
      expect(exported?['name'], 'Dana Darurat 2026');
      final items = exported?['allocation_items'] as List<dynamic>;
      expect(
        items.firstWhere((e) => e['category_id'] == 'kesehatan')['base_amount'],
        1000000.0,
      );

      controller.selectPlanning('api_plan_proyek');
      expect(controller.activePlanning?.title, 'Anggaran Proyek Akhir');
      expect(controller.totalAlokasi, 1000000.0);

      final created = await controller.createPlanning(
        'Tabungan Wisuda',
        allocations: [
          AlokasiModel(
            kategori: KategoriCatalog.pendidikan,
            isSelected: true,
            amount: 500000,
          ),
        ],
      );
      expect(created, isNotNull);
      expect(controller.activePlanning?.title, 'Tabungan Wisuda');
      expect(controller.totalAlokasi, 500000.0);

      final deleted = await controller.deletePlanning(created!.id);
      expect(deleted, isTrue);
      expect(controller.planningList.length, 2);
    });
  });
}
