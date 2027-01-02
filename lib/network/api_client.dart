import 'dart:convert';
import 'dart:io';

import 'package:get/get.dart';
import 'package:moneta/routes/app_routes.dart';

import 'api_exception.dart';

/// HTTP client berbasis GetConnect untuk komunikasi ke backend `be.moneta`.
///
/// Catatan kontrak casing BE:
/// - Modul `auth` (`/auth/*`) dan `storage` (`/storage/receipts/*`) memakai `camelCase`
///   (contoh: `accessToken`, `refreshToken`, `mimeType`, `fileName`, `signedUrl`).
/// - Modul `transactions` (`/transactions*`) dan `allocations` (`/budget-plans*`)
///   memakai `snake_case` (contoh: `category_id`, `transaction_date`, `start_date`,
///   `end_date`, `budget_plan_id`, `allocation_items`, `base_amount`).
class ApiClient extends GetxService {
  GetConnect? _http;
  bool _isHandlingUnauthorized = false;

  // Replace with your token getter (e.g., FlutterSecureStorage / AuthService)
  Future<String?> Function()? tokenProvider;

  Future<void> Function()? tokenClearer;

  bool get isInitialized => _http != null;

  String? get baseUrl => _http?.baseUrl;

  Future<ApiClient> init({
    required String baseUrl,
    Future<String?> Function()? tokenProvider,
    Future<void> Function()? tokenClearer,
  }) async {
    this.tokenProvider = tokenProvider;
    this.tokenClearer = tokenClearer;

    final client = GetConnect(timeout: const Duration(seconds: 15))
      ..baseUrl = baseUrl
      ..defaultContentType = 'application/json';

    client.httpClient.addRequestModifier<dynamic>((request) async {
      final token = await this.tokenProvider?.call();
      if (token != null && token.isNotEmpty) {
        request.headers['Authorization'] = 'Bearer $token';
      }
      request.headers['Accept'] = 'application/json';
      return request;
    });

    client.httpClient.addResponseModifier((request, response) async {
      if (response.statusCode == 401) {
        await _handleUnauthorized();
      }
      return response;
    });

    _http = client;
    return this;
  }

  Future<dynamic> getData(
    String path, {
    Map<String, dynamic>? query,
    bool requireAuth = false,
  }) async {
    await _ensureAuthorizedIfNeeded(requireAuth);
    final res = await _requireHttp().get(
      path,
      query: query?.map((k, v) => MapEntry(k, '$v')),
    );
    return _handleResponse(res);
  }

  Future<dynamic> postData(
    String path, {
    dynamic body,
    bool requireAuth = false,
  }) async {
    await _ensureAuthorizedIfNeeded(requireAuth);
    final res = await _requireHttp().post(path, body);
    return _handleResponse(res);
  }

  Future<void> putBinaryUrl(
    String url, {
    required List<int> bytes,
    required String contentType,
    Duration timeout = const Duration(seconds: 30),
  }) async {
    final uri = Uri.tryParse(url);
    if (uri == null || (uri.scheme != 'http' && uri.scheme != 'https')) {
      throw const ApiException('URL upload tidak valid');
    }

    final httpClient = HttpClient()..connectionTimeout = timeout;
    try {
      final request = await httpClient.putUrl(uri).timeout(timeout);
      request.headers.set(HttpHeaders.contentTypeHeader, contentType);
      request.contentLength = bytes.length;
      request.add(bytes);
      final response = await request.close().timeout(timeout);
      final responseBody = await utf8.decodeStream(response);

      if (response.statusCode < 200 || response.statusCode >= 300) {
        var message = 'Gagal mengunggah foto bukti ke object storage';
        try {
          final decoded = jsonDecode(responseBody);
          if (decoded is Map) {
            final serverMsg = decoded['message'] ?? decoded['error'];
            if (serverMsg is String && serverMsg.isNotEmpty) {
              message = serverMsg;
            }
          }
        } catch (_) {
          // Keep default message when response body is not JSON.
        }
        throw ApiException(message, statusCode: response.statusCode);
      }
    } finally {
      httpClient.close(force: true);
    }
  }

  Future<dynamic> putData(
    String path, {
    dynamic body,
    bool requireAuth = false,
  }) async {
    await _ensureAuthorizedIfNeeded(requireAuth);
    final res = await _requireHttp().put(path, body);
    return _handleResponse(res);
  }

  Future<dynamic> patchData(
    String path, {
    dynamic body,
    bool requireAuth = false,
  }) async {
    await _ensureAuthorizedIfNeeded(requireAuth);
    final res = await _requireHttp().patch(path, body);
    return _handleResponse(res);
  }

  Future<dynamic> deleteData(
    String path, {
    Map<String, dynamic>? query,
    bool requireAuth = false,
  }) async {
    await _ensureAuthorizedIfNeeded(requireAuth);
    final res = await _requireHttp().delete(
      path,
      query: query?.map((k, v) => MapEntry(k, '$v')),
    );
    return _handleResponse(res);
  }

  Future<void> _ensureAuthorizedIfNeeded(bool requireAuth) async {
    if (!requireAuth) return;
    final token = await tokenProvider?.call();
    if (token == null || token.isEmpty) {
      await _handleUnauthorized();
      throw const ApiException(
        'Unauthorized: token tidak tersedia',
        statusCode: 401,
      );
    }
  }

  Future<void> _handleUnauthorized() async {
    if (_isHandlingUnauthorized) return;
    _isHandlingUnauthorized = true;
    try {
      await tokenClearer?.call();
      if (!Get.testMode) {
        try {
          if (Get.key.currentState != null &&
              Get.currentRoute != AppRoutes.login) {
            Get.offAllNamed(AppRoutes.login);
          }
        } catch (_) {
          // Ignore navigation errors when no WidgetsBinding/navigator is mounted.
        }
      }
    } finally {
      _isHandlingUnauthorized = false;
    }
  }

  GetConnect _requireHttp() {
    final client = _http;
    if (client == null) {
      throw const ApiException('ApiClient belum diinisialisasi');
    }
    return client;
  }

  dynamic _handleResponse(Response res) {
    if (res.statusCode == 401) {
      final msg = _responseMessage(res) ?? 'Unauthorized';
      throw ApiException(msg, statusCode: 401);
    }
    if (res.status.hasError) {
      final code = res.statusCode;
      final msg = _responseMessage(res) ?? 'Request failed';
      throw ApiException(msg, statusCode: code);
    }
    return res.body;
  }

  String? _responseMessage(Response response) {
    final body = response.body;
    if (body is Map) {
      final message = body['message'];
      if (message is String && message.isNotEmpty) return message;
      if (message is List) return message.whereType<String>().join('\n');
    }
    return response.statusText;
  }
}
