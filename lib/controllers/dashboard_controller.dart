import 'package:get/get.dart';

import '../models/transaction_model.dart';
import '../network/api_exception.dart';
import '../routes/app_routes.dart';
import '../services/transaction_service.dart';

class DashboardController extends GetxController {
  final TransactionService? _injectedService;

  DashboardController({TransactionService? service})
      : _injectedService = service;

  TransactionService get _service =>
      _injectedService ??
      (Get.isRegistered<TransactionService>()
          ? Get.find<TransactionService>()
          : TransactionService());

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
  final isLoading = false.obs;
  final isUsingDummyData = false.obs;
  final errorMessage = RxnString();

  @override
  void onInit() {
    super.onInit();
    loadTransactions();
  }

  /// Memuat daftar transaksi melalui [TransactionService].
  Future<void> loadTransactions({
    Map<String, dynamic>? query,
    List<dynamic>? testPayload,
  }) async {
    isLoading.value = true;
    errorMessage.value = null;
    try {
      final result = await _service.fetchTransactions(
        query: query,
        testPayload: testPayload,
      );
      transactions.assignAll(result.transactions);
      isUsingDummyData.value = result.isFallbackDummy;
    } on ApiException catch (e) {
      if (e.isUnauthorized) {
        transactions.clear();
        isUsingDummyData.value = false;
        errorMessage.value = 'Sesi berakhir, silakan login ulang';
      } else {
        errorMessage.value = e.message;
      }
    } catch (_) {
      errorMessage.value = 'Gagal memuat data transaksi';
    } finally {
      isLoading.value = false;
    }
  }

  /// Memuat daftar transaksi langsung dari payload JSON mentah (untuk pengujian).
  void loadFromPayload(List<dynamic> payload) {
    transactions.assignAll(_service.parseTransactionList(payload));
    isUsingDummyData.value = false;
    errorMessage.value = null;
  }

  void onSettingsClick() => Get.toNamed(AppRoutes.setelan);
  void onQuickAddClick() => Get.toNamed(AppRoutes.pencatatan);
}