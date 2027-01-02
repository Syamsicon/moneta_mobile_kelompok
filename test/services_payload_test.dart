import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:moneta/controllers/edit_transaksi_controller.dart';
import 'package:moneta/controllers/pencatatan_controller.dart';
import 'package:moneta/models/alokasi_model.dart';
import 'package:moneta/models/kategori_catalog.dart';
import 'package:moneta/models/kategori_model.dart';
import 'package:moneta/models/transaction_model.dart';
import 'package:moneta/network/api_client.dart';
import 'package:moneta/network/api_exception.dart';
import 'package:moneta/services/alokasi_service.dart';
import 'package:moneta/services/transaction_service.dart';
import 'package:moneta/views/pencatatan_view.dart';

class _BinaryPutCall {
  final String url;
  final List<int> bytes;
  final String contentType;

  const _BinaryPutCall({
    required this.url,
    required this.bytes,
    required this.contentType,
  });
}

class _FakeReceiptApiClient extends ApiClient {
  final List<Map<String, dynamic>> uploadUrlCalls = [];
  final List<Map<String, dynamic>> readUrlCalls = [];
  final List<_BinaryPutCall> binaryPutCalls = [];
  final List<Map<String, dynamic>> postCalls = [];
  final List<Map<String, dynamic>> putCalls = [];
  final List<Map<String, dynamic>> deleteCalls = [];

  dynamic uploadUrlResponse = {
    'bucket': 'storage-moneta',
    'path':
        '2bc437e4-c7ab-42b8-9e8a-bf28445f383c/2026/12/upload1-e91c550d.jpg',
    'signedUrl':
        'https://storage.example.com/object/upload/sign/storage-moneta/2bc437e4-c7ab-42b8-9e8a-bf28445f383c/2026/12/upload1-e91c550d.jpg?token=abc',
    'token': 'token-super-panjang',
  };
  Object? uploadUrlError;
  Object? binaryPutError;
  dynamic Function(String path, dynamic body)? postResponseBuilder;
  dynamic Function(String path, dynamic body)? putResponseBuilder;

  @override
  bool get isInitialized => true;

  @override
  String? get baseUrl => 'http://localhost:3001';

  @override
  Future<dynamic> getData(
    String path, {
    Map<String, dynamic>? query,
    bool requireAuth = false,
  }) async {
    if (path == '/storage/receipts/read-url') {
      readUrlCalls.add({
        'path': path,
        'query': query,
        'requireAuth': requireAuth,
      });
      final storagePath = query?['path'] ?? '';
      return {
        'url':
            'https://storage.example.com/object/sign/storage-moneta/$storagePath?token=read123',
        'expiresAt': '2027-01-02T03:40:00.000Z',
      };
    }
    throw UnimplementedError('Unexpected GET $path');
  }

  @override
  Future<void> putBinaryUrl(
    String url, {
    required List<int> bytes,
    required String contentType,
    Duration timeout = const Duration(seconds: 30),
  }) async {
    binaryPutCalls.add(
      _BinaryPutCall(
        url: url,
        bytes: bytes,
        contentType: contentType,
      ),
    );
    if (binaryPutError != null) throw binaryPutError!;
  }

  @override
  Future<dynamic> postData(
    String path, {
    dynamic body,
    bool requireAuth = false,
  }) async {
    final map = Map<String, dynamic>.from(body as Map);
    if (path == '/storage/receipts/upload-url') {
      uploadUrlCalls.add({
        'path': path,
        'body': map,
        'requireAuth': requireAuth,
      });
      if (uploadUrlError != null) throw uploadUrlError!;
      return uploadUrlResponse;
    }
    postCalls.add({'path': path, 'body': map, 'requireAuth': requireAuth});
    if (postResponseBuilder != null) {
      return postResponseBuilder!(path, map);
    }
    return {'id': 'tx_server_1', ...map};
  }

  @override
  Future<dynamic> putData(
    String path, {
    dynamic body,
    bool requireAuth = false,
  }) async {
    final map = Map<String, dynamic>.from(body as Map);
    putCalls.add({'path': path, 'body': map, 'requireAuth': requireAuth});
    if (putResponseBuilder != null) {
      return putResponseBuilder!(path, map);
    }
    return {'id': path.split('/').last, ...map};
  }

