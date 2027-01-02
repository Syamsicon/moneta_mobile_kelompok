import 'dart:io';

import 'package:get/get.dart';
import 'package:moneta/models/transaction_model.dart';
import 'package:moneta/models/transaction_summary_model.dart';
import 'package:moneta/network/api_client.dart';
import 'package:moneta/network/api_exception.dart';

class TransactionFetchResult {
  final List<TransactionModel> transactions;
  final bool isFallbackDummy;
  final bool hasMore;

  const TransactionFetchResult({
    required this.transactions,
    this.isFallbackDummy = false,
    this.hasMore = false,
  });
}

class TransactionService extends GetxService {
  final ApiClient? apiClient;
  final String endpoint;
  final String summaryEndpoint;
  final String receiptUploadEndpoint;
  final String receiptReadEndpoint;
  final bool requireAuth;
  final bool useDummyFallback;

  /// Optional test hook untuk inject raw response sebelum backend siap.
  Future<dynamic> Function()? testFetcher;

  /// State lokal untuk menjaga sinkronisasi transaksi pada mode dummy/fallback
  /// selama backend belum tersedia.
  List<TransactionModel>? _fallbackCache;

  /// Reactive list transaksi terakhir yang berhasil dimuat/diubah.
  final transactions = <TransactionModel>[].obs;

  /// Ringkasan transaksi terakhir dari `GET /transactions/summary`.
  final summary = Rxn<TransactionSummaryModel>();

  TransactionService({
    this.apiClient,
    this.endpoint = '/transactions',
    this.summaryEndpoint = '/transactions/summary',
    this.receiptUploadEndpoint = '/storage/receipts/upload-url',
    this.receiptReadEndpoint = '/storage/receipts/read-url',
    this.requireAuth = true,
    this.useDummyFallback = true,
    this.testFetcher,
  });

  /// Membersihkan seluruh state in-memory agar tidak bocor lintas akun saat logout.
  void resetState() {
    transactions.clear();
    summary.value = null;
    _fallbackCache = null;
  }

  List<TransactionModel> _ensureFallbackCache() {
    return _fallbackCache ??= getDummyTransactions();
  }

