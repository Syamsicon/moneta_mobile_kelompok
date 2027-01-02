import 'package:get/get.dart';
import 'package:moneta/controllers/rekomendasi_controller.dart';
import 'package:moneta/services/transaction_service.dart';

class RekomendasiBinding extends Bindings {
  @override
  void dependencies() {
    if (!Get.isRegistered<TransactionService>()) {
      Get.put<TransactionService>(
        TransactionService(useDummyFallback: false),
        permanent: true,
      );
    }
    Get.lazyPut<RekomendasiController>(
      () => RekomendasiController(
        transactionService: Get.find<TransactionService>(),
      ),
    );
  }
}