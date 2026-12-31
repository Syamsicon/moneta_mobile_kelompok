import 'package:get/get.dart';
import 'package:moneta/models/transaction_model.dart';
import 'package:moneta/network/api_client.dart';
import 'package:moneta/network/api_exception.dart';

class TransactionFetchResult {
  final List<TransactionModel> transactions;
  final bool isFallbackDummy;

  const TransactionFetchResult({
    required this.transactions,
    this.isFallbackDummy = false,
  });
}

class TransactionService extends GetxService {
  final ApiClient? apiClient;
  final String endpoint;
  final bool requireAuth;
  final bool useDummyFallback;

  /// Optional test hook untuk inject raw response sebelum backend siap.
  Future<dynamic> Function()? testFetcher;

  TransactionService({
    this.apiClient,
    this.endpoint = '/transactions',
    this.requireAuth = true,
    this.useDummyFallback = true,
    this.testFetcher,
  });

  ApiClient? get _client {
    if (apiClient != null) return apiClient;
    if (Get.isRegistered<ApiClient>()) return Get.find<ApiClient>();
    return null;
  }

  /// Ambil daftar transaksi dari:
  /// 1. [testPayload] jika diberikan langsung untuk pengujian,
  /// 2. [testFetcher] jika dikonfigurasi untuk pengujian,
  /// 3. [ApiClient] aktif jika sudah diinisialisasi,
  /// 4. Dummy data fallback selama backend belum siap (kecuali HTTP 401).
  Future<TransactionFetchResult> fetchTransactions({
    Map<String, dynamic>? query,
    List<dynamic>? testPayload,
  }) async {
    if (testPayload != null) {
      return TransactionFetchResult(
        transactions: parseTransactionList(testPayload),
        isFallbackDummy: false,
      );
    }

    if (testFetcher != null) {
      final raw = await testFetcher!();
      return TransactionFetchResult(
        transactions: parseTransactionList(raw),
        isFallbackDummy: false,
      );
    }

    final client = _client;
    if (client == null || !client.isInitialized) {
      if (useDummyFallback) {
        return TransactionFetchResult(
          transactions: getDummyTransactions(),
          isFallbackDummy: true,
        );
      }
      throw const ApiException('ApiClient belum diinisialisasi');
    }

    try {
      final raw = await client.getData(
        endpoint,
        query: query,
        requireAuth: requireAuth,
      );
      return TransactionFetchResult(
        transactions: parseTransactionList(raw),
        isFallbackDummy: false,
      );
    } on ApiException catch (e) {
      if (e.isUnauthorized || !useDummyFallback) rethrow;
      return TransactionFetchResult(
        transactions: getDummyTransactions(),
        isFallbackDummy: true,
      );
    } catch (_) {
      if (!useDummyFallback) rethrow;
      return TransactionFetchResult(
        transactions: getDummyTransactions(),
        isFallbackDummy: true,
      );
    }
  }

  /// Buat transaksi baru.
  Future<TransactionModel> createTransaction(
    TransactionModel transaction, {
    Map<String, dynamic>? testPayload,
  }) async {
    if (testPayload != null) {
      return parseTransactionItem(testPayload);
    }

    final client = _client;
    if (client == null || !client.isInitialized) {
      if (useDummyFallback) return transaction;
      throw const ApiException('ApiClient belum diinisialisasi');
    }

    try {
      final raw = await client.postData(
        endpoint,
        body: transaction.toJson(),
        requireAuth: requireAuth,
      );
      return parseTransactionItem(raw, fallback: transaction);
    } on ApiException catch (e) {
      if (e.isUnauthorized || !useDummyFallback) rethrow;
      return transaction;
    } catch (_) {
      if (!useDummyFallback) rethrow;
      return transaction;
    }
  }