  void _syncTransactions(
    List<TransactionModel> items, {
    bool append = false,
  }) {
    if (!append) {
      transactions.assignAll(items);
      return;
    }
    final existingIds = transactions.map((t) => t.id).toSet();
    for (final item in items) {
      if (existingIds.add(item.id)) {
        transactions.add(item);
      }
    }
    transactions.refresh();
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
  ///
  /// Mendukung pagination (`limit`, `offset`, `append`) dengan query `snake_case`
  /// sesuai DTO `QueryTransactionsDto` di BE.
  Future<TransactionFetchResult> fetchTransactions({
    Map<String, dynamic>? query,
    int? limit,
    int? offset,
    bool append = false,
    List<dynamic>? testPayload,
  }) async {
    final effectiveQuery = <String, dynamic>{
      ...?query,
      'limit': ?limit,
      'offset': ?offset,
    };
    final effectiveLimit = limit ??
        (effectiveQuery['limit'] is int
            ? effectiveQuery['limit'] as int
            : int.tryParse('${effectiveQuery['limit'] ?? ''}'));

    bool resolveHasMore(int fetchedCount) =>
        effectiveLimit != null && effectiveLimit > 0
            ? fetchedCount >= effectiveLimit
            : false;

    if (testPayload != null) {
      final parsed = parseTransactionList(testPayload);
      _syncTransactions(parsed, append: append);
      return TransactionFetchResult(
        transactions: parsed,
        isFallbackDummy: false,
        hasMore: resolveHasMore(parsed.length),
      );
    }

    if (testFetcher != null) {
      final raw = await testFetcher!();
      final parsed = parseTransactionList(raw);
      _syncTransactions(parsed, append: append);
      return TransactionFetchResult(
        transactions: parsed,
        isFallbackDummy: false,
        hasMore: resolveHasMore(parsed.length),
      );
    }

    final client = _client;
    if (client == null || !client.isInitialized) {
      if (useDummyFallback) {
        final fallback = _sliceFallback(
          _ensureFallbackCache(),
          limit: effectiveLimit,
          offset: offset,
        );
        _syncTransactions(fallback.items, append: append);
        return TransactionFetchResult(
          transactions: fallback.items,
          isFallbackDummy: true,
          hasMore: fallback.hasMore,
        );
      }
      throw const ApiException('ApiClient belum diinisialisasi');
    }

    try {
      final raw = await client.getData(
        endpoint,
        query: effectiveQuery.isEmpty ? null : effectiveQuery,
        requireAuth: requireAuth,
      );
      final parsed = parseTransactionList(raw);
      _syncTransactions(parsed, append: append);
      return TransactionFetchResult(
        transactions: parsed,
        isFallbackDummy: false,
        hasMore: resolveHasMore(parsed.length),
      );
    } on ApiException catch (e) {
      if (e.isUnauthorized || !useDummyFallback) rethrow;
      final fallback = _sliceFallback(
        _ensureFallbackCache(),
        limit: effectiveLimit,
        offset: offset,
      );
      _syncTransactions(fallback.items, append: append);
      return TransactionFetchResult(
        transactions: fallback.items,
        isFallbackDummy: true,
        hasMore: fallback.hasMore,
      );
    } catch (_) {
      if (!useDummyFallback) rethrow;
      final fallback = _sliceFallback(
        _ensureFallbackCache(),
        limit: effectiveLimit,
        offset: offset,
      );
      _syncTransactions(fallback.items, append: append);
      return TransactionFetchResult(
        transactions: fallback.items,
        isFallbackDummy: true,
        hasMore: fallback.hasMore,
      );
    }
  }

  /// Mengambil ringkasan transaksi dari `GET /transactions/summary`.
  ///
  /// Query params wajib memakai `snake_case`: `start_date`, `end_date`, `budget_plan_id`.
  Future<TransactionSummaryModel> fetchSummary({
    DateTime? startDate,
    DateTime? endDate,
    String? budgetPlanId,
    Map<String, dynamic>? testPayload,
  }) async {
    if (testPayload != null) {
      final parsed = parseSummary(testPayload);
      summary.value = parsed;
      return parsed;
    }

    final query = <String, dynamic>{
      if (startDate != null) 'start_date': _formatDateOnly(startDate),
      if (endDate != null) 'end_date': _formatDateOnly(endDate),
      if (budgetPlanId != null && budgetPlanId.trim().isNotEmpty)
        'budget_plan_id': budgetPlanId.trim(),
    };

    final client = _client;
    if (client == null || !client.isInitialized) {
      if (useDummyFallback) {
        final fallback = _buildLocalSummary(
          _ensureFallbackCache(),
          startDate: startDate,
          endDate: endDate,
        );
        summary.value = fallback;
        return fallback;
      }
      throw const ApiException('ApiClient belum diinisialisasi');
    }

    try {
      final raw = await client.getData(
        summaryEndpoint,
        query: query.isEmpty ? null : query,
        requireAuth: requireAuth,
      );
      final parsed = parseSummary(raw);
      summary.value = parsed;
      return parsed;
    } on ApiException catch (e) {
      if (e.isUnauthorized || !useDummyFallback) rethrow;
      final fallback = _buildLocalSummary(
        _ensureFallbackCache(),
        startDate: startDate,
        endDate: endDate,
      );
      summary.value = fallback;
      return fallback;
    } catch (_) {
      if (!useDummyFallback) rethrow;
      final fallback = _buildLocalSummary(
        _ensureFallbackCache(),
        startDate: startDate,
        endDate: endDate,
      );
      summary.value = fallback;
      return fallback;
    }
  }

  TransactionSummaryModel parseSummary(dynamic raw) {
    final map = _extractMap(raw);
    if (map != null) {
      return TransactionSummaryModel.fromJson(map);
    }
    throw const ApiException('Format respons ringkasan transaksi tidak valid');
  }

  ({List<TransactionModel> items, bool hasMore}) _sliceFallback(
    List<TransactionModel> source, {
    int? limit,
    int? offset,
  }) {
    final start = (offset ?? 0).clamp(0, source.length);
    if (limit == null || limit <= 0) {
      return (
        items: List<TransactionModel>.from(source.sublist(start)),
        hasMore: false,
      );
    }
    final end = (start + limit).clamp(0, source.length);
    return (
      items: List<TransactionModel>.from(source.sublist(start, end)),
      hasMore: end < source.length,
    );
  }

  String _formatDateOnly(DateTime date) {
    final year = date.year.toString().padLeft(4, '0');
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '$year-$month-$day';
  }

  TransactionSummaryModel _buildLocalSummary(
    List<TransactionModel> source, {
    DateTime? startDate,
    DateTime? endDate,
  }) {
    final overallBalance = source.fold(0.0, (sum, t) => sum + t.amount);
    final start = startDate == null
        ? null
        : DateTime(startDate.year, startDate.month, startDate.day);
    final end = endDate == null
        ? null
        : DateTime(endDate.year, endDate.month, endDate.day);

    final filtered = source.where((t) {
      if (start == null && end == null) return true;
      final dt = t.parsedDate;
      if (dt == null) return false;
      final dateOnly = DateTime(dt.year, dt.month, dt.day);
      if (start != null && dateOnly.isBefore(start)) return false;
      if (end != null && dateOnly.isAfter(end)) return false;
      return true;
    }).toList();

    final totalIncome = filtered
        .where((t) => t.amount > 0)
        .fold(0.0, (sum, t) => sum + t.amount);
    final totalExpense = filtered
        .where((t) => t.amount < 0)
        .fold(0.0, (sum, t) => sum + t.amount.abs());

    final grouped = <String, double>{};
    for (final t in filtered.where((t) => t.amount < 0)) {
      grouped[t.kategoriId] = (grouped[t.kategoriId] ?? 0.0) + t.amount.abs();
    }
    final sorted = grouped.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final byCategory = totalExpense <= 0
        ? const <ExpenseCategoryBreakdown>[]
        : sorted
            .map(
              (entry) => ExpenseCategoryBreakdown(
                categoryId: entry.key,
                totalAmount: entry.value,
                percentage: (entry.value / totalExpense) * 100,
              ),
            )
            .toList();

    return TransactionSummaryModel(
      periodStartDate: start,
      periodEndDate: end,
      totalIncome: totalIncome,
      totalExpense: totalExpense,
      netBalance: totalIncome - totalExpense,
      overallBalance: overallBalance,
      expenseByCategory: byCategory,
      budgetComparison: null,
    );
  }

  /// Upload foto bukti transaksi ke object storage lewat alur signed URL:
  /// 1. `POST /storage/receipts/upload-url` untuk mendapatkan `signedUrl` & `path`,
  /// 2. `PUT <signedUrl>` dengan raw bytes file dan `Content-Type` sesuai mimeType.
  /// Mengembalikan `path` yang disimpan pada `receipt_image_url`.
  Future<String?> uploadReceipt(
    String filePath, {
    String? transactionDate,
  }) async {
    final result = await _uploadReceiptInternal(
      filePath,
      transactionDate: transactionDate,
    );
    return result.value;
  }

  /// Meminta signed read URL sementara (`GET /storage/receipts/read-url`) untuk
  /// menampilkan foto bukti dari bucket privat.
  Future<String?> getReceiptReadUrl(String storagePath) async {
    final trimmed = storagePath.trim();
    if (trimmed.isEmpty) return null;
    if (TransactionModel.isRemoteUrl(trimmed)) return trimmed;

    final client = _client;
    if (client == null || !client.isInitialized) return null;

    final raw = await client.getData(
      receiptReadEndpoint,
      query: {'path': trimmed},
      requireAuth: requireAuth,
    );
    final map = _extractMap(raw);
    if (map == null) return null;
    final url =
        (map['url'] ?? map['signedUrl'] ?? map['signed_url'])?.toString().trim();
    return TransactionModel.isRemoteUrl(url) ? url : null;
  }

  Future<({String? value, bool isLocalFallback})> _uploadReceiptInternal(
    String filePath, {
    String? transactionDate,
  }) async {
    final trimmed = filePath.trim();
    if (trimmed.isEmpty) return (value: null, isLocalFallback: false);
    if (TransactionModel.isRemoteUrl(trimmed) ||
        TransactionModel.isStoragePath(trimmed)) {
      return (value: trimmed, isLocalFallback: false);
    }

    final file = File(trimmed);
    if (!await file.exists()) {
      throw const ApiException('File foto bukti tidak ditemukan');
    }
    final bytes = await file.readAsBytes();
    if (bytes.isEmpty) {
      throw const ApiException('File foto bukti kosong');
    }

    final client = _client;
    if (client == null || !client.isInitialized) {
      if (useDummyFallback) return (value: trimmed, isLocalFallback: true);
      throw const ApiException('ApiClient belum diinisialisasi');
    }

    final parts = trimmed.split(RegExp(r'[/\\]'));
    final rawFileName =
        parts.isNotEmpty && parts.last.isNotEmpty ? parts.last : 'receipt.jpg';
    final fileName = _clampFileName(rawFileName, maxLength: 120);
    final lowerName = fileName.toLowerCase();
    final mimeType = lowerName.endsWith('.png')
        ? 'image/png'
        : (lowerName.endsWith('.webp') ? 'image/webp' : 'image/jpeg');

    final uploadUrlBody = <String, dynamic>{
      'mimeType': mimeType,
      'fileName': fileName,
      if (transactionDate != null && transactionDate.trim().isNotEmpty)
        'transactionDate': transactionDate.trim(),
    };

    try {
      final raw = await client.postData(
        receiptUploadEndpoint,
        body: uploadUrlBody,
        requireAuth: requireAuth,
      );
      final uploadInfo = _extractSignedUploadInfo(raw);
      await client.putBinaryUrl(
        uploadInfo.signedUrl,
        bytes: bytes,
        contentType: mimeType,
      );
      return (value: uploadInfo.path, isLocalFallback: false);
    } on ApiException catch (e) {
      if (e.isUnauthorized || e.statusCode != null || !useDummyFallback) {
        rethrow;
      }
      return (value: trimmed, isLocalFallback: true);
    } catch (_) {
      if (!useDummyFallback) rethrow;
      return (value: trimmed, isLocalFallback: true);
    }
  }

  String _clampFileName(String fileName, {required int maxLength}) {
    if (fileName.length <= maxLength) return fileName;
    final dotIndex = fileName.lastIndexOf('.');
    if (dotIndex > 0 && dotIndex < fileName.length - 1) {
      final ext = fileName.substring(dotIndex);
      final maxBase = maxLength - ext.length;
      if (maxBase > 0) {
        return '${fileName.substring(0, maxBase)}$ext';
      }
    }
    return fileName.substring(0, maxLength);
  }

  Future<({TransactionModel transaction, bool isLocalFallback})>
      _prepareTransactionForWrite(TransactionModel transaction) async {
    final rawReceipt = transaction.iconUrl?.trim() ?? '';
    if (rawReceipt.isEmpty) {
      return (
        transaction: transaction.copyWith(clearIconUrl: true),
        isLocalFallback: false,
      );
    }
    if (TransactionModel.isRemoteUrl(rawReceipt) ||
        TransactionModel.isStoragePath(rawReceipt)) {
      return (
        transaction: transaction.copyWith(iconUrl: rawReceipt),
        isLocalFallback: false,
      );
    }
    final uploaded = await _uploadReceiptInternal(
      rawReceipt,
      transactionDate: transaction.date,
    );
    if (uploaded.value == null || uploaded.value!.isEmpty) {
      return (
        transaction: transaction.copyWith(clearIconUrl: true),
        isLocalFallback: false,
      );
    }
    return (
      transaction: transaction.copyWith(iconUrl: uploaded.value),
      isLocalFallback: uploaded.isLocalFallback,
    );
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

    final preparedResult = await _prepareTransactionForWrite(transaction);
    final prepared = preparedResult.transaction;

    final client = _client;
    if (client == null || !client.isInitialized) {
      if (useDummyFallback) {
        final cache = _ensureFallbackCache();
        _upsertInList(cache, prepared, insertAtStart: true);
        _syncTransactions(cache);
        return prepared;
      }
      throw const ApiException('ApiClient belum diinisialisasi');
    }

    try {
      final raw = await client.postData(
        endpoint,
        body: _writePayload(
          prepared,
          stripLocalReceipt: preparedResult.isLocalFallback,
        ),
        requireAuth: requireAuth,
      );
      final created = parseTransactionItem(raw, fallback: prepared);
      _upsertInList(transactions, created, insertAtStart: true);
      transactions.refresh();
      return created;
    } on ApiException catch (e) {
      if (e.isUnauthorized || !useDummyFallback) rethrow;
      final cache = _ensureFallbackCache();
      _upsertInList(cache, prepared, insertAtStart: true);
      _syncTransactions(cache);
      return prepared;
    } catch (_) {
      if (!useDummyFallback) rethrow;
      final cache = _ensureFallbackCache();
      _upsertInList(cache, prepared, insertAtStart: true);
      _syncTransactions(cache);
      return prepared;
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

    final preparedResult = await _prepareTransactionForWrite(transaction);
    final prepared = preparedResult.transaction;

    final client = _client;
    if (client == null || !client.isInitialized) {
      if (useDummyFallback) {
        final cache = _ensureFallbackCache();
        _upsertInList(cache, prepared);
        _syncTransactions(cache);
        return prepared;
      }
      throw const ApiException('ApiClient belum diinisialisasi');
    }

    try {
      final raw = await client.putData(
        '$endpoint/${prepared.id}',
        body: _writePayload(
          prepared,
          stripLocalReceipt: preparedResult.isLocalFallback,
        ),
        requireAuth: requireAuth,
      );
      final updated = parseTransactionItem(raw, fallback: prepared);
      _upsertInList(transactions, updated);
      transactions.refresh();
      return updated;
    } on ApiException catch (e) {
      if (e.isUnauthorized || !useDummyFallback) rethrow;
      final cache = _ensureFallbackCache();
      _upsertInList(cache, prepared);
      _syncTransactions(cache);
      return prepared;
    } catch (_) {
      if (!useDummyFallback) rethrow;
      final cache = _ensureFallbackCache();
      _upsertInList(cache, prepared);
      _syncTransactions(cache);
      return prepared;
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
      final parsed = TransactionModel.fromJson(map);
      final hasReceiptKey = map.containsKey('receipt_image_url') ||
          map.containsKey('receiptImageUrl') ||
          map.containsKey('receipt_url') ||
          map.containsKey('icon_url') ||
          map.containsKey('iconUrl');
      if (!hasReceiptKey && fallback?.iconUrl != null) {
        return parsed.copyWith(iconUrl: fallback!.iconUrl);
      }
      return parsed;
    }
    if (fallback != null) return fallback;
    throw const ApiException('Format respons transaksi tidak valid');
  }

  // Kontrak BE: ValidationPipe memakai `forbidNonWhitelisted: true`, sehingga
  // field read-only/legacy (`id`, `user_id`, `created_at`, `updated_at`,
  // `icon_url`, `merchant_name`, `kategoriId`, `date`) wajib di-strip dan
  // payload/query wajib memakai konvensi `snake_case`.
  Map<String, dynamic> _writePayload(
    TransactionModel transaction, {
    bool stripLocalReceipt = false,
  }) {
    final payload = Map<String, dynamic>.from(transaction.toJson());
    payload.remove('id');
    payload.remove('user_id');
    payload.remove('created_at');
    payload.remove('updated_at');
    payload.remove('icon_url');
    payload.remove('merchant_name');
    payload.remove('kategoriId');
    payload.remove('date');
    if (stripLocalReceipt) {
      payload['receipt_image_url'] = null;
    }
    return payload;
  }

  ({String signedUrl, String path}) _extractSignedUploadInfo(dynamic raw) {
    final map = _extractMap(raw);
    if (map == null) {
      throw const ApiException('Respons upload URL tidak valid');
    }
    final signedUrl =
        (map['signedUrl'] ?? map['signed_url'])?.toString().trim() ?? '';
    final path = map['path']?.toString().trim() ?? '';
    if (!TransactionModel.isRemoteUrl(signedUrl) || path.isEmpty) {
      throw const ApiException('Respons upload URL tidak valid');
    }
    return (signedUrl: signedUrl, path: path);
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
