import 'package:get/get.dart';

import '../services/auth_service.dart';
import '../routes/app_routes.dart';
import '../widgets/app_snackbar.dart';

class SetelanController extends GetxController {
  final userName = ''.obs;
  final userEmail = ''.obs;

  final modeOptions = const ['Terang', 'Gelap'];
  final bahasaOptions = const ['Indonesia', 'English'];
  final mataUangOptions = const ['IDR', 'USD'];

  final selectedMode = 'Terang'.obs;
  final selectedBahasa = 'Indonesia'.obs;
  final selectedMataUang = 'IDR'.obs;
  final isNotifikasiAktif = true.obs;

  @override
  void onInit() {
    super.onInit();
    final user = Get.find<AuthService>().user.value;
    userName.value = user?.username ?? '';
    userEmail.value = user?.email ?? '';
  }

  void setMode(String value) => selectedMode.value = value;
  void setBahasa(String value) => selectedBahasa.value = value;
  void setMataUang(String value) => selectedMataUang.value = value;
  void toggleNotifikasi() => isNotifikasiAktif.toggle();

  void onEditProfilTap() {
    Get.toNamed(AppRoutes.editProfil);
  }

  void onEksporTransaksiTap() {
    AppSnackbar.info(
      'Ekspor transaksi',
      'Fitur ekspor transaksi segera hadir',
    );
  }

  void onPusatBantuanTap() {
    AppSnackbar.info('Pusat bantuan', 'Hubungi tim dukungan Moneta');
  }

  void onKebijakanPrivasiTap() {
    AppSnackbar.info('Kebijakan privasi', 'Kebijakan privasi Moneta');
  }

  Future<void> logout() async {
    await Get.find<AuthService>().clearSession();
    Get.offAllNamed(AppRoutes.login);
  }
}
