import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:moneta/controllers/pencatatan_controller.dart';
import 'package:moneta/models/alokasi_model.dart';
import 'package:moneta/models/kategori_catalog.dart';
import 'package:moneta/models/kategori_model.dart';
import 'package:moneta/models/transaction_model.dart';
import 'package:moneta/network/api_client.dart';
import 'package:moneta/network/api_exception.dart';
import 'package:moneta/services/alokasi_service.dart';
import 'package:moneta/services/transaction_service.dart';

const List<Map<String, dynamic>> _testAlokasiPayloads = [
  {
    'id': 'api_alokasi_1',
    'user_id': 'user_1',
    'name': 'Rencana Uji Alokasi',
    'allocation_items': [
      {'category_id': 'kesehatan', 'base_amount': '500000.00'},
      {'category_id': 'pendidikan', 'base_amount': 1000000},
    ],
  },
];

const List<Map<String, dynamic>> _testTransactionPayloads = [
  {
    'id': 'tx_api_1',
    'merchant_name': 'Klinik Sehat',
    'transaction_date': '2026-12-01',
    'category_id': 'kesehatan',
    'amount': '150000.00',
    'type': 'expense',
    'location': 'Bandung',
    'description': 'Cek rutin',
  },
  {
    'id': 'tx_api_2',
    'merchantName': 'Gaji Bulanan',
    'date': '2026-12-02',
    'kategoriId': 'tabungan',
    'amount': 5000000,
    'type': 'income',
    'location': 'Transfer Bank',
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

  group('AlokasiService', () {
    test('falls back to dummy plans when ApiClient is not initialized',
        () async {
      final service = AlokasiService();
      final result = await service.fetchAlokasiPlans();

      expect(result.isFallbackDummy, isTrue);
      expect(
        result.plannings.map((p) => p.title).toList(),
        ['Bulanan Utama', 'Mode Hemat', 'Dana Liburan'],
      );
    });

    test('loads test payload and supports saveAllocations / updateSingleAllocation',
        () async {
      final service = AlokasiService(
        testFetcher: () async => {'data': _testAlokasiPayloads},
      );

      final result = await service.fetchAlokasiPlans();
      expect(result.isFallbackDummy, isFalse);
      expect(result.plannings.length, 1);

      final plan = result.plannings.first;
      expect(plan.totalAlokasi, 1500000.0);

      final updatedSingle = await service.updateSingleAllocation(
        plan,
        AlokasiModel(
          kategori: KategoriCatalog.kesehatan,
          isSelected: true,
          amount: 800000,
        ),
      );
      expect(updatedSingle.totalAlokasi, 1800000.0);

      final updatedList = await service.saveAllocations(
        updatedSingle,
        [
          AlokasiModel(
            kategori: KategoriCatalog.tabungan,
            isSelected: true,
            amount: 2000000,
          ),
        ],
      );
      expect(
        updatedList.allocations.length,
        KategoriCatalog.expenseCategories.length,
      );
      expect(updatedList.selectedAllocations.length, 1);
      expect(updatedList.totalAlokasi, 2000000.0);
    });

    test('does not mask 401 unauthorized with dummy fallback', () async {
      final client = await ApiClient().init(
        baseUrl: 'http://localhost:9999',
        tokenProvider: () async => null,
      );
      final service = AlokasiService(
        apiClient: client,
        requireAuth: true,
        useDummyFallback: true,
      );

      await expectLater(
        () => service.fetchAlokasiPlans(),
        throwsA(
          isA<ApiException>().having((e) => e.isUnauthorized, '401', isTrue),
        ),
      );
    });
  });

  group('TransactionModel & TransactionService', () {
    test('parses snake_case ERD & legacy camelCase payloads and round-trips',
        () {
      final parsed = TransactionModel.listFromJson(_testTransactionPayloads);
      expect(parsed.length, 2);

      final expense = parsed[0];
      expect(expense.id, 'tx_api_1');
      expect(expense.merchantName, 'Klinik Sehat');
      expect(expense.date, '2026-12-01');
      expect(expense.kategoriId, 'kesehatan');
      expect(expense.amount, -150000.0);
      expect(expense.location, 'Bandung');
      expect(expense.description, 'Cek rutin');

      final income = parsed[1];
      expect(income.id, 'tx_api_2');
      expect(income.merchantName, 'Gaji Bulanan');
      expect(income.kategoriId, 'tabungan');
      expect(income.amount, 5000000.0);

      final roundTrippedJson = expense.toJson();
      expect(roundTrippedJson['type'], 'expense');
      expect(roundTrippedJson['amount'], 150000.0);

      final roundTripped = TransactionModel.fromJson(roundTrippedJson);
      expect(roundTripped.id, expense.id);
      expect(roundTripped.merchantName, expense.merchantName);
      expect(roundTripped.date, expense.date);
      expect(roundTripped.kategoriId, expense.kategoriId);
      expect(roundTripped.amount, expense.amount);
      expect(roundTripped.description, expense.description);

      // Missing kategoriId defaults safely by transaction type
      final fallbackExpenseCat = TransactionModel.fromJson({
        'id': 'tx_no_cat',
        'merchant_name': 'Warung',
        'amount': -10000,
      });
      expect(fallbackExpenseCat.kategoriId, KategoriCatalog.lainnya.id);

      final fallbackIncomeCat = TransactionModel.fromJson({
        'id': 'tx_inc_no_cat',
        'merchant_name': 'Transfer Masuk',
        'type': 'income',
        'amount': 250000,
      });
      expect(
        fallbackIncomeCat.kategoriId,
        KategoriCatalog.pemasukanLainnya.id,
      );
      expect(fallbackIncomeCat.isIncome, isTrue);
      expect(fallbackIncomeCat.kategori.type, KategoriType.income);
    });

    test(
        'falls back to 8 dummy transactions (expenses & income) when ApiClient is not initialized',
        () async {
      final service = TransactionService();
      final result = await service.fetchTransactions();

      expect(result.isFallbackDummy, isTrue);
      expect(result.transactions.length, 8);
      expect(result.transactions.first.merchantName, 'Kopi Kenangan');
      expect(
        result.transactions.where((t) => t.isIncome).length,
        2,
      );
      expect(
        result.transactions
            .where((t) => t.isIncome)
            .every((t) => t.kategori.type == KategoriType.income),
        isTrue,
      );
    });

    test('PencatatanController filters categories by selected transaction type',
        () {
      final controller = PencatatanController();

      expect(controller.selectedType.value, KategoriType.expense);
      expect(controller.daftarKategori, KategoriCatalog.expenseCategories);

      controller.pilihKategori(KategoriCatalog.makanMinum);
      expect(controller.selectedKategori.value, KategoriCatalog.makanMinum);

      controller.pilihTipe(KategoriType.income);
      expect(controller.isIncome, isTrue);
      expect(controller.daftarKategori, KategoriCatalog.incomeCategories);
      expect(controller.selectedKategori.value, isNull);

      controller.pilihKategori(KategoriCatalog.gaji);
      expect(controller.selectedKategori.value, KategoriCatalog.gaji);

      controller.onClose();
    });

    test('loads test payload via envelope and deduplicates IDs', () async {
      final service = TransactionService(
        testFetcher: () async => {
          'data': [
            _testTransactionPayloads[0],
            {
              'id': 'tx_api_1',
              'merchant_name': 'Duplikat Harus Diabaikan',
              'amount': -999999,
            },
            _testTransactionPayloads[1],
          ],
        },
      );

      final result = await service.fetchTransactions();
      expect(result.isFallbackDummy, isFalse);
      expect(result.transactions.length, 2);
      expect(result.transactions.first.merchantName, 'Klinik Sehat');
    });

    test('does not mask 401 unauthorized with dummy fallback', () async {
      final client = await ApiClient().init(
        baseUrl: 'http://localhost:9999',
        tokenProvider: () async => '',
      );
      final service = TransactionService(
        apiClient: client,
        requireAuth: true,
        useDummyFallback: true,
      );

      await expectLater(
        () => service.fetchTransactions(),
        throwsA(
          isA<ApiException>().having((e) => e.isUnauthorized, '401', isTrue),
        ),
      );
    });
  });
}
