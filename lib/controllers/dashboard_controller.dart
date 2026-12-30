import 'package:get/get.dart';

import '../models/transaction_model.dart';
import '../routes/app_routes.dart';

class DashboardController extends GetxController {
  // Profil
  final userName = 'Sutarman, T'.obs;
  final currentDate = 'Kamis, 13 November 2026'.obs;
  final userInitial = 'ST'.obs;

  // Saldo (dummy)
  final bulanLabel = 'Oktober'.obs;
  final totalSaldo = 8450000.0.obs;
  final masuk = 4000000.0.obs;
  final keluar = 1200000.0.obs;
  final selisihBulan = 2800000.0.obs; // chip "+Rp2,8 jt (Okt)"

  // Rencana vs Realita
  final rencana = 4000000.0.obs;
  final realita = 1200000.0.obs;

  double get realitaFraction =>
      rencana.value <= 0 ? 0 : (realita.value / rencana.value).clamp(0.0, 1.0);
  int get realitaPercent => (realitaFraction * 100).round();

  // Navigasi (dipakai MonetaBottomNav lewat parameter currentIndex)
  final selectedNavIndex = 0.obs;

  final transactions = <TransactionModel>[].obs;

  @override
  void onInit() {
    super.onInit();
    // `location` sementara dipakai untuk nama kategori (sesuai target UI).
    final dummy = <List<dynamic>>[
      ['Kopi Kenangan', '2026-10-30', 'makan_minum', -28000.0],
      ['GoRide Kantor', '2026-10-29', 'transportasi', -18500.0],
      ['Superindo Groceries', '2026-10-28', 'lainnya', -185000.0],
      ['Spotify Family', '2026-10-27', 'hiburan', -86900.0],
      ['Warteg Bahari', '2026-10-26', 'makan_minum', -24000.0],
      ['Top Up E-Money', '2026-10-25', 'transportasi', -100000.0],
    ];
    transactions.assignAll([
      for (var i = 0; i < dummy.length; i++)
        TransactionModel(
          id: '${i + 1}',
          merchantName: dummy[i][0] as String,
          date: dummy[i][1] as String,
          kategoriId: dummy[i][2] as String,
          amount: dummy[i][3] as double,
          location: ''
        ),
    ]);
  }

  void onSettingsClick() => Get.toNamed(AppRoutes.setelan);
  void onQuickAddClick() => Get.toNamed(AppRoutes.pencatatan);
}