import 'package:get/get.dart';

import '../../../data/providers/saved_polls_provider.dart';
import '../../../data/repositories/saved_polls_repository_impl.dart';
import '../../../domain/repositories/saved_polls_repository.dart';
import '../../../domain/usecases/polls/get_saved_polls_usecase.dart';
import '../../../services/secure_storage_service.dart';
import '../controller/saved_polls_controller.dart';

class SavedPollsBinding extends Bindings {
  @override
  void dependencies() {
    if (!Get.isRegistered<SavedPollsProvider>()) {
      Get.lazyPut<SavedPollsProvider>(
            () => SavedPollsProvider(
          secureStorageService: SecureStorageService(),
        ),
      );
    }

    if (!Get.isRegistered<SavedPollsRepository>()) {
      Get.lazyPut<SavedPollsRepository>(
            () => SavedPollsRepositoryImpl(
          provider: Get.find<SavedPollsProvider>(),
        ),
      );
    }

    if (!Get.isRegistered<GetSavedPollsUsecase>()) {
      Get.lazyPut<GetSavedPollsUsecase>(
            () => GetSavedPollsUsecase(
          repository: Get.find<SavedPollsRepository>(),
        ),
      );
    }

    if (!Get.isRegistered<SavedPollsController>()) {
      Get.lazyPut<SavedPollsController>(
            () => SavedPollsController(
          useCase: Get.find<GetSavedPollsUsecase>(),
        ),
      );
    }
  }
}