  /// Perbarui transaksi yang sudah ada.
  Future<TransactionModel> updateTransaction(
    TransactionModel transaction, {
    Map<String, dynamic>? testPayload,
  }) async {
    if (testPayload != null) {
      return parseTransactionItem(testPayload);
    }

    final client = _client;
    if (client == null || !client.isInitialized) {
      if (useDummyFallback) return transaction;
      throw const ApiException('ApiClient belum diinisialisasi');
    }

    try {
      final raw = await client.putData(
        '$endpoint/${transaction.id}',
        body: transaction.toJson(),
        requireAuth: requireAuth,
      );
      return parseTransactionItem(raw, fallback: transaction);
    } on ApiException catch (e) {
      if (e.isUnauthorized || !useDummyFallback) rethrow;
      return transaction;
    } catch (_) {
      if (!useDummyFallback) rethrow;
      return transaction;
    }
  }

  /// Hapus transaksi berdasarkan ID.
  Future<void> deleteTransaction(String transactionId) async {
    final client = _client;
    if (client == null || !client.isInitialized) {
      if (useDummyFallback) return;
      throw const ApiException('ApiClient belum diinisialisasi');
    }

    try {
      await client.deleteData(
        '$endpoint/$transactionId',
        requireAuth: requireAuth,
      );
    } on ApiException catch (e) {
      if (e.isUnauthorized || !useDummyFallback) rethrow;
    } catch (_) {
      if (!useDummyFallback) rethrow;
    }
  }

  List<TransactionModel> getDummyTransactions() =>
      parseTransactionList(dummyTransactionPayloads);

  List<TransactionModel> parseTransactionList(dynamic raw) {
    final list = _extractList(raw);
    final seenIds = <String>{};
    final result = <TransactionModel>[];

    for (final tx in TransactionModel.listFromJson(list)) {
      final effectiveId =
          tx.id.isNotEmpty ? tx.id : 'tx_${result.length + 1}';
      if (!seenIds.add(effectiveId)) continue;
      final normalized = tx.id.isNotEmpty ? tx : tx.copyWith(id: effectiveId);
      result.add(normalized);
    }
    return result;
  }

  TransactionModel parseTransactionItem(
    dynamic raw, {
    TransactionModel? fallback,
  }) {
    final map = _extractMap(raw);
    if (map != null) {
      return TransactionModel.fromJson(map);
    }
    if (fallback != null) return fallback;
    throw const ApiException('Format respons transaksi tidak valid');
  }

  List<dynamic> _extractList(dynamic raw) {
    if (raw is List) return raw;
    if (raw is Map) {
      final data = raw['data'] ?? raw['transactions'];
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

  /// Dummy fallback payloads selaras dengan data transaksi Dashboard & Riwayat.
  static const List<Map<String, dynamic>> dummyTransactionPayloads = [
    {
      'id': '1',
      'merchant_name': 'Kopi Kenangan',
      'transaction_date': '2026-10-30',
      'category_id': 'makan_minum',
      'amount': -28000.0,
      'location': '',
    },
    {
      'id': '2',
      'merchant_name': 'GoRide Kantor',
      'transaction_date': '2026-10-29',
      'category_id': 'transportasi',
      'amount': -18500.0,
      'location': '',
    },
    {
      'id': '3',
      'merchant_name': 'Superindo Groceries',
      'transaction_date': '2026-10-28',
      'category_id': 'lainnya',
      'amount': -185000.0,
      'location': '',
    },
    {
      'id': '4',
      'merchant_name': 'Spotify Family',
      'transaction_date': '2026-10-27',
      'category_id': 'hiburan',
      'amount': -86900.0,
      'location': '',
    },
    {
      'id': '5',
      'merchant_name': 'Warteg Bahari',
      'transaction_date': '2026-10-26',
      'category_id': 'makan_minum',
      'amount': -24000.0,
      'location': '',
    },
    {
      'id': '6',
      'merchant_name': 'Top Up E-Money',
      'transaction_date': '2026-10-25',
      'category_id': 'transportasi',
      'amount': -100000.0,
      'location': '',
    },
  ];
}
