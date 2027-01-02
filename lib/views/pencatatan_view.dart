import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';
import 'package:flutter_osm_plugin/flutter_osm_plugin.dart' as osm;

import '../controllers/edit_transaksi_controller.dart';
import '../controllers/pencatatan_controller.dart';
import '../models/kategori_model.dart';
import '../models/transaction_model.dart';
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

  Widget _buildBuktiPreview(
    String path, {
    String? previewUrl,
    bool isLoading = false,
  }) {
    if (isLoading) {
      return const Center(
        child: SizedBox(
          width: 24,
          height: 24,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: AppColors.brandPrimary,
          ),
        ),
      );
    }

    final remoteUrl = TransactionModel.isRemoteUrl(previewUrl)
        ? previewUrl!
        : (TransactionModel.isRemoteUrl(path) ? path : null);
    if (remoteUrl != null) {
      return Image.network(
        remoteUrl,
        fit: BoxFit.cover,
        loadingBuilder: (context, child, loadingProgress) {
          if (loadingProgress == null) return child;
          return const Center(
            child: SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: AppColors.brandPrimary,
              ),
            ),
          );
        },
        errorBuilder: (_, _, _) => _buildBuktiErrorPlaceholder(),
      );
    }

    if (TransactionModel.isStoragePath(path)) {
      return _buildBuktiErrorPlaceholder();
    }

    return Image.file(
      File(path),
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => _buildBuktiErrorPlaceholder(),
    );
  }

  Widget _buildBuktiErrorPlaceholder() {
    return Container(
      color: AppColors.bgInput,
      alignment: Alignment.center,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.broken_image_outlined,
            size: 24,
            color: AppColors.textMuted,
          ),
          const SizedBox(height: 4),
          Text(
            'Gagal memuat foto bukti',
            style: GoogleFonts.inter(
              fontSize: 11,
              color: AppColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showDeleteTransactionDialog(BuildContext context) async {
    final editController = controller as EditTransaksiController;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.bgSurface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        title: Text(
          'Hapus Transaksi',
          style: GoogleFonts.inter(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        content: Text(
          'Apakah Anda yakin ingin menghapus transaksi "${editController.transaksiLama.merchantName}"?',
          style: GoogleFonts.inter(
            fontSize: 14,
            color: AppColors.textMuted,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            style: TextButton.styleFrom(
              foregroundColor: AppColors.textMuted,
            ),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.expense,
              foregroundColor: AppColors.brandOnPrimary,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await editController.hapusTransaksi();
    }
  }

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
        actions: isEdit
            ? [
                Obx(
                  () => IconButton(
                    tooltip: 'Hapus transaksi',
                    onPressed: controller.isSaving.value
                        ? null
                        : () => _showDeleteTransactionDialog(context),
                    icon: const Icon(
                      Icons.delete_outline,
                      color: AppColors.expense,
                      size: 22,
                    ),
                  ),
                ),
              ]
            : null,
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
                  maxLength: TransactionModel.maxTitleLength,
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
                return _buildAdvancedFields(context);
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

  Widget _buildAdvancedFields(BuildContext context) {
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
          maxLength: TransactionModel.maxDescriptionLength,
          style: AppTextStyles.input,
          decoration: InputDecoration(
            hintText: 'Tambahkan catatan transaksi...',
            hintStyle: AppTextStyles.placeholder,
            counterText: '',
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
          final previewUrl = controller.buktiPreviewUrl.value;
          final isLoading = controller.isLoadingBukti.value;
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
                        _buildBuktiPreview(
                          path,
                          previewUrl: previewUrl,
                          isLoading: isLoading,
                        ),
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
          maxLength: TransactionModel.maxLocationNameLength,
          onChanged: (_) {
            controller.selectedLocationLatitude.value = null;
            controller.selectedLocationLongitude.value = null;
          },
          textInputAction: TextInputAction.done,
        ),
        const SizedBox(height: 10),
        _buildLocationPreview(context),
      ],
    );
  }

  Widget _buildLocationPreview(BuildContext context) {
    return Obx(() {
      final latitude = controller.selectedLocationLatitude.value;
      final longitude = controller.selectedLocationLongitude.value;
      final selectedPoint = latitude != null && longitude != null
          ? LatLng(latitude, longitude)
          : null;

      return ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: SizedBox(
          height: 190,
          child: Stack(
            children: [
              FlutterMap(
                options: MapOptions(
                  initialCenter:
                      selectedPoint ?? const LatLng(-6.972919, 107.630900),
                  initialZoom: 13,
                  interactionOptions: const InteractionOptions(
                    flags: InteractiveFlag.none,
                  ),
                ),
                children: [
                  TileLayer(
                    urlTemplate:
                        'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'com.example.moneta',
                  ),
                  if (selectedPoint != null)
                    MarkerLayer(
                      markers: [
                        Marker(
                          point: selectedPoint,
                          width: 40,
                          height: 40,
                          child: const Icon(
                            Icons.location_on,
                            color: AppColors.expense,
                            size: 36,
                          ),
                        ),
                      ],
                    ),
                  ExpandableAttributionLayer(
                    expandedBuilder: (context) =>
                        const Text('© OpenStreetMap contributors'),
                  ),
                ],
              ),
              Positioned(
                right: 10,
                bottom: 10,
                child: FilledButton.icon(
                  onPressed: () => _pilihLokasi(context),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.bgSurface,
                    foregroundColor: AppColors.brandPrimary,
                  ),
                  icon: const Icon(Icons.map_outlined, size: 18),
                  label: const Text('Pilih di peta'),
                ),
              ),
            ],
          ),
        ),
      );
    });
  }

  Future<void> _pilihLokasi(BuildContext context) async {
    final latitude = controller.selectedLocationLatitude.value;
    final longitude = controller.selectedLocationLongitude.value;
    final initialPoint = latitude != null && longitude != null
        ? LatLng(latitude, longitude)
        : null;

    final location = await showDialog<_SelectedLocation>(
      context: context,
      builder: (context) => _LocationPickerDialog(initialPoint: initialPoint),
    );
    if (location == null) return;

    controller.selectedLocationLatitude.value = location.point.latitude;
    controller.selectedLocationLongitude.value = location.point.longitude;
    controller.lokasiController.text = location.name;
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

class _SelectedLocation {
  final LatLng point;
  final String name;

  const _SelectedLocation({required this.point, required this.name});
}

class _LocationPickerDialog extends StatefulWidget {
  final LatLng? initialPoint;

  const _LocationPickerDialog({required this.initialPoint});

  @override
  State<_LocationPickerDialog> createState() => _LocationPickerDialogState();
}

class _LocationPickerDialogState extends State<_LocationPickerDialog> {
  static const _defaultPoint = LatLng(-6.972919, 107.630900);

  final _mapController = MapController();
  final _searchController = TextEditingController();
  Timer? _searchDebounce;
  late LatLng _selectedPoint = widget.initialPoint ?? _defaultPoint;
  String? _selectedName;
  List<osm.SearchInfo> _suggestions = [];
  bool _isSearching = false;

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _search(String query) {
    _searchDebounce?.cancel();
    if (query.trim().length < 3) {
      setState(() {
        _suggestions = [];
        _isSearching = false;
      });
      return;
    }

    _searchDebounce = Timer(const Duration(milliseconds: 450), () async {
      setState(() => _isSearching = true);
      try {
        final results = await osm.addressSuggestion(
          query.trim(),
          limitInformation: 5,
          locale: 'id',
        );
        if (!mounted) return;
        setState(() {
          _suggestions = results;
          _isSearching = false;
        });
      } catch (_) {
        if (!mounted) return;
        setState(() {
          _suggestions = [];
          _isSearching = false;
        });
        Get.snackbar(
          'Pencarian lokasi gagal',
          'Tidak dapat memuat saran alamat. Silakan coba lagi.',
          snackPosition: SnackPosition.BOTTOM,
          margin: const EdgeInsets.all(16),
        );
      }
    });
  }

  void _selectSuggestion(osm.SearchInfo suggestion) {
    final point = suggestion.point;
    if (point == null) return;

    final name = TransactionModel.clampLocationName(
      suggestion.address?.toString() ?? '',
    );
    setState(() {
      _selectedPoint = LatLng(point.latitude, point.longitude);
      _selectedName = name.isEmpty ? null : name;
      _suggestions = [];
      _searchController.text = name;
    });
    _mapController.move(_selectedPoint, 16);
  }

  Future<void> _pickCurrentLocation() async {
    try {
      final point = await osm.showSimplePickerLocation(
        context: context,
        title: 'Pilih Lokasi Saat Ini',
        textConfirmPicker: 'Gunakan lokasi',
        textCancelPicker: 'Batal',
        initCurrentUserPosition: const osm.UserTrackingOption(
          enableTracking: true,
          unFollowUser: false,
        ),
      );
      if (point == null || !mounted) return;

      setState(() {
        _selectedPoint = LatLng(point.latitude, point.longitude);
        _selectedName = null;
      });
      _mapController.move(_selectedPoint, 16);
    } catch (_) {
      if (!mounted) return;
      Get.snackbar(
        'Lokasi tidak tersedia',
        'Pastikan izin lokasi aktif lalu coba lagi.',
        snackPosition: SnackPosition.BOTTOM,
        margin: const EdgeInsets.all(16),
      );
    }
  }

  Future<void> _confirmLocation() async {
    var name = _selectedName;
    if (name == null || name.trim().isEmpty) {
      name = await osm.reverseGeocodeAddress(
        osm.GeoPoint(
          latitude: _selectedPoint.latitude,
          longitude: _selectedPoint.longitude,
        ),
        locale: 'id',
      );
    }

    if (!mounted) return;
    final trimmedName = TransactionModel.clampLocationName(name ?? '');
    Navigator.of(context).pop(
      _SelectedLocation(
        point: _selectedPoint,
        name: trimmedName.isNotEmpty
            ? trimmedName
            : '${_selectedPoint.latitude.toStringAsFixed(5)}, '
                  '${_selectedPoint.longitude.toStringAsFixed(5)}',
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.sizeOf(context);

    return Dialog(
      child: SizedBox(
        width: screenSize.width > 600 ? 520 : screenSize.width,
        height: screenSize.height * 0.82,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Pilih Lokasi Transaksi',
                      style: GoogleFonts.inter(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Gunakan lokasi saat ini',
                    onPressed: _pickCurrentLocation,
                    icon: const Icon(
                      Icons.my_location,
                      color: AppColors.brandPrimary,
                    ),
                  ),
                ],
              ),
              TextField(
                controller: _searchController,
                onChanged: _search,
                decoration: InputDecoration(
                  hintText: 'Cari nama tempat atau alamat',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _isSearching
                      ? const Padding(
                          padding: EdgeInsets.all(12),
                          child: SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        )
                      : null,
                  border: const OutlineInputBorder(),
                ),
              ),
              if (_suggestions.isNotEmpty)
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 140),
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: _suggestions.length,
                    itemBuilder: (context, index) {
                      final suggestion = _suggestions[index];
                      final name = suggestion.address?.toString() ?? '';
                      return ListTile(
                        dense: true,
                        leading: const Icon(Icons.place_outlined),
                        title: Text(
                          name.isEmpty ? 'Lokasi tanpa nama' : name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        onTap: () => _selectSuggestion(suggestion),
                      );
                    },
                  ),
                ),
              const SizedBox(height: 12),
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: FlutterMap(
                    mapController: _mapController,
                    options: MapOptions(
                      initialCenter: _selectedPoint,
                      initialZoom: widget.initialPoint == null ? 13 : 16,
                      onTap: (_, point) {
                        setState(() {
                          _selectedPoint = point;
                          _selectedName = null;
                          _suggestions = [];
                          _searchController.clear();
                        });
                        FocusScope.of(context).unfocus();
                      },
                    ),
                    children: [
                      TileLayer(
                        urlTemplate:
                            'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                        userAgentPackageName: 'com.example.moneta',
                      ),
                      MarkerLayer(
                        markers: [
                          Marker(
                            point: _selectedPoint,
                            width: 44,
                            height: 44,
                            child: const Icon(
                              Icons.location_on,
                              color: AppColors.expense,
                              size: 40,
                            ),
                          ),
                        ],
                      ),
                      ExpandableAttributionLayer(
                        expandedBuilder: (context) =>
                            const Text('© OpenStreetMap contributors'),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Ketuk peta untuk memilih titik, atau cari alamat di atas.',
                style: GoogleFonts.inter(
                  fontSize: 11,
                  color: AppColors.textMuted,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Batal'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      onPressed: _confirmLocation,
                      child: const Text('Gunakan lokasi'),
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
