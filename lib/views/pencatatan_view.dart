import 'dart:io';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import '../controllers/edit_transaksi_controller.dart';
import '../controllers/pencatatan_controller.dart';
import '../models/kategori_model.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import '../widgets/custom_button.dart';
import '../widgets/custom_text_field.dart';

class PencatatanView extends GetView<PencatatanController> {
  final bool isEdit;

  const PencatatanView({super.key, this.isEdit = false});

  @override
  PencatatanController get controller => isEdit
      ? Get.find<EditTransaksiController>()
      : Get.find<PencatatanController>();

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
          isEdit ? 'Edit Transaksi' : 'Input Transaksi',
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
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _SectionHeader(
                title: 'INFORMASI TRANSAKSI',
                subtitle: isEdit
                    ? 'Perbarui detail transaksi yang sudah tercatat.'
                    : 'Isi detail utama transaksi kamu.',
              ),
              const SizedBox(height: 16),

              _buildTipeSelector(),
              const SizedBox(height: 16),

              Obx(
                () => CustomTextField(
                  label: 'Judul Transaksi',
                  hintText: controller.isIncome
                      ? 'Contoh: Gaji bulanan'
                      : 'Contoh: Makan siang',
                  controller: controller.judulController,
                  textInputAction: TextInputAction.next,
                ),
              ),
              const SizedBox(height: 16),

              CustomTextField(
                label: 'Nominal',
                hintText: 'Rp28.000',
                controller: controller.nominalController,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.done,
              ),
              const SizedBox(height: 16),

              _buildTanggalSection(context),
              const SizedBox(height: 16),

              _buildKategoriDropdown(),
              const SizedBox(height: 20),

              const Divider(
                height: 1,
                thickness: 1,
                color: AppColors.borderDefault,
              ),

              Obx(() {
                if (!controller.isAdvancedOpen.value) {
                  return const SizedBox.shrink();
                }
                return _buildAdvancedFields();
              }),

