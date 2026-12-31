import 'package:flutter/material.dart';
import 'package:get/get.dart';
<<<<<<< HEAD
import 'package:moneta/network/api_exception.dart';
import 'package:moneta/services/auth_service.dart';

=======
import '../widgets/app_snackbar.dart';
>>>>>>> f68f083d6a2712c759dcd652f1529951c785c726
import 'setelan_controller.dart';

class EditProfilController extends GetxController {
  final usernameController = TextEditingController();
  final emailController = TextEditingController();
  final currentPasswordController = TextEditingController();
  final newPasswordController = TextEditingController();
  final confirmPasswordController = TextEditingController();
  final isLoading = false.obs;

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
    }
  }

  void toggleCurrentPassword() => obscureCurrentPassword.toggle();
  void toggleNewPassword() => obscureNewPassword.toggle();
  void toggleConfirmPassword() => obscureConfirmPassword.toggle();

  Future<void> simpanPerubahan() async {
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

    final isChangingPassword =
        currentPassword.isNotEmpty ||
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

    isLoading.value = true;
    try {
      final user = await Get.find<AuthService>().updateProfile(
        username: username,
        email: email,
        currentPassword: isChangingPassword ? currentPassword : null,
        newPassword: isChangingPassword ? newPassword : null,
      );
      if (Get.isRegistered<SetelanController>()) {
        final setelan = Get.find<SetelanController>();
        setelan.userName.value = user.username;
        setelan.userEmail.value = user.email;
      }
      Get.back();
      Get.snackbar('Berhasil', 'Perubahan profil telah disimpan');
    } on ApiException catch (error) {
      Get.snackbar('Gagal menyimpan', error.message);
    } finally {
      isLoading.value = false;
    }
<<<<<<< HEAD
=======

    Get.back();
    AppSnackbar.success('Berhasil', 'Perubahan profil telah disimpan');
>>>>>>> f68f083d6a2712c759dcd652f1529951c785c726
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
