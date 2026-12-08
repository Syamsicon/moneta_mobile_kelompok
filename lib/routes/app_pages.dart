import 'package:get/get.dart';
import 'package:moneta/controllers/alokasi_binding.dart';
import 'package:moneta/controllers/edit_profil_binding.dart';
import 'package:moneta/controllers/edit_transaksi_binding.dart';
import 'package:moneta/controllers/login_binding.dart';
import 'package:moneta/controllers/pencatatan_binding.dart';
import 'package:moneta/controllers/rekomendasi_binding.dart';
import 'package:moneta/controllers/riwayat_binding.dart';
import 'package:moneta/controllers/registrasi_binding.dart';
import 'package:moneta/controllers/setelan_binding.dart';
import 'package:moneta/views/edit_profil_view.dart';
import 'package:moneta/views/login_view.dart';
import 'package:moneta/views/registrasi_view.dart';
import 'package:moneta/views/riwayat_view.dart';
import 'package:moneta/views/alokasi_view.dart';
import 'package:moneta/views/pencatatan_view.dart';
import 'package:moneta/views/rekomendasi_view.dart';
import 'package:moneta/views/setelan_view.dart';

import '../controllers/dashboard_binding.dart';
import '../views/dashboard_view.dart';
import 'app_routes.dart';

class AppPages {
  static final pages = [
    GetPage(
      name: AppRoutes.dashboard,
      page: () => const DashboardView(),
      binding: DashboardBinding(),
    ),
    GetPage(
      name: AppRoutes.alokasi,
      page: () => const AlokasiView(),
      binding: AlokasiBinding(),
    ),
    GetPage(
      name: AppRoutes.rekomendasi,
      page: () => const RekomendasiView(),
      binding: RekomendasiBinding()
    ),
    GetPage(
      name: AppRoutes.pencatatan,
      page: () => const PencatatanView(),
      binding: PencatatanBinding(),
    ),
    GetPage(
      name: AppRoutes.riwayat,
      page: () => const RiwayatView(),
      binding: RiwayatBinding()
    ),
    GetPage(
      name: AppRoutes.editTransaksi,
      page: () => const PencatatanView(isEdit: true),
      binding: EditTransaksiBinding(),
    ),
    GetPage(
      name: AppRoutes.registrasi, 
      page: () => const RegistrasiView(),
      binding: RegistrasiBinding(),
    ),
    GetPage(
      name: AppRoutes.login,
      page: () => const LoginView(),
      binding: LoginBinding(),
    ),
    GetPage(
      name: AppRoutes.setelan,
      page: () => const SetelanView(),
      binding: SetelanBinding(),
    ),
    GetPage(
      name: AppRoutes.editProfil,
      page: () => const EditProfilView(),
      binding: EditProfilBinding(),
    ),
  ];
}
