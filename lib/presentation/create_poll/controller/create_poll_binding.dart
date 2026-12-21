import 'package:get/get.dart';

import '../../../domain/repositories/poll_repository.dart';
import 'create_poll_flow_controller.dart';

class CreatePollBinding extends Bindings {
  @override
  void dependencies() {
    if (!Get.isRegistered<CreatePollFlowController>()) {
      Get.put(
        CreatePollFlowController(
          pollRepository: Get.find<PollRepository>(),
        ),
        permanent: false,
      );
    }
  }
}