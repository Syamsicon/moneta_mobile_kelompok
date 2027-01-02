import 'dart:io';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controllers/login_controller.dart';
import '../theme/app_text_styles.dart';
import '../theme/app_colors.dart';
import '../widgets/moneta_logo.dart';

class LoginView extends GetView<LoginController> {
  const LoginView({super.key});

  @override
  Widget build(BuildContext context) {
    var isRegistrationLinkHovered = false;

    return Scaffold(
      backgroundColor: AppColors.bgCanvas,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 24.0),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight:
                  MediaQuery.of(context).size.height -
                  MediaQuery.of(context).padding.top -
                  MediaQuery.of(context).padding.bottom -
                  48,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Top Section: Logo & Title
                Column(
                  children: [
                    // Moneta Logo / Icon Section[cite: 1]
                    Column(
                      children: [
                        const MonetaLogo(),
                        const SizedBox(height: 6),
                        Text(
                          'MONETA',
                          style: AppTextStyles.icon.copyWith(
                            color: AppColors.brandPrimary,
                            fontSize: 20,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),

                // Middle Section: Form Fields
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(child: Text('Login', style: AppTextStyles.title)),
                    const SizedBox(height: 24),

                    Text('Username atau email', style: AppTextStyles.label),
                    SizedBox(height: 8),
                    TextField(
                      controller: controller.nameController,
                      style: AppTextStyles.input,
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: AppColors.bgInput,
                        hintText: 'username atau email',
                        hintStyle: AppTextStyles.hint,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: const BorderSide(
                            color: AppColors.borderInput,
                          ),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: const BorderSide(
                            color: AppColors.borderInput,
                          ),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: const BorderSide(
                            color: AppColors.brandPrimary,
                            width: 1.5,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    Text('Password', style: AppTextStyles.label),
                    const SizedBox(height: 8),
                    TextField(
                      controller: controller.passwordController,
                      obscureText: true,
                      style: AppTextStyles.input,
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: AppColors.bgInput,
                        hintText: '123345',
                        hintStyle: AppTextStyles.hint,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: const BorderSide(
                            color: AppColors.borderInput,
                          ),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: const BorderSide(
                            color: AppColors.borderInput,
                          ),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: const BorderSide(
                            color: AppColors.brandPrimary,
                            width: 1.5,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),

                // Bottom Section: Action Buttons
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text('Belum punya akun?', style: AppTextStyles.label),
                        const SizedBox(width: 4),
                        StatefulBuilder(
                          builder: (context, setState) => InkWell(
                            onHover: (isHovered) {
                              if (isRegistrationLinkHovered != isHovered) {
                                setState(() {
                                  isRegistrationLinkHovered = isHovered;
                                });
                              }
                            },
                            onTap: () {
                              Get.toNamed('/registrasi');
                            },
                            child: Text(
                              'Daftar',
                              style: AppTextStyles.link(
                                isHovered: isRegistrationLinkHovered,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    Obx(
                      () => ElevatedButton(
                        onPressed: controller.isLoading.value
                            ? null
                            : controller.login,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.brandPrimary,
                          foregroundColor: AppColors.brandOnPrimary,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(24),
                          ),
                          elevation: 0,
                        ),
                        child: controller.isLoading.value
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : Text('Masuk', style: AppTextStyles.buttonPrimary),
                      ),
                    ),
                    const SizedBox(height: 12),

                    OutlinedButton(
                      onPressed: () {
                        exit(0); // Exit the app
                      },
                      style: OutlinedButton.styleFrom(
                        backgroundColor: AppColors.bgSurface,
                        foregroundColor: AppColors.textPrimary,
                        side: const BorderSide(
                          color: AppColors.borderInput,
                          width: 1,
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(24),
                        ),
                      ),
                      child: Text(
                        'Keluar',
                        style: AppTextStyles.buttonSecondary.copyWith(
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
