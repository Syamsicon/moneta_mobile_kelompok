import 'package:get/get.dart';
import 'package:moneta/services/transaction_service.dart';
import 'pencatatan_controller.dart';

class PencatatanBinding extends Bindings {
  @override
  void dependencies() {
    if (!Get.isRegistered<TransactionService>()) {
      Get.put<TransactionService>(
        TransactionService(useDummyFallback: false),
        permanent: true,
      );
    }
    Get.lazyPut<PencatatanController>(
      () => PencatatanController(service: Get.find<TransactionService>()),
    );
  }
}
