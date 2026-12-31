import 'package:get/get.dart';
import 'package:moneta/services/planning_service.dart';

import 'alokasi_controller.dart';

class AlokasiBinding extends Bindings {
  @override
  void dependencies() {
    if (!Get.isRegistered<PlanningService>()) {
<<<<<<< HEAD
      Get.lazyPut<PlanningService>(
        () => PlanningService(useDummyFallback: false),
      );
=======
      Get.put<PlanningService>(PlanningService(), permanent: true);
>>>>>>> f68f083d6a2712c759dcd652f1529951c785c726
    }
    Get.lazyPut<AlokasiController>(
      () => AlokasiController(service: Get.find<PlanningService>()),
    );
  }
}