              // Tombol toggle detail tambahan disembunyikan saat mode edit
              if (!isEdit) ...[
                const SizedBox(height: 16),
                Center(
                  child: Obx(
                    () => InkWell(
                      onTap: controller.toggleAdvanced,
                      borderRadius: BorderRadius.circular(50),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.bgSubtle,
                          borderRadius: BorderRadius.circular(50),
                          border: Border.all(
                            color: AppColors.borderAccent,
                            width: 1,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              controller.isAdvancedOpen.value
                                  ? 'Sembunyikan Detail Tambahan'
                                  : 'Detail Tambahan',
                              style: GoogleFonts.inter(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppColors.brandPrimary,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Icon(
                              controller.isAdvancedOpen.value
                                  ? Icons.keyboard_arrow_up
                                  : Icons.keyboard_arrow_down,
                              color: AppColors.brandPrimary,
                              size: 18,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],

              const SizedBox(height: 28),

              Row(
                children: [
                  Expanded(
                    child: CustomButton(
                      text: 'Batal',
                      isOutlined: true,
                      height: 44,
                      borderRadius: 50,
                      backgroundColor: AppColors.bgSurface,
                      borderColor: AppColors.borderInput,
                      textColor: AppColors.textPrimary,
                      onPressed: Get.back,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Obx(
                      () => CustomButton(
                        text: 'Simpan',
                        height: 44,
                        borderRadius: 50,
                        isLoading: controller.isSaving.value,
                        onPressed: controller.simpanTransaksi,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTanggalSection(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Tanggal', style: AppTextStyles.label),
        const SizedBox(height: 6),
        Obx(() {
          final hasDate = controller.selectedDate.value != null;
          return InkWell(
            onTap: () => controller.pilihTanggal(context),
            borderRadius: BorderRadius.circular(8),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: AppColors.bgInput,
                border: Border.all(color: AppColors.borderInput, width: 1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      hasDate ? controller.formattedDate : 'Pilih tanggal',
                      style: hasDate
                          ? AppTextStyles.input
                          : AppTextStyles.placeholder,
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Icon(
                    Icons.calendar_month,
                    size: 20,
                    color: AppColors.brandPrimary,
                  ),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }

  Widget _buildTipeSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Jenis Transaksi', style: AppTextStyles.label),
        const SizedBox(height: 6),
        Obx(() {
          final isIncome = controller.isIncome;
          return Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: AppColors.bgSectionBar,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.borderDefault),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _TypeToggleOption(
                    label: 'Pengeluaran',
                    icon: Icons.arrow_upward_rounded,
                    isSelected: !isIncome,
                    activeBackground: AppColors.expenseSubtle,
                    activeBorder: AppColors.expense,
                    activeForeground: AppColors.expense,
                    onTap: () => controller.pilihTipe(KategoriType.expense),
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: _TypeToggleOption(
                    label: 'Pemasukan',
                    icon: Icons.arrow_downward_rounded,
                    isSelected: isIncome,
                    activeBackground: AppColors.bgSubtle,
                    activeBorder: AppColors.borderAccent,
                    activeForeground: AppColors.brandPrimary,
                    onTap: () => controller.pilihTipe(KategoriType.income),
                  ),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }

  Widget _buildKategoriDropdown() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Kategori', style: AppTextStyles.label),
        const SizedBox(height: 6),
        Obx(() {
          final items = controller.daftarKategori;
          final current = controller.selectedKategori.value;
          final validValue =
              current != null && items.contains(current) ? current : null;

          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: AppColors.bgInput,
              border: Border.all(color: AppColors.borderInput, width: 1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<KategoriModel>(
                value: validValue,
                isExpanded: true,
                dropdownColor: AppColors.bgSurface,
                hint: Text(
                  controller.isIncome
                      ? 'Pilih kategori pemasukan...'
                      : 'Pilih kategori pengeluaran...',
                  style: AppTextStyles.placeholder,
                ),
                icon: const Icon(
                  Icons.keyboard_arrow_down,
                  color: AppColors.textMuted,
                ),
                items: items.map((kat) {
                  return DropdownMenuItem<KategoriModel>(
                    value: kat,
                    child: Row(
                      children: [
                        Icon(kat.icon, size: 18, color: kat.color),
                        const SizedBox(width: 10),
                        Text(kat.name, style: AppTextStyles.input),
                      ],
                    ),
                  );
                }).toList(),
                onChanged: controller.pilihKategori,
              ),
            ),
          );
        }),
      ],
    );
  }

  Widget _buildAdvancedFields() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 20),
        const _SectionHeader(
          title: 'DETAIL TAMBAHAN',
          subtitle: 'Opsional: tambahkan deskripsi, foto bukti, dan lokasi.',
        ),
        const SizedBox(height: 16),

        Text('Deskripsi', style: AppTextStyles.label),
        const SizedBox(height: 6),
        TextField(
          controller: controller.deskripsiController,
          maxLines: 3,
          style: AppTextStyles.input,
          decoration: InputDecoration(
            hintText: 'Tambahkan catatan transaksi...',
            hintStyle: AppTextStyles.placeholder,
            filled: true,
            fillColor: AppColors.bgInput,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 12,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(
                color: AppColors.borderInput,
                width: 1,
              ),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(
                color: AppColors.borderInput,
                width: 1,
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

        Text('Bukti', style: AppTextStyles.label),
        const SizedBox(height: 6),
        Obx(() {
          final path = controller.buktiPath.value;
          return InkWell(
            onTap: _showPilihSumberFoto,
            borderRadius: BorderRadius.circular(8),
            child: Container(
              width: double.infinity,
              height: 128,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: AppColors.bgInput,
                border: Border.all(color: AppColors.borderInput, width: 1),
                borderRadius: BorderRadius.circular(8),
              ),
              alignment: Alignment.center,
              child: path == null
                  ? Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: AppColors.bgSubtle,
                            shape: BoxShape.circle,
                            border: Border.all(color: AppColors.borderAccent),
                          ),
                          child: const Icon(
                            Icons.add_photo_alternate_outlined,
                            size: 20,
                            color: AppColors.brandPrimary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Tambah foto bukti',
                          style: GoogleFonts.inter(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Ketuk untuk memilih dari kamera atau galeri',
                          style: GoogleFonts.inter(
                            fontSize: 11,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    )
                  : Stack(
                      fit: StackFit.expand,
                      children: [
                        Image.file(File(path), fit: BoxFit.cover),
                        Positioned(
                          top: 8,
                          right: 8,
                          child: GestureDetector(
                            onTap: controller.hapusFoto,
                            child: const CircleAvatar(
                              radius: 14,
                              backgroundColor: Color(0xB30F172A),
                              child: Icon(
                                Icons.close,
                                size: 16,
                                color: AppColors.brandOnPrimary,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
            ),
          );
        }),
        const SizedBox(height: 16),

        CustomTextField(
          label: 'Lokasi Transaksi',
          hintText: 'Masukkan nama lokasi...',
          controller: controller.lokasiController,
          textInputAction: TextInputAction.done,
        ),
        const SizedBox(height: 10),
        Container(
          width: double.infinity,
          height: 132,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.bgSectionBar,
            border: Border.all(color: AppColors.borderDefault, width: 1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Stack(
            children: [
              Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.location_on_outlined,
                      size: 28,
                      color: AppColors.textMuted,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Pratinjau lokasi',
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              Align(
                alignment: Alignment.bottomRight,
                child: OutlinedButton.icon(
                  onPressed: controller.pilihLokasiDummy,
                  style: OutlinedButton.styleFrom(
                    backgroundColor: AppColors.bgSubtle,
                    foregroundColor: AppColors.brandPrimary,
                    side: const BorderSide(
                      color: AppColors.borderAccent,
                      width: 1,
                    ),
                    shape: const StadiumBorder(),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    minimumSize: const Size(0, 32),
                  ),
                  icon: const Icon(Icons.my_location, size: 14),
                  label: Text(
                    'Pilih Lokasi...',
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.brandPrimary,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  void _showPilihSumberFoto() {
    Get.bottomSheet(
      Container(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
        decoration: const BoxDecoration(
          color: AppColors.bgSurface,
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(16),
            topRight: Radius.circular(16),
          ),
        ),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 36,
                height: 4,
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: AppColors.borderInput,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 8),
                leading: const Icon(
                  Icons.camera_alt_outlined,
                  color: AppColors.brandPrimary,
                ),
                title: Text('Kamera', style: AppTextStyles.input),
                onTap: () {
                  Get.back();
                  controller.ambilFoto(ImageSource.camera);
                },
              ),
              const Divider(
                height: 1,
                thickness: 1,
                color: AppColors.borderDefault,
              ),
              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 8),
                leading: const Icon(
                  Icons.photo_library_outlined,
                  color: AppColors.brandPrimary,
                ),
                title: Text('Galeri', style: AppTextStyles.input),
                onTap: () {
                  Get.back();
                  controller.ambilFoto(ImageSource.gallery);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TypeToggleOption extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool isSelected;
  final Color activeBackground;
  final Color activeBorder;
  final Color activeForeground;
  final VoidCallback onTap;

  const _TypeToggleOption({
    required this.label,
    required this.icon,
    required this.isSelected,
    required this.activeBackground,
    required this.activeBorder,
    required this.activeForeground,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        decoration: BoxDecoration(
          color: isSelected ? activeBackground : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isSelected ? activeBorder : Colors.transparent,
            width: 1,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 16,
              color: isSelected ? activeForeground : AppColors.textMuted,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: GoogleFonts.inter(
                fontSize: 13,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                color: isSelected ? activeForeground : AppColors.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final String subtitle;

  const _SectionHeader({
    required this.title,
    required this.subtitle,
  });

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
