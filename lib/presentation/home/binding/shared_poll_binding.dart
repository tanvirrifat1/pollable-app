import 'package:get/get.dart';

import '../../../domain/usecases/get_shared_poll_details_usecase.dart';
import '../controller/shared_poll_controller.dart';

class SharedPollBinding extends Bindings {
  @override
  void dependencies() {
    if (!Get.isRegistered<SharedPollController>()) {
      Get.lazyPut<SharedPollController>(
            () => SharedPollController(
          Get.find<GetSharedPollDetailsUsecase>(),
        ),
      );
    }
  }
}