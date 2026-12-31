import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:moneta/routes/app_routes.dart';
<<<<<<< HEAD
import 'package:moneta/network/api_exception.dart';
import 'package:moneta/services/auth_service.dart';
=======
import '../widgets/app_snackbar.dart';
>>>>>>> f68f083d6a2712c759dcd652f1529951c785c726

class RegistrasiController extends GetxController {
  final nameController = TextEditingController();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final isLoading = false.obs;

  Future<void> register() async {
    final name = nameController.text.trim();
    final email = emailController.text.trim();
    final password = passwordController.text;

    if (name.isEmpty || email.isEmpty || password.isEmpty) {
      AppSnackbar.error('Error', 'Please fill in all fields');
      return;
    }
    if (!RegExp(r'^[a-zA-Z0-9_]{3,30}$').hasMatch(name)) {
      Get.snackbar(
        'Validasi',
        'Username harus 3-30 karakter dan hanya berisi huruf, angka, atau _',
      );
      return;
    }
    if (!GetUtils.isEmail(email)) {
      Get.snackbar('Validasi', 'Format email tidak valid');
      return;
    }
    if (password.length < 8) {
      Get.snackbar('Validasi', 'Password minimal 8 karakter');
      return;
    }

<<<<<<< HEAD
    isLoading.value = true;
    try {
      await Get.find<AuthService>().register(
        username: name,
        email: email,
        password: password,
      );
      Get.offAllNamed(AppRoutes.dashboard);
    } on ApiException catch (error) {
      Get.snackbar('Registrasi gagal', error.message);
    } finally {
      isLoading.value = false;
    }
=======
    // Skip actual registration logic for now, just show a success message

    AppSnackbar.success('Success', 'Registration successful');
    Get.offNamed(AppRoutes.dashboard);
>>>>>>> f68f083d6a2712c759dcd652f1529951c785c726
  }

  @override
  void onClose() {
    nameController.dispose();
    emailController.dispose();
    passwordController.dispose();
    super.onClose();
  }
}
