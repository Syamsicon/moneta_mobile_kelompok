import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';

import '../controllers/edit_profil_controller.dart';
import '../theme/app_colors.dart';
import '../widgets/custom_button.dart';
import '../widgets/custom_text_field.dart';

class EditProfilView extends GetView<EditProfilController> {
  const EditProfilView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgCanvas,
      appBar: AppBar(
        toolbarHeight: 56,
        backgroundColor: AppColors.bgCanvas,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleSpacing: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.chevron_left,
            color: AppColors.textPrimary,
            size: 28,
          ),
          onPressed: Get.back,
        ),
        title: Text(
          'Edit profil',
          style: GoogleFonts.inter(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Container(height: 1, color: AppColors.borderDefault),
          ),
        ),
      ),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildProfileInfoSection(),
              const SizedBox(height: 28),
              _buildPasswordSection(),
              const SizedBox(height: 36),
              _buildSaveSection(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProfileInfoSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionHeader(
          title: 'INFORMASI PROFIL',
          subtitle: 'Perbarui username dan alamat email akunmu.',
        ),
        const SizedBox(height: 16),
        CustomTextField(
          label: 'Username',
          hintText: 'Masukkan username',
          controller: controller.usernameController,
          textInputAction: TextInputAction.next,
        ),
        const SizedBox(height: 16),
        CustomTextField(
          label: 'Email',
          hintText: 'Masukkan alamat email',
          controller: controller.emailController,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.next,
        ),
      ],
    );
  }

  Widget _buildPasswordSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionHeader(
          title: 'UBAH PASSWORD',
          subtitle: 'Kosongkan jika tidak ingin mengubah password.',
        ),
        const SizedBox(height: 16),
        _buildPasswordField(
          label: 'Password saat ini',
          hintText: 'Masukkan password saat ini',
          textController: controller.currentPasswordController,
          obscureState: controller.obscureCurrentPassword,
          onToggle: controller.toggleCurrentPassword,
          textInputAction: TextInputAction.next,
        ),
        const SizedBox(height: 16),
        _buildPasswordField(
          label: 'Password baru',
          hintText: 'Minimal 8 karakter',
          textController: controller.newPasswordController,
          obscureState: controller.obscureNewPassword,
          onToggle: controller.toggleNewPassword,
          textInputAction: TextInputAction.next,
        ),
        const SizedBox(height: 16),
        _buildPasswordField(
          label: 'Konfirmasi password baru',
          hintText: 'Ulangi password baru',
          textController: controller.confirmPasswordController,
          obscureState: controller.obscureConfirmPassword,
          onToggle: controller.toggleConfirmPassword,
          textInputAction: TextInputAction.done,
        ),
      ],
    );
  }

  Widget _buildPasswordField({
    required String label,
    required String hintText,
    required TextEditingController textController,
    required RxBool obscureState,
    required VoidCallback onToggle,
    required TextInputAction textInputAction,
  }) {
    return Obx(() {
      final isObscured = obscureState.value;
      return CustomTextField(
        label: label,
        hintText: hintText,
        controller: textController,
        obscureText: isObscured,
        textInputAction: textInputAction,
        suffixIcon: IconButton(
          onPressed: onToggle,
          icon: Icon(
            isObscured
                ? Icons.visibility_off_outlined
                : Icons.visibility_outlined,
            size: 20,
            color: AppColors.textMuted,
          ),
        ),
      );
    });
  }

  Widget _buildSaveSection() {
    return Column(
      children: [
        Obx(
          () => CustomButton(
            text: controller.isLoading.value
                ? 'Menyimpan...'
                : 'Simpan perubahan',
            isLoading: controller.isLoading.value,
            height: 44,
            borderRadius: 50,
            backgroundColor: AppColors.brandPrimary,
            textColor: AppColors.brandOnPrimary,
            onPressed: controller.simpanPerubahan,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'Perubahan berlaku setelah disimpan.',
          textAlign: TextAlign.center,
          style: GoogleFonts.inter(
            fontSize: 12,
            fontWeight: FontWeight.w400,
            color: AppColors.textMuted,
          ),
        ),
      ],
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final String subtitle;

  const _SectionHeader({required this.title, required this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: GoogleFonts.inter(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.48,
            color: AppColors.textMuted,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          subtitle,
          style: GoogleFonts.inter(
            fontSize: 12,
            fontWeight: FontWeight.w400,
            color: AppColors.textMuted,
          ),
        ),
      ],
    );
  }
}
