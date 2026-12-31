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

  /// State lokal untuk menjaga sinkronisasi transaksi pada mode dummy/fallback
  /// selama backend belum tersedia.
  List<TransactionModel>? _fallbackCache;

  /// Reactive list transaksi terakhir yang berhasil dimuat/diubah.
  final transactions = <TransactionModel>[].obs;

  TransactionService({
    this.apiClient,
    this.endpoint = '/transactions',
    this.requireAuth = true,
    this.useDummyFallback = true,
    this.testFetcher,
  });

  List<TransactionModel> _ensureFallbackCache() {
    return _fallbackCache ??= getDummyTransactions();
  }

  void _syncTransactions(List<TransactionModel> items) {
    transactions.assignAll(items);
  }

  void _upsertInList(
    List<TransactionModel> list,
    TransactionModel item, {
    bool insertAtStart = false,
  }) {
    final index = list.indexWhere((t) => t.id == item.id);
    if (index != -1) {
      list[index] = item;
    } else if (insertAtStart) {
      list.insert(0, item);
    } else {
      list.add(item);
    }
  }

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
      final parsed = parseTransactionList(testPayload);
      _syncTransactions(parsed);
      return TransactionFetchResult(
        transactions: parsed,
        isFallbackDummy: false,
      );
    }

    if (testFetcher != null) {
      final raw = await testFetcher!();
      final parsed = parseTransactionList(raw);
      _syncTransactions(parsed);
      return TransactionFetchResult(
        transactions: parsed,
        isFallbackDummy: false,
      );
    }

    final client = _client;
    if (client == null || !client.isInitialized) {
      if (useDummyFallback) {
        final fallback = List<TransactionModel>.from(_ensureFallbackCache());
        _syncTransactions(fallback);
        return TransactionFetchResult(
          transactions: fallback,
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
      final parsed = parseTransactionList(raw);
      _syncTransactions(parsed);
      return TransactionFetchResult(
        transactions: parsed,
        isFallbackDummy: false,
      );
    } on ApiException catch (e) {
      if (e.isUnauthorized || !useDummyFallback) rethrow;
      final fallback = List<TransactionModel>.from(_ensureFallbackCache());
      _syncTransactions(fallback);
      return TransactionFetchResult(
        transactions: fallback,
        isFallbackDummy: true,
      );
    } catch (_) {
      if (!useDummyFallback) rethrow;
      final fallback = List<TransactionModel>.from(_ensureFallbackCache());
      _syncTransactions(fallback);
      return TransactionFetchResult(
        transactions: fallback,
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
      final created = parseTransactionItem(testPayload);
      _upsertInList(transactions, created, insertAtStart: true);
      transactions.refresh();
      return created;
    }

    final client = _client;
    if (client == null || !client.isInitialized) {
      if (useDummyFallback) {
        final cache = _ensureFallbackCache();
        _upsertInList(cache, transaction, insertAtStart: true);
        _syncTransactions(cache);
        return transaction;
      }
      throw const ApiException('ApiClient belum diinisialisasi');
    }

    try {
      final raw = await client.postData(
        endpoint,
        body: _writePayload(transaction),
        requireAuth: requireAuth,
      );
      final created = parseTransactionItem(raw, fallback: transaction);
      _upsertInList(transactions, created, insertAtStart: true);
      transactions.refresh();
      return created;
    } on ApiException catch (e) {
      if (e.isUnauthorized || !useDummyFallback) rethrow;
      final cache = _ensureFallbackCache();
      _upsertInList(cache, transaction, insertAtStart: true);
      _syncTransactions(cache);
      return transaction;
    } catch (_) {
      if (!useDummyFallback) rethrow;
      final cache = _ensureFallbackCache();
      _upsertInList(cache, transaction, insertAtStart: true);
      _syncTransactions(cache);
      return transaction;
    }
  }

  /// Perbarui transaksi yang sudah ada.
  Future<TransactionModel> updateTransaction(
    TransactionModel transaction, {
    Map<String, dynamic>? testPayload,
  }) async {
    if (testPayload != null) {
      final updated = parseTransactionItem(testPayload);
      _upsertInList(transactions, updated);
      transactions.refresh();
      return updated;
    }

    final client = _client;
    if (client == null || !client.isInitialized) {
      if (useDummyFallback) {
        final cache = _ensureFallbackCache();
        _upsertInList(cache, transaction);
        _syncTransactions(cache);
        return transaction;
      }
      throw const ApiException('ApiClient belum diinisialisasi');
    }

    try {
      final raw = await client.putData(
        '$endpoint/${transaction.id}',
        body: _writePayload(transaction),
        requireAuth: requireAuth,
      );
      final updated = parseTransactionItem(raw, fallback: transaction);
      _upsertInList(transactions, updated);
      transactions.refresh();
      return updated;
    } on ApiException catch (e) {
      if (e.isUnauthorized || !useDummyFallback) rethrow;
      final cache = _ensureFallbackCache();
      _upsertInList(cache, transaction);
      _syncTransactions(cache);
      return transaction;
    } catch (_) {
      if (!useDummyFallback) rethrow;
      final cache = _ensureFallbackCache();
      _upsertInList(cache, transaction);
      _syncTransactions(cache);
      return transaction;
    }
  }

  /// Hapus transaksi berdasarkan ID.
  Future<void> deleteTransaction(String transactionId) async {
    final client = _client;
    if (client == null || !client.isInitialized) {
      if (useDummyFallback) {
        final cache = _ensureFallbackCache();
        cache.removeWhere((t) => t.id == transactionId);
        _syncTransactions(cache);
        return;
      }
      throw const ApiException('ApiClient belum diinisialisasi');
    }

    try {
      await client.deleteData(
        '$endpoint/$transactionId',
        requireAuth: requireAuth,
      );
      transactions.removeWhere((t) => t.id == transactionId);
    } on ApiException catch (e) {
      if (e.isUnauthorized || !useDummyFallback) rethrow;
      final cache = _ensureFallbackCache();
      cache.removeWhere((t) => t.id == transactionId);
      _syncTransactions(cache);
    } catch (_) {
      if (!useDummyFallback) rethrow;
      final cache = _ensureFallbackCache();
      cache.removeWhere((t) => t.id == transactionId);
      _syncTransactions(cache);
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

  Map<String, dynamic> _writePayload(TransactionModel transaction) {
    final payload = Map<String, dynamic>.from(transaction.toJson());
    payload.remove('id');
    payload.remove('icon_url');
    payload.remove('merchant_name');
    payload.remove('kategoriId');
    payload.remove('date');
    return payload;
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

  /// Dummy fallback payloads selaras dengan ERD `transactions` (pemasukan & pengeluaran).
  static const List<Map<String, dynamic>> dummyTransactionPayloads = [
    {
      'id': '1',
      'merchant_name': 'Kopi Kenangan',
      'transaction_date': '2026-10-30',
      'type': 'expense',
      'category_id': 'makan_minum',
      'amount': 28000.0,
      'location': '',
    },
    {
      'id': '2',
      'merchant_name': 'GoRide Kantor',
      'transaction_date': '2026-10-29',
      'type': 'expense',
      'category_id': 'transportasi',
      'amount': 18500.0,
      'location': '',
    },
    {
      'id': '3',
      'merchant_name': 'Superindo Groceries',
      'transaction_date': '2026-10-28',
      'type': 'expense',
      'category_id': 'lainnya',
      'amount': 185000.0,
      'location': '',
    },
    {
      'id': '4',
      'merchant_name': 'Spotify Family',
      'transaction_date': '2026-10-27',
      'type': 'expense',
      'category_id': 'hiburan',
      'amount': 86900.0,
      'location': '',
    },
    {
      'id': '5',
      'merchant_name': 'Warteg Bahari',
      'transaction_date': '2026-10-26',
      'type': 'expense',
      'category_id': 'makan_minum',
      'amount': 24000.0,
      'location': '',
    },
    {
      'id': '6',
      'merchant_name': 'Top Up E-Money',
      'transaction_date': '2026-10-25',
      'type': 'expense',
      'category_id': 'transportasi',
      'amount': 100000.0,
      'location': '',
    },
    {
      'id': '7',
      'merchant_name': 'Gaji Bulanan',
      'transaction_date': '2026-10-25',
      'type': 'income',
      'category_id': 'gaji',
      'amount': 5500000.0,
      'location': 'Transfer Bank',
    },
    {
      'id': '8',
      'merchant_name': 'Proyek Freelance UI',
      'transaction_date': '2026-10-20',
      'type': 'income',
      'category_id': 'usaha',
      'amount': 1250000.0,
      'location': 'Transfer Bank',
    },
  ];
}
