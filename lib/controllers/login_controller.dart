import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:moneta/routes/app_routes.dart';
import '../widgets/app_snackbar.dart';

class LoginController extends GetxController {
  final nameController = TextEditingController();
  final passwordController = TextEditingController();

  void login() {
    final name = nameController.text.trim();
    final password = passwordController.text.trim();

    if (name.isEmpty || password.isEmpty) {
      AppSnackbar.error('Error', 'Please fill in all fields');
      return;
    }

    // Skip actual login logic for now, just show a success message

    AppSnackbar.success('Success', 'Login successful');
    Get.offNamed(AppRoutes.dashboard);
  }

  @override
  void onClose() {
    nameController.dispose();
    passwordController.dispose();
    super.onClose();
  }
}