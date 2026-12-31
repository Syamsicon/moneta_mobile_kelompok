import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:moneta/routes/app_routes.dart';
<<<<<<< HEAD
import 'package:moneta/network/api_exception.dart';
import 'package:moneta/services/auth_service.dart';
=======
import '../widgets/app_snackbar.dart';
>>>>>>> f68f083d6a2712c759dcd652f1529951c785c726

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

<<<<<<< HEAD
    isLoading.value = true;
    try {
      await Get.find<AuthService>().login(identifier: name, password: password);
      Get.offAllNamed(AppRoutes.dashboard);
    } on ApiException catch (error) {
      Get.snackbar('Login gagal', error.message);
    } finally {
      isLoading.value = false;
    }
=======
    // Skip actual login logic for now, just show a success message

    AppSnackbar.success('Success', 'Login successful');
    Get.offNamed(AppRoutes.dashboard);
>>>>>>> f68f083d6a2712c759dcd652f1529951c785c726
  }

  @override
  void onClose() {
    nameController.dispose();
    passwordController.dispose();
    super.onClose();
  }
}