  @override
  Future<dynamic> deleteData(
    String path, {
    Map<String, dynamic>? query,
    bool requireAuth = false,
  }) async {
    deleteCalls.add({
      'path': path,
      'query': query,
      'requireAuth': requireAuth,
    });
    return {'deleted': true};
  }
}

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

  group('Bukti receipt persistence & signed-URL upload flow', () {
    Future<File> createTempReceiptFile(String filename) async {
      final dir = await Directory.systemTemp.createTemp('moneta_receipt_test_');
      final file = File('${dir.path}${Platform.pathSeparator}$filename');
      await file.writeAsBytes(const [0xFF, 0xD8, 0xFF, 0xE0, 0x01, 0x02]);
      addTearDown(() async {
        if (await dir.exists()) {
          await dir.delete(recursive: true);
        }
      });
      return file;
    }

    test('parses receipt_image_url variants, serializes null when cleared, and detects remote URLs',
        () {
      expect(
        TransactionModel.isRemoteUrl('https://cdn.example.com/a.jpg'),
        isTrue,
      );
      expect(
        TransactionModel.isRemoteUrl('http://localhost:3001/uploads/a.jpg'),
        isTrue,
      );
      expect(TransactionModel.isRemoteUrl('/tmp/local.jpg'), isFalse);
      expect(TransactionModel.isRemoteUrl(''), isFalse);
      expect(TransactionModel.isRemoteUrl(null), isFalse);

      expect(
        TransactionModel.isStoragePath(
          '2bc437e4-c7ab-42b8-9e8a-bf28445f383c/2026/12/upload1-e91c550d.jpg',
        ),
        isTrue,
      );
      expect(
        TransactionModel.isStoragePath('user-1/2027/01/receipt.png'),
        isTrue,
      );
      expect(
        TransactionModel.isStoragePath('user-1/2027/09/receipt.webp'),
        isTrue,
      );
      expect(TransactionModel.isStoragePath('/tmp/local.jpg'), isFalse);
      expect(
        TransactionModel.isStoragePath(r'C:\Users\test\2026\12\local.jpg'),
        isFalse,
      );
      expect(
        TransactionModel.isStoragePath('https://cdn.example.com/2026/12/a.jpg'),
        isFalse,
      );
      expect(TransactionModel.isStoragePath(''), isFalse);
      expect(TransactionModel.isStoragePath(null), isFalse);

      final snake = TransactionModel.fromJson({
        'id': 'tx_r1',
        'title': 'Kopi',
        'amount': -25000,
        'receipt_image_url': '  https://cdn.example.com/r1.jpg  ',
      });
      expect(snake.iconUrl, 'https://cdn.example.com/r1.jpg');
      expect(snake.toJson()['receipt_image_url'], 'https://cdn.example.com/r1.jpg');

      final camel = TransactionModel.fromJson({
        'id': 'tx_r2',
        'title': 'Teh',
        'amount': -15000,
        'receiptImageUrl': 'https://cdn.example.com/r2.jpg',
      });
      expect(camel.iconUrl, 'https://cdn.example.com/r2.jpg');

      final blank = TransactionModel.fromJson({
        'id': 'tx_r3',
        'title': 'Air',
        'amount': -5000,
        'receipt_image_url': '   ',
      });
      expect(blank.iconUrl, isNull);

      final cleared = snake.copyWith(clearIconUrl: true);
      expect(cleared.iconUrl, isNull);
      expect(cleared.toJson().containsKey('receipt_image_url'), isTrue);
      expect(cleared.toJson()['receipt_image_url'], isNull);
    });

    test('createTransaction without receipt skips upload-url and PUT and sends null',
        () async {
      final api = _FakeReceiptApiClient();
      final service = TransactionService(apiClient: api);

      final draft = TransactionModel(
        id: 'local_no_file',
        merchantName: 'Parkir',
        date: '2027-01-02',
        location: 'Kampus',
        amount: -5000,
        kategoriId: 'transportasi',
      );

      final created = await service.createTransaction(draft);
      expect(api.uploadUrlCalls, isEmpty);
      expect(api.binaryPutCalls, isEmpty);
      expect(api.postCalls.length, 1);
      final body = api.postCalls.first['body'] as Map<String, dynamic>;
      expect(body.containsKey('receipt_image_url'), isTrue);
      expect(body['receipt_image_url'], isNull);
      expect(created.iconUrl, isNull);
    });

    test('createTransaction requests signed URL, PUTs raw bytes, clamps long filenames, and stores path',
        () async {
      final tempFile = await createTempReceiptFile('struk_kopi.jpg');
      final api = _FakeReceiptApiClient();
      final service = TransactionService(apiClient: api);

      final draft = TransactionModel(
        id: 'local_1',
        merchantName: 'Kopi Kenangan',
        date: '2027-01-02',
        location: 'Bandung',
        amount: -28000,
        kategoriId: 'makan_minum',
        iconUrl: tempFile.path,
      );

      final created = await service.createTransaction(draft);

      expect(api.uploadUrlCalls.length, 1);
      final uploadReq = api.uploadUrlCalls.first;
      expect(uploadReq['path'], '/storage/receipts/upload-url');
      expect(uploadReq['requireAuth'], isTrue);
      expect(uploadReq['body'], {
        'mimeType': 'image/jpeg',
        'fileName': 'struk_kopi.jpg',
        'transactionDate': '2027-01-02',
      });

      expect(api.binaryPutCalls.length, 1);
      final binaryCall = api.binaryPutCalls.first;
      expect(
        binaryCall.url,
        'https://storage.example.com/object/upload/sign/storage-moneta/2bc437e4-c7ab-42b8-9e8a-bf28445f383c/2026/12/upload1-e91c550d.jpg?token=abc',
      );
      expect(binaryCall.contentType, 'image/jpeg');
      expect(binaryCall.bytes, const [0xFF, 0xD8, 0xFF, 0xE0, 0x01, 0x02]);

      expect(api.postCalls.length, 1);
      final sentBody = api.postCalls.first['body'] as Map<String, dynamic>;
      const expectedPath =
          '2bc437e4-c7ab-42b8-9e8a-bf28445f383c/2026/12/upload1-e91c550d.jpg';
      expect(sentBody['receipt_image_url'], expectedPath);
      expect(created.iconUrl, expectedPath);

      // Optional transactionDate is omitted when empty.
      await service.createTransaction(draft.copyWith(date: ''));
      expect(
        (api.uploadUrlCalls.last['body'] as Map<String, dynamic>)
            .containsKey('transactionDate'),
        isFalse,
      );

      // Long filename (>120 chars) is clamped while preserving extension.
      final longName = '${'a' * 140}.jpg';
      final longTempFile = await createTempReceiptFile(longName);
      await service.createTransaction(draft.copyWith(iconUrl: longTempFile.path));
      final sentFileName = (api.uploadUrlCalls.last['body']
          as Map<String, dynamic>)['fileName'] as String;
      expect(sentFileName.length, lessThanOrEqualTo(120));
      expect(sentFileName.endsWith('.jpg'), isTrue);
    });

    test('updateTransaction skips upload for storage path, uploads replacement PNG, and sends null when cleared',
        () async {
      final replacementFile = await createTempReceiptFile('baru.png');
      final api = _FakeReceiptApiClient()
        ..uploadUrlResponse = {
          'bucket': 'storage-moneta',
          'path': 'user-1/2027/01/baru-uuid.png',
          'signedUrl':
              'https://storage.example.com/upload/baru-uuid.png?token=xyz',
          'token': 'xyz',
        };
      final service = TransactionService(apiClient: api);

      const existingPath =
          '2bc437e4-c7ab-42b8-9e8a-bf28445f383c/2026/12/lama.jpg';
      final existing = TransactionModel(
        id: 'tx_10',
        merchantName: 'Makan Siang',
        date: '2027-01-02',
        location: 'Kantin',
        amount: -35000,
        kategoriId: 'makan_minum',
        iconUrl: existingPath,
      );

      // Keep existing private storage path -> no upload call.
      await service.updateTransaction(existing);
      expect(api.uploadUrlCalls, isEmpty);
      expect(api.binaryPutCalls, isEmpty);
      expect(
        (api.putCalls.last['body'] as Map<String, dynamic>)['receipt_image_url'],
        existingPath,
      );

      // Replace with new local PNG file -> 2-step upload and stores new path.
      await service.updateTransaction(
        existing.copyWith(iconUrl: replacementFile.path),
      );
      expect(api.uploadUrlCalls.length, 1);
      expect(
        (api.uploadUrlCalls.last['body'] as Map<String, dynamic>)['mimeType'],
        'image/png',
      );
      expect(api.binaryPutCalls.length, 1);
      expect(api.binaryPutCalls.last.contentType, 'image/png');
      expect(
        (api.putCalls.last['body'] as Map<String, dynamic>)['receipt_image_url'],
        'user-1/2027/01/baru-uuid.png',
      );

      // Clear receipt -> no upload call and sends explicit null.
      await service.updateTransaction(
        existing.copyWith(clearIconUrl: true),
      );
      expect(api.uploadUrlCalls.length, 1);
      expect(api.binaryPutCalls.length, 1);
      final clearedBody = api.putCalls.last['body'] as Map<String, dynamic>;
      expect(clearedBody.containsKey('receipt_image_url'), isTrue);
      expect(clearedBody['receipt_image_url'], isNull);
    });

    test('upload HTTP errors on step 1 or step 2 propagate and prevent POST /transactions',
        () async {
      final tempFile = await createTempReceiptFile('gagal.jpg');
      final api = _FakeReceiptApiClient();
      final service = TransactionService(
        apiClient: api,
        useDummyFallback: true,
      );

      final draft = TransactionModel(
        id: 'local_err',
        merchantName: 'Error Test',
        date: '2027-01-02',
        location: 'Bandung',
        amount: -10000,
        kategoriId: 'lainnya',
        iconUrl: tempFile.path,
      );

      // Step 1 errors (401 & 500)
      api.uploadUrlError = const ApiException('Storage gagal', statusCode: 500);
      await expectLater(
        () => service.createTransaction(draft),
        throwsA(
          isA<ApiException>()
              .having((e) => e.statusCode, 'statusCode', 500)
              .having((e) => e.message, 'message', 'Storage gagal'),
        ),
      );
      expect(api.binaryPutCalls, isEmpty);
      expect(api.postCalls, isEmpty);

      api.uploadUrlError = const ApiException('Unauthorized', statusCode: 401);
      await expectLater(
        () => service.createTransaction(draft),
        throwsA(isA<ApiException>().having((e) => e.isUnauthorized, '401', isTrue)),
      );
      expect(api.binaryPutCalls, isEmpty);
      expect(api.postCalls, isEmpty);

      // Step 2 errors (403 & 500)
      api.uploadUrlError = null;
      api.binaryPutError = const ApiException('Forbidden', statusCode: 403);
      await expectLater(
        () => service.createTransaction(draft),
        throwsA(isA<ApiException>().having((e) => e.statusCode, 'statusCode', 403)),
      );
      expect(api.postCalls, isEmpty);

      api.binaryPutError = const ApiException('Object storage error', statusCode: 500);
      await expectLater(
        () => service.createTransaction(draft),
        throwsA(isA<ApiException>().having((e) => e.statusCode, 'statusCode', 500)),
      );
      expect(api.postCalls, isEmpty);
    });

    test('parseTransactionItem preserves fallback receipt URL when omitted and clears on explicit null',
        () {
      final service = TransactionService();
      final fallback = TransactionModel(
        id: 'tx_p1',
        merchantName: 'Toko',
        date: '2027-01-02',
        location: 'Bandung',
        amount: -50000,
        kategoriId: 'lainnya',
        iconUrl: 'https://cdn.example.com/saved.jpg',
      );

      final omitted = service.parseTransactionItem(
        {'id': 'tx_p1', 'title': 'Toko', 'amount': -50000},
        fallback: fallback,
      );
      expect(omitted.iconUrl, 'https://cdn.example.com/saved.jpg');

      final explicitNull = service.parseTransactionItem(
        {
          'id': 'tx_p1',
          'title': 'Toko',
          'amount': -50000,
          'receipt_image_url': null,
        },
        fallback: fallback,
      );
      expect(explicitNull.iconUrl, isNull);
    });

    testWidgets('PencatatanView renders remote receipt URL with NetworkImage',
        (WidgetTester tester) async {
      final controller = Get.put<PencatatanController>(
        PencatatanController(service: TransactionService()),
      );
      controller.isAdvancedOpen.value = true;
      controller.buktiPath.value = 'https://cdn.example.com/receipt.jpg';

      await tester.pumpWidget(
        const GetMaterialApp(
          home: PencatatanView(),
        ),
      );
      await tester.pump();

      final imageFinder = find.byType(Image);
      expect(imageFinder, findsOneWidget);
      final image = tester.widget<Image>(imageFinder);
      expect(image.image, isA<NetworkImage>());
      expect(
        (image.image as NetworkImage).url,
        'https://cdn.example.com/receipt.jpg',
      );
    });

    test('getReceiptReadUrl calls GET /storage/receipts/read-url with auth and returns signed read URL',
        () async {
      final api = _FakeReceiptApiClient();
      final service = TransactionService(apiClient: api);
      const storagePath =
          '2bc437e4-c7ab-42b8-9e8a-bf28445f383c/2026/12/upload1-e91c550d.jpg';

      final readUrl = await service.getReceiptReadUrl(storagePath);

      expect(api.readUrlCalls.length, 1);
      expect(api.readUrlCalls.first['path'], '/storage/receipts/read-url');
      expect(api.readUrlCalls.first['query'], {'path': storagePath});
      expect(api.readUrlCalls.first['requireAuth'], isTrue);
      expect(
        readUrl,
        'https://storage.example.com/object/sign/storage-moneta/$storagePath?token=read123',
      );
    });

    testWidgets(
        'EditTransaksiController resolves private storage path into NetworkImage while keeping buktiPath intact',
        (WidgetTester tester) async {
      const storagePath =
          '2bc437e4-c7ab-42b8-9e8a-bf28445f383c/2026/12/upload1-e91c550d.jpg';
      final api = _FakeReceiptApiClient();
      final service = TransactionService(apiClient: api);
      final existingTx = TransactionModel(
        id: 'tx_edit_1',
        merchantName: 'Kopi Kenangan',
        date: '2026-12-30',
        location: 'Bandung',
        amount: -28000,
        kategoriId: 'makan_minum',
        iconUrl: storagePath,
      );

      await tester.pumpWidget(
        GetMaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () => Get.to(
                  () => const PencatatanView(isEdit: true),
                  arguments: existingTx,
                  binding: BindingsBuilder(() {
                    Get.put<EditTransaksiController>(
                      EditTransaksiController(service: service),
                    );
                  }),
                ),
                child: const Text('Open Edit'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open Edit'));
      await tester.pumpAndSettle();

      final editController = Get.find<EditTransaksiController>();
      expect(editController.buktiPath.value, storagePath);
      expect(api.readUrlCalls.length, 1);
      expect(api.readUrlCalls.first['query'], {'path': storagePath});
      expect(
        editController.buktiPreviewUrl.value,
        'https://storage.example.com/object/sign/storage-moneta/$storagePath?token=read123',
      );

      final imageFinder = find.byType(Image);
      expect(imageFinder, findsOneWidget);
      final image = tester.widget<Image>(imageFinder);
      expect(image.image, isA<NetworkImage>());
      expect(
        (image.image as NetworkImage).url,
        'https://storage.example.com/object/sign/storage-moneta/$storagePath?token=read123',
      );
    });

    testWidgets(
        'shows delete button in top AppBar only on edit mode and confirms before deleting',
        (WidgetTester tester) async {
      Get.put<PencatatanController>(
        PencatatanController(service: TransactionService()),
      );
      await tester.pumpWidget(
        const GetMaterialApp(
          home: PencatatanView(),
        ),
      );
      await tester.pump();
      expect(find.byTooltip('Hapus transaksi'), findsNothing);

      final api = _FakeReceiptApiClient();
      final service = TransactionService(apiClient: api);
      final existingTx = TransactionModel(
        id: 'tx_del_1',
        merchantName: 'Parkir Mall',
        date: '2026-12-30',
        location: 'Bandung',
        amount: -10000,
        kategoriId: 'transportasi',
      );

      await tester.pumpWidget(
        GetMaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () => Get.to(
                  () => const PencatatanView(isEdit: true),
                  arguments: existingTx,
                  binding: BindingsBuilder(() {
                    Get.put<EditTransaksiController>(
                      EditTransaksiController(service: service),
                    );
                  }),
                ),
                child: const Text('Open Edit'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open Edit'));
      await tester.pumpAndSettle();

      final deleteBtn = find.descendant(
        of: find.byType(AppBar),
        matching: find.byTooltip('Hapus transaksi'),
      );
      expect(deleteBtn, findsOneWidget);

      // Cancel keeps transaction intact.
      await tester.tap(deleteBtn);
      await tester.pumpAndSettle();
      expect(find.text('Hapus Transaksi'), findsOneWidget);
      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text('Batal'),
        ),
      );
      await tester.pumpAndSettle();
      expect(api.deleteCalls, isEmpty);

      // Confirm deletes transaction and returns to previous route.
      await tester.tap(deleteBtn);
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text('Hapus'),
        ),
      );
      await tester.pumpAndSettle();

      expect(api.deleteCalls.length, 1);
      expect(api.deleteCalls.first['path'], '/transactions/tx_del_1');
      expect(api.deleteCalls.first['requireAuth'], isTrue);
      expect(find.text('Open Edit'), findsOneWidget);

      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
    });
  });
}
