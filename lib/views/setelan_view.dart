import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import '../controllers/setelan_controller.dart';
import '../theme/app_colors.dart';
import '../widgets/custom_button.dart';

class SetelanView extends GetView<SetelanController> {
  const SetelanView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgCanvas,
      appBar: AppBar(
        toolbarHeight: 56,
        backgroundColor: AppColors.bgCanvas,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(
            Icons.chevron_left,
            color: AppColors.textPrimary,
            size: 28,
          ),
          onPressed: Get.back,
        ),
        title: Text(
          'Setelan',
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
            child: Container(
              height: 1,
              color: AppColors.borderDefault,
            ),
          ),
        ),
      ),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildAccountSection(),
              const SizedBox(height: 16),
              _buildPreferencesSection(),
              const SizedBox(height: 20),
              _buildSecurityAndDataSection(),
              const SizedBox(height: 20),
              _buildSupportSection(),
              const SizedBox(height: 32),
              _buildSignOutSection(context),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAccountSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionLabel('AKUN'),
        const SizedBox(height: 10),
        Obx(
          () => Text(
            controller.userName.value,
            style: GoogleFonts.inter(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
        ),
        const SizedBox(height: 4),
        Obx(
          () => Text(
            controller.userEmail.value,
            style: GoogleFonts.inter(
              fontSize: 12,
              fontWeight: FontWeight.w400,
              color: AppColors.textMuted,
            ),
          ),
        ),
        const SizedBox(height: 8),
        _SettingsNavRow(
          label: 'Edit profil',
          onTap: controller.onEditProfilTap,
          showDivider: false,
          isDisabled: true,
        ),
      ],
    );
  }

  Widget _buildPreferencesSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionLabel('PREFERENSI'),
        const SizedBox(height: 10),
        Obx(
          () => _PreferenceDropdownRow(
            label: 'Mode',
            selectedValue: controller.selectedMode.value,
            options: controller.modeOptions,
            onSelected: controller.setMode,
          ),
        ),
        Obx(
          () => _PreferenceDropdownRow(
            label: 'Bahasa',
            selectedValue: controller.selectedBahasa.value,
            options: controller.bahasaOptions,
            onSelected: controller.setBahasa,
          ),
        ),
        Obx(
          () => _PreferenceDropdownRow(
            label: 'Mata uang',
            selectedValue: controller.selectedMataUang.value,
            options: controller.mataUangOptions,
            onSelected: controller.setMataUang,
          ),
        ),
        const SizedBox(height: 4),
        const Divider(
          height: 1,
          thickness: 1,
          color: AppColors.borderDefault,
        ),
      ],
    );
  }

  Widget _buildSecurityAndDataSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionLabel('KEAMANAN & DATA'),
        const SizedBox(height: 10),
        Obx(
          () => _SettingsToggleRow(
            label: 'Notifikasi',
            value: controller.isNotifikasiAktif.value,
            onChanged: controller.toggleNotifikasi,
          ),
        ),
      ],
    );
  }

  Widget _buildSupportSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionLabel('BANTUAN'),
        const SizedBox(height: 10),
        _SettingsNavRow(
          label: 'Pusat bantuan',
          onTap: controller.onPusatBantuanTap,
        ),
        _SettingsNavRow(
          label: 'Kebijakan privasi',
          onTap: controller.onKebijakanPrivasiTap,
        ),
      ],
    );
  }

  Widget _buildSignOutSection(BuildContext context) {
    return Column(
      children: [
        CustomButton(
          text: 'Keluar dari akun',
          isOutlined: true,
          height: 44,
          borderRadius: 50,
          backgroundColor: AppColors.expenseSubtle,
          borderColor: AppColors.expense,
          textColor: AppColors.expense,
          onPressed: () => _showLogoutDialog(context),
        ),
        const SizedBox(height: 12),
        Text(
          'Atur keuangan dengan caramu.',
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

  void _showLogoutDialog(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: AppColors.bgSurface,
          title: Text(
            'Keluar dari akun',
            style: GoogleFonts.inter(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          content: Text(
            'Apakah Anda yakin ingin keluar dari akun ini?',
            style: GoogleFonts.inter(
              fontSize: 14,
              fontWeight: FontWeight.w400,
              color: AppColors.textMuted,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              style: TextButton.styleFrom(
                foregroundColor: AppColors.textMuted,
              ),
              child: const Text('Batal'),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop();
                controller.logout();
              },
              style: TextButton.styleFrom(
                foregroundColor: AppColors.expense,
              ),
              child: const Text('Keluar'),
            ),
          ],
        );
      },
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String title;

  const _SectionLabel(this.title);

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: GoogleFonts.inter(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.48,
        color: AppColors.textMuted,
      ),
    );
  }
}

class _PreferenceDropdownRow extends StatelessWidget {
  final String label;
  final String selectedValue;
  final List<String> options;
  final ValueChanged<String> onSelected;

  const _PreferenceDropdownRow({
    required this.label,
    required this.selectedValue,
    required this.options,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final validValue = options.contains(selectedValue) ? selectedValue : null;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: GoogleFonts.inter(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          Container(
            height: 36,
            constraints: const BoxConstraints(minWidth: 124),
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(
              color: AppColors.bgSurface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: AppColors.borderInput,
                width: 1,
              ),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: validValue,
                isDense: true,
                borderRadius: BorderRadius.circular(12),
                dropdownColor: AppColors.bgSurface,
                icon: const Icon(
                  Icons.keyboard_arrow_down,
                  size: 18,
                  color: AppColors.textPrimary,
                ),
                items: options
                    .map(
                      (option) => DropdownMenuItem<String>(
                        value: option,
                        child: Text(
                          option,
                          style: GoogleFonts.inter(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (value) {
                  if (value != null) onSelected(value);
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SettingsToggleRow extends StatelessWidget {
  final String label;
  final bool value;
  final VoidCallback onChanged;

  const _SettingsToggleRow({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        InkWell(
          onTap: onChanged,
          borderRadius: BorderRadius.circular(8),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    label,
                    style: GoogleFonts.inter(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                Switch(
                  value: value,
                  onChanged: (_) => onChanged(),
                  thumbColor: WidgetStateProperty.all(AppColors.bgSurface),
                  trackColor: WidgetStateProperty.resolveWith(
                    (states) => states.contains(WidgetState.selected)
                        ? AppColors.brandPrimary
                        : AppColors.trackBar,
                  ),
                  trackOutlineColor: WidgetStateProperty.all(
                    Colors.transparent,
                  ),
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
              ],
            ),
          ),
        ),
        const Divider(
          height: 1,
          thickness: 1,
          color: AppColors.borderDefault,
        ),
      ],
    );
  }
}

class _SettingsNavRow extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  final bool showDivider;
  final bool isDisabled;

  const _SettingsNavRow({
    required this.label,
    required this.onTap,
    this.showDivider = true,
    this.isDisabled = false,
  });

  @override
  Widget build(BuildContext context) {
    final textColor = isDisabled
        ? AppColors.textMuted.withValues(alpha: 0.6)
        : AppColors.textPrimary;
    final iconColor = isDisabled ? AppColors.trackBar : AppColors.textMuted;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(8),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    label,
                    style: GoogleFonts.inter(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: textColor,
                    ),
                  ),
                ),
                Icon(
                  Icons.chevron_right,
                  size: 20,
                  color: iconColor,
                ),
              ],
            ),
          ),
        ),
        if (showDivider)
          const Divider(
            height: 1,
            thickness: 1,
            color: AppColors.borderDefault,
          ),
      ],
    );
  }
}
