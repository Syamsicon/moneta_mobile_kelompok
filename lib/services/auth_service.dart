import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get/get.dart';
import 'package:moneta/models/auth_user.dart';
import 'package:moneta/network/api_client.dart';
import 'package:moneta/network/api_exception.dart';
import 'package:moneta/services/planning_service.dart';
import 'package:moneta/services/transaction_service.dart';

/// Service autentikasi yang berkomunikasi dengan modul `/auth` pada BE.
///
/// Catatan kontrak casing BE:
/// - Endpoint `/auth/*` (dan `/storage/receipts/*`) memakai payload/respons `camelCase`
///   (`accessToken`, `refreshToken`, `createdAt`, `updatedAt`).
/// - Endpoint `/transactions*` dan `/budget-plans*` memakai `snake_case`.
class AuthService extends GetxService {
  static const _accessTokenKey = 'auth_access_token';
  static const _userKey = 'auth_user';

  final ApiClient _apiClient;
  final FlutterSecureStorage _storage;
  final user = Rxn<AuthUser>();

  AuthService(this._apiClient, this._storage);

  bool get isAuthenticated => user.value != null;

  Future<void> restoreSession() async {
    final token = await _storage.read(key: _accessTokenKey);
    final cachedUser = await _storage.read(key: _userKey);
    if (token == null || token.isEmpty || cachedUser == null) {
      await clearSession();
      return;
    }

    try {
      user.value = AuthUser.fromJson(
        jsonDecode(cachedUser) as Map<String, dynamic>,
      );
    } on FormatException {
      await clearSession();
      return;
    } on TypeError {
      await clearSession();
      return;
    }

    try {
      await refreshUser(keepSessionOnNetworkError: true);
    } on ApiException catch (error) {
      if (error.isUnauthorized) {
        await clearSession();
      }
    }
  }

  Future<AuthUser> refreshUser({
    bool keepSessionOnNetworkError = false,
  }) async {
    try {
      final response = await _apiClient.getData(
        '/auth/me',
        requireAuth: true,
      );
      final nextUser = AuthUser.fromJson(_asMap(response));
      await _saveUser(nextUser);
      return nextUser;
    } on ApiException catch (error) {
      if (error.isUnauthorized) {
        await clearSession();
      }
      if (keepSessionOnNetworkError &&
          !error.isUnauthorized &&
          user.value != null) {
        return user.value!;
      }
      rethrow;
    }
  }

  Future<void> login({
    required String identifier,
    required String password,
  }) async {
    final response = await _apiClient.postData(
      '/auth/login',
      body: {'identifier': identifier, 'password': password},
    );
    await _saveSession(response);
  }

  Future<void> register({
    required String username,
    required String email,
    required String password,
  }) async {
    final response = await _apiClient.postData(
      '/auth/register',
      body: {'username': username, 'email': email, 'password': password},
    );
    await _saveSession(response);
  }

  Future<AuthUser> updateProfile({
    required String username,
    required String email,
    String? currentPassword,
    String? newPassword,
  }) async {
    throw const ApiException(
      'Perubahan profil belum tersedia pada backend',
      statusCode: 501,
    );
  }

  Future<void> clearSession() async {
    user.value = null;
    if (Get.isRegistered<TransactionService>()) {
      Get.find<TransactionService>().resetState();
    }
    if (Get.isRegistered<PlanningService>()) {
      Get.find<PlanningService>().resetState();
    }
    await _storage.delete(key: _accessTokenKey);
    await _storage.delete(key: _userKey);
  }

  Future<void> _saveSession(dynamic response) async {
    final payload = _asMap(response);
    final accessToken = payload['accessToken'];
    if (accessToken is! String || accessToken.isEmpty) {
      throw const ApiException('Respons autentikasi tidak berisi access token');
    }

    final nextUser = AuthUser.fromJson(_asMap(payload['user']));
    await _storage.write(key: _accessTokenKey, value: accessToken);
    await _saveUser(nextUser);
  }

  Future<void> _saveUser(AuthUser nextUser) async {
    user.value = nextUser;
    await _storage.write(key: _userKey, value: jsonEncode(nextUser.toJson()));
  }

  Map<String, dynamic> _asMap(dynamic value) {
    if (value is Map<String, dynamic>) return value;
    throw const ApiException('Respons server memiliki format yang tidak valid');
  }
}
