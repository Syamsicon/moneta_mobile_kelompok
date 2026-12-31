import 'package:get/get.dart';
import 'package:moneta/services/planning_service.dart';
import 'package:moneta/services/transaction_service.dart';
import 'dashboard_controller.dart';

class DashboardBinding extends Bindings {
  @override
  void dependencies() {
    if (!Get.isRegistered<TransactionService>()) {
      Get.put<TransactionService>(
        TransactionService(useDummyFallback: false),
        permanent: true,
      );
    }
    if (!Get.isRegistered<PlanningService>()) {
      Get.put<PlanningService>(PlanningService(), permanent: true);
    }
    if (!Get.isRegistered<PlanningService>()) {
      Get.put<PlanningService>(PlanningService(), permanent: true);
    }
    Get.lazyPut<DashboardController>(
      () => DashboardController(
        service: Get.find<TransactionService>(),
        planningService: Get.find<PlanningService>(),
      ),
    );
  }
}

