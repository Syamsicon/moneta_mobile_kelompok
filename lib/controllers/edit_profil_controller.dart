import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../widgets/app_snackbar.dart';
import 'setelan_controller.dart';

class EditProfilController extends GetxController {
  final usernameController = TextEditingController();
  final emailController = TextEditingController();
  final currentPasswordController = TextEditingController();
  final newPasswordController = TextEditingController();
  final confirmPasswordController = TextEditingController();

  final obscureCurrentPassword = true.obs;
  final obscureNewPassword = true.obs;
  final obscureConfirmPassword = true.obs;

  @override
  void onInit() {
    super.onInit();
    if (Get.isRegistered<SetelanController>()) {
      final setelan = Get.find<SetelanController>();
      usernameController.text = setelan.userName.value;
      emailController.text = setelan.userEmail.value;
    } else {
      usernameController.text = 'TATANG SUTARMAN';
      emailController.text = 'tatang.sutarman@moneta.id';
    }
  }

  void toggleCurrentPassword() => obscureCurrentPassword.toggle();
  void toggleNewPassword() => obscureNewPassword.toggle();
  void toggleConfirmPassword() => obscureConfirmPassword.toggle();

  void simpanPerubahan() {
    final username = usernameController.text.trim();
    final email = emailController.text.trim();
    final currentPassword = currentPasswordController.text;
    final newPassword = newPasswordController.text;
    final confirmPassword = confirmPasswordController.text;

    if (username.isEmpty || email.isEmpty) {
      AppSnackbar.warning('Validasi', 'Username dan email wajib diisi');
      return;
    }

    if (!GetUtils.isEmail(email)) {
      AppSnackbar.warning('Validasi', 'Format email tidak valid');
      return;
    }

    final isChangingPassword = currentPassword.isNotEmpty ||
        newPassword.isNotEmpty ||
        confirmPassword.isNotEmpty;

    if (isChangingPassword) {
      if (currentPassword.isEmpty) {
        AppSnackbar.warning('Validasi', 'Masukkan password saat ini');
        return;
      }
      if (newPassword.length < 8) {
        AppSnackbar.warning('Validasi', 'Password baru minimal 8 karakter');
        return;
      }
      if (newPassword != confirmPassword) {
        AppSnackbar.warning(
          'Validasi',
          'Konfirmasi password baru tidak cocok',
        );
        return;
      }
    }

    if (Get.isRegistered<SetelanController>()) {
      final setelan = Get.find<SetelanController>();
      setelan.userName.value = username;
      setelan.userEmail.value = email;
    }

    Get.back();
    AppSnackbar.success('Berhasil', 'Perubahan profil telah disimpan');
  }

  @override
  void onClose() {
    usernameController.dispose();
    emailController.dispose();
    currentPasswordController.dispose();
    newPasswordController.dispose();
    confirmPasswordController.dispose();
    super.onClose();
  }
}