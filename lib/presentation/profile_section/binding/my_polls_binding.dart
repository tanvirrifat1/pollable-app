import 'package:get/get.dart';

import '../../../data/providers/profile_provider.dart';
import '../../../data/repositories/profile_repository_impl.dart';
import '../../../domain/repositories/profile_repository.dart';
import '../../../domain/usecases/get_my_polls_usecase.dart';
import '../../../services/secure_storage_service.dart';
import '../controller/my_polls_controller.dart';

class MyPollsBinding extends Bindings {
  @override
  void dependencies() {
    if (!Get.isRegistered<ProfileProvider>()) {
      Get.lazyPut<ProfileProvider>(
            () => ProfileProvider(
          secureStorageService: SecureStorageService(),
        ),
      );
    }

    if (!Get.isRegistered<ProfileRepository>()) {
      Get.lazyPut<ProfileRepository>(
            () => ProfileRepositoryImpl(
          profileProvider: Get.find<ProfileProvider>(),
        ),
      );
    }

    if (!Get.isRegistered<GetMyPollsUseCase>()) {
      Get.lazyPut<GetMyPollsUseCase>(
            () => GetMyPollsUseCase(
          repository: Get.find<ProfileRepository>(),
        ),
      );
    }

    if (!Get.isRegistered<MyPollsController>()) {
      Get.lazyPut<MyPollsController>(
            () => MyPollsController(
          getMyPollsUseCase: Get.find<GetMyPollsUseCase>(),
        ),
      );
    }
  }
}