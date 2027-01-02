import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../theme/app_colors.dart';

enum AppSnackbarStatus { success, error, warning, info }

class AppSnackbar {
  AppSnackbar._();

  static void show({
    required String title,
    required String message,
    AppSnackbarStatus status = AppSnackbarStatus.info,
  }) {
    try {
      if (Get.overlayContext == null) return;
    } catch (_) {
      return;
    }

    final (Color bgColor, Color fgColor, IconData icon) = switch (status) {
      AppSnackbarStatus.success => (
        AppColors.brandPrimary,
        AppColors.brandOnPrimary,
        Icons.check_circle_outline,
      ),
      AppSnackbarStatus.error => (
        AppColors.expense,
        AppColors.brandOnPrimary,
        Icons.error_outline,
      ),
      AppSnackbarStatus.warning => (
        AppColors.chartLangganan,
        AppColors.textPrimary,
        Icons.warning_amber_rounded,
      ),
      AppSnackbarStatus.info => (
        AppColors.bgHeader,
        AppColors.brandOnPrimary,
        Icons.info_outline,
      ),
    };

    Get.snackbar(
      title,
      message,
      snackPosition: SnackPosition.TOP,
      backgroundColor: bgColor,
      colorText: fgColor,
      icon: Icon(icon, color: fgColor),
      margin: const EdgeInsets.all(16),
      borderRadius: 12,
    );
  }

  static void success(String title, String message) =>
      show(title: title, message: message, status: AppSnackbarStatus.success);

  static void error(String title, String message) =>
      show(title: title, message: message, status: AppSnackbarStatus.error);

  static void warning(String title, String message) =>
      show(title: title, message: message, status: AppSnackbarStatus.warning);

  static void info(String title, String message) =>
      show(title: title, message: message, status: AppSnackbarStatus.info);
}
