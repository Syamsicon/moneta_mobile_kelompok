import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:moneta/routes/app_routes.dart';
import 'package:moneta/network/api_exception.dart';
import 'package:moneta/services/auth_service.dart';
import '../widgets/app_snackbar.dart';

class LoginController extends GetxController {
  final nameController = TextEditingController();
  final passwordController = TextEditingController();
  final isLoading = false.obs;

  Future<void> login() async {
    final name = nameController.text.trim();
    final password = passwordController.text;

    if (name.isEmpty || password.isEmpty) {
      AppSnackbar.error('Error', 'Please fill in all fields');
      return;
    }

    isLoading.value = true;
    try {
      await Get.find<AuthService>().login(identifier: name, password: password);
      Get.offAllNamed(AppRoutes.dashboard);
    } on ApiException catch (error) {
      Get.snackbar('Login gagal', error.message);
    } finally {
      isLoading.value = false;
    }
  }

  @override
  void onClose() {
    nameController.dispose();
    passwordController.dispose();
    super.onClose();
  }
}
