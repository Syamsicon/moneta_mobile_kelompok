import 'package:get/get.dart';
import 'package:moneta/services/transaction_service.dart';
import 'riwayat_controller.dart';

class RiwayatBinding extends Bindings {
  @override
  void dependencies() {
    if (!Get.isRegistered<TransactionService>()) {
      Get.put<TransactionService>(
        TransactionService(useDummyFallback: false),
        permanent: true,
      );
    }
    Get.lazyPut<RiwayatController>(
      () => RiwayatController(service: Get.find<TransactionService>()),
    );
  }
}

