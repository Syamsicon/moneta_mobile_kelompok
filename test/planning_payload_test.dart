import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:moneta/controllers/alokasi_controller.dart';
import 'package:moneta/controllers/rekomendasi_controller.dart';
import 'package:moneta/models/alokasi_model.dart';
import 'package:moneta/models/kategori_catalog.dart';
import 'package:moneta/models/planning_model.dart';
import 'package:moneta/models/rekomendasi_model.dart';
import 'package:moneta/network/api_client.dart';
import 'package:moneta/network/api_exception.dart';
import 'package:moneta/services/planning_service.dart';

class _RecordingPlanningService extends PlanningService {
  final List<PlanningModel> updatedPlannings = [];
  Map<String, dynamic>? Function(PlanningModel planning)? responseBuilder;
  Object? errorToThrow;

  _RecordingPlanningService();

  @override
  Future<PlanningModel> updatePlanning(
    PlanningModel planning, {
    Map<String, dynamic>? testPayload,
  }) async {
    updatedPlannings.add(planning.copyWith());
    if (errorToThrow != null) throw errorToThrow!;
    if (responseBuilder != null) {
      final raw = responseBuilder!(planning);
      return parsePlanningItem(raw, fallback: planning);
    }
    return super.updatePlanning(planning, testPayload: testPayload);
  }
}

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
      await controller.flushPendingSave();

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

    test(
        'renames inactive and active plans while preserving allocations and active selection',
        () async {
      final service = PlanningService();
      final controller = AlokasiController(service: service);

      await controller.loadPlannings(testPayload: testErdPlanningPayloads);
      expect(controller.activePlanning?.id, 'api_plan_darurat');

      // Whitespace-only title is rejected.
      final rejected =
          await controller.renamePlanning('api_plan_proyek', '   ');
      expect(rejected, isFalse);
      expect(
        controller.planningList
            .firstWhere((p) => p.id == 'api_plan_proyek')
            .title,
        'Anggaran Proyek Akhir',
      );

      // Rename inactive plan: title updates, allocations remain, active plan unchanged.
      final renamedInactive = await controller.renamePlanning(
        'api_plan_proyek',
        '  Proyek Akhir Baru  ',
      );
      expect(renamedInactive, isTrue);
      expect(controller.activePlanning?.id, 'api_plan_darurat');
      final inactivePlan = controller.planningList
          .firstWhere((p) => p.id == 'api_plan_proyek');
      expect(inactivePlan.title, 'Proyek Akhir Baru');
      expect(inactivePlan.totalAlokasi, 1000000.0);
      expect(inactivePlan.selectedAllocations.length, 2);

      // Rename active plan: title updates, allocations remain intact.
      final renamedActive = await controller.renamePlanning(
        'api_plan_darurat',
        'Dana Darurat Utama',
      );
      expect(renamedActive, isTrue);
      expect(controller.activePlanning?.id, 'api_plan_darurat');
      expect(controller.activePlanning?.title, 'Dana Darurat Utama');
      expect(controller.totalAlokasi, 2250000.0);
      expect(controller.selectedKategori.length, 3);
    });
  });

  group('Allocation item persistence & recommendation save flow', () {
    test(
        'parsePlanningItem preserves fallback allocations on partial/status-only responses and respects explicit empty list',
        () {
      final service = PlanningService();
      final fallback = PlanningModel.fromJson(testErdPlanningPayloads[0])
          .withFullCatalog();

      final statusOnly = service.parsePlanningItem(
        {'message': 'updated'},
        fallback: fallback,
      );
      expect(statusOnly.id, 'api_plan_darurat');
      expect(statusOnly.title, 'Dana Darurat 2026');
      expect(statusOnly.totalAlokasi, 2250000.0);
      expect(statusOnly.selectedAllocations.length, 3);

      final missingAllocations = service.parsePlanningItem(
        {'id': 'api_plan_darurat', 'name': 'Nama Baru'},
        fallback: fallback,
      );
      expect(missingAllocations.title, 'Nama Baru');
      expect(missingAllocations.totalAlokasi, 2250000.0);
      expect(missingAllocations.selectedAllocations.length, 3);

      final explicitEmpty = service.parsePlanningItem(
        {
          'id': 'api_plan_darurat',
          'name': 'Kosong',
          'allocation_items': <dynamic>[],
        },
        fallback: fallback,
      );
      expect(explicitEmpty.title, 'Kosong');
      expect(explicitEmpty.selectedAllocations, isEmpty);
      expect(explicitEmpty.totalAlokasi, 0.0);
    });

    test('debounces updateAlokasi and flushes pending edits on plan switch and onClose',
        () async {
      final service = _RecordingPlanningService();
      final controller = AlokasiController(
        service: service,
        saveDebounceDuration: const Duration(milliseconds: 50),
      );
      await controller.loadPlannings(testPayload: testErdPlanningPayloads);

      controller.updateAlokasi('kesehatan', 850000);
      controller.updateAlokasi('kesehatan', 950000);
      expect(service.updatedPlannings, isEmpty);

      await Future<void>.delayed(const Duration(milliseconds: 90));
      expect(service.updatedPlannings.length, 1);
      expect(service.updatedPlannings.last.id, 'api_plan_darurat');
      expect(
        service.updatedPlannings.last.allocations
            .firstWhere((a) => a.id == 'kesehatan')
            .amount,
        950000.0,
      );

      // Edit Plan 1 then immediately switch to Plan 2 -> Plan 1 flushes and active stays Plan 2.
      service.updatedPlannings.clear();
      controller.updateAlokasi('pendidikan', 1500000);
      controller.selectPlanning('api_plan_proyek');
      await Future<void>.delayed(const Duration(milliseconds: 20));

      expect(controller.activePlanning?.id, 'api_plan_proyek');
      expect(service.activePlanningId.value, 'api_plan_proyek');
      expect(service.updatedPlannings.length, 1);
      expect(service.updatedPlannings.first.id, 'api_plan_darurat');
      expect(
        service.updatedPlannings.first.allocations
            .firstWhere((a) => a.id == 'pendidikan')
            .amount,
        1500000.0,
      );

      // Edit Plan 2 then close controller -> Plan 2 flushes immediately.
      service.updatedPlannings.clear();
      controller.updateAlokasi('kebersihan', 450000);
      controller.onClose();
      await Future<void>.delayed(const Duration(milliseconds: 20));

      expect(service.updatedPlannings.length, 1);
      expect(service.updatedPlannings.first.id, 'api_plan_proyek');
      expect(
        service.updatedPlannings.first.allocations
            .firstWhere((a) => a.id == 'kebersihan')
            .amount,
        450000.0,
      );
    });

    test('immediately persists toggleSelection and hideKategori via updatePlanning',
        () async {
      final service = _RecordingPlanningService();
      final controller = AlokasiController(
        service: service,
        saveDebounceDuration: const Duration(milliseconds: 500),
      );
      await controller.loadPlannings(testPayload: testErdPlanningPayloads);

      controller.toggleSelection('hiburan', true);
      await Future<void>.delayed(const Duration(milliseconds: 10));

      expect(service.updatedPlannings.length, 1);
      expect(
        service.updatedPlannings.last.selectedAllocations
            .any((a) => a.id == 'hiburan'),
        isTrue,
      );

      controller.hideKategori('kesehatan');
      await Future<void>.delayed(const Duration(milliseconds: 10));

      expect(service.updatedPlannings.length, 2);
      final kesehatan = service.updatedPlannings.last.allocations
          .firstWhere((a) => a.id == 'kesehatan');
      expect(kesehatan.isSelected, isFalse);
      expect(kesehatan.amount, 0.0);
    });

    test(
        'terapkan and RekomendasiController.pakai persist recommended items and surface errors on failure',
        () async {
      final service = _RecordingPlanningService();
      final alokasiController = Get.put<AlokasiController>(
        AlokasiController(service: service),
      );
      await alokasiController.loadPlannings(
        testPayload: testErdPlanningPayloads,
      );

      final rekomendasi = RekomendasiModel(
        nama: '50/30/20',
        basis: 4000000,
        daftarAlokasi: [
          AlokasiModel(
            kategori: KategoriCatalog.makanMinum,
            isSelected: true,
            amount: 1600000,
          ),
          AlokasiModel(
            kategori: KategoriCatalog.tabungan,
            isSelected: true,
            amount: 800000,
          ),
        ],
      );

      final applied = await alokasiController.terapkan(rekomendasi);
      expect(applied, isTrue);
      expect(service.updatedPlannings.length, 1);
      expect(service.updatedPlannings.last.totalAlokasi, 2400000.0);

      final rekomendasiController = RekomendasiController();
      await rekomendasiController.pakai(rekomendasi);
      expect(service.updatedPlannings.length, 2);
      expect(rekomendasiController.errorMessage.value, isNull);
      expect(rekomendasiController.sedangDipakai.value, isNull);

      service.errorToThrow = const ApiException('Server gagal', statusCode: 500);
      final failed = await alokasiController.terapkan(rekomendasi);
      expect(failed, isFalse);
      expect(alokasiController.errorMessage.value, 'Server gagal');

      await rekomendasiController.pakai(rekomendasi);
      expect(rekomendasiController.errorMessage.value, 'Server gagal');
      expect(rekomendasiController.sedangDipakai.value, isNull);
    });
  });
}
