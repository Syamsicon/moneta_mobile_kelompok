import 'package:get/get.dart';

import '../services/auth_service.dart';
import '../routes/app_routes.dart';
import '../widgets/app_snackbar.dart';

class SetelanController extends GetxController {
  final userName = ''.obs;
  final userEmail = ''.obs;

  final modeOptions = const ['Terang', 'Gelap'];
  final bahasaOptions = const ['Indonesia'];
  final mataUangOptions = const ['IDR'];

  final selectedMode = 'Terang'.obs;
  final selectedBahasa = 'Indonesia'.obs;
  final selectedMataUang = 'IDR'.obs;
  final isNotifikasiAktif = true.obs;

  @override
  void onInit() {
    super.onInit();
    if (Get.isRegistered<AuthService>()) {
      final user = Get.find<AuthService>().user.value;
      userName.value = user?.username ?? '';
      userEmail.value = user?.email ?? '';
    }
  }

  void setMode(String value) => selectedMode.value = value;
  void setBahasa(String value) => selectedBahasa.value = value;
  void setMataUang(String value) => selectedMataUang.value = value;
  void toggleNotifikasi() => isNotifikasiAktif.toggle();

  void onEditProfilTap() {
    AppSnackbar.info(
      'Layanan tidak tersedia',
      'Fitur edit profil saat ini belum tersedia',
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
