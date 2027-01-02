import 'package:get/get.dart';
import 'package:moneta/services/transaction_service.dart';
import 'edit_transaksi_controller.dart';

class EditTransaksiBinding extends Bindings {
  @override
  void dependencies() {
    if (!Get.isRegistered<TransactionService>()) {
      Get.put<TransactionService>(
        TransactionService(useDummyFallback: false),
        permanent: true,
      );
    }
    Get.lazyPut<EditTransaksiController>(
      () => EditTransaksiController(service: Get.find<TransactionService>()),
    );
  }
}
