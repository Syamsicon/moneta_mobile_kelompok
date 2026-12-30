import 'package:get/get.dart';
import 'package:moneta/routes/app_routes.dart';
import 'api_exception.dart';

class ApiClient extends GetxService {
  late final GetConnect _http;

  // Replace with your token getter (e.g., FlutterSecureStorage / AuthService)
  Future<String?> Function()? tokenProvider;

  Future<ApiClient> init({
    required String baseUrl,
    Future<String?> Function()? tokenProvider,
  }) async {
    this.tokenProvider = tokenProvider;
    _http = GetConnect(timeout: const Duration(seconds: 15))
      ..baseUrl = baseUrl
      ..defaultContentType = 'application/json';

    _http.httpClient.addRequestModifier<dynamic>((request) async {
      final token = await this.tokenProvider?.call();
      if (token != null && token.isNotEmpty) {
        request.headers['Authorization'] = 'Bearer $token';
      }
      request.headers['Accept'] = 'application/json';
      return request;
    });

    _http.httpClient.addResponseModifier((request, response) {
      if (response.statusCode == 401) {
        // Optional: trigger logout or token-refresh flow
        Get.offAndToNamed(AppRoutes.login);
      }
      return response;
    });

    return this;
  }

  Future<dynamic> getData(String path, {Map<String, dynamic>? query}) async {
    final res = await _http.get(path, query: query?.map((k, v) => MapEntry(k, '$v')));
    return _handleResponse(res);
  }

  Future<dynamic> postData(String path, {dynamic body}) async {
    final res = await _http.post(path, body);
    return _handleResponse(res);
  }

  dynamic _handleResponse(Response res) {
    if (res.status.hasError) {
      final code = res.statusCode;
      final msg = res.statusText ?? 'Request failed';
      throw ApiException(msg, statusCode: code);
    }
    return res.body;
  }
}