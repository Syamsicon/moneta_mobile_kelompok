import 'package:get/get.dart';
import 'package:moneta/services/planning_service.dart';

import 'alokasi_controller.dart';

class AlokasiBinding extends Bindings {
  @override
  void dependencies() {
    if (!Get.isRegistered<PlanningService>()) {
      Get.put<PlanningService>(
        PlanningService(useDummyFallback: false),
        permanent: true,
      );
    }
    Get.lazyPut<AlokasiController>(
      () => AlokasiController(service: Get.find<PlanningService>()),
    );
  }
}

