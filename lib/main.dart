import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'network/api_client.dart';
import 'network/api_config.dart';
import 'routes/app_pages.dart';
import 'routes/app_routes.dart';
import 'services/auth_service.dart';
import 'services/planning_service.dart';
import 'services/transaction_service.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  const storage = FlutterSecureStorage();
  late AuthService authService;

  final apiClient = await ApiClient().init(
    baseUrl: apiBaseUrl,
    tokenProvider: () => storage.read(key: 'auth_access_token'),
    tokenClearer: () async {
      if (Get.isRegistered<AuthService>()) {
        await Get.find<AuthService>().clearSession();
        return;
      }
      await storage.delete(key: 'auth_access_token');
      await storage.delete(key: 'auth_user');
      if (Get.isRegistered<TransactionService>()) {
        Get.find<TransactionService>().resetState();
      }
      if (Get.isRegistered<PlanningService>()) {
        Get.find<PlanningService>().resetState();
      }
    },
  );
  Get.put<ApiClient>(apiClient, permanent: true);

  authService = Get.put<AuthService>(
    AuthService(apiClient, storage),
    permanent: true,
  );
  await authService.restoreSession();
  runApp(
    MyApp(
      initialRoute: authService.isAuthenticated
          ? AppRoutes.dashboard
          : AppRoutes.login,
    ),
  );
}

class MyApp extends StatelessWidget {
  final String initialRoute;

  const MyApp({super.key, this.initialRoute = AppRoutes.login});

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      title: 'Moneta',
      theme: AppTheme.light,
      initialRoute: initialRoute,
      getPages: AppPages.pages,
      defaultTransition: .noTransition,
      transitionDuration: .zero,
    );
  }
}
