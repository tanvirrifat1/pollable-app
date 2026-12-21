import 'package:get/get.dart';

import '../../../data/providers/following_provider.dart';
import '../../../data/repositories/following_repository_impl.dart';
import '../../../domain/repositories/following_repository.dart';
import '../../../domain/usecases/social/get_following_usecase.dart';
import '../../../services/secure_storage_service.dart';
import '../controller/following_controller.dart';

class FollowingBinding extends Bindings {
  @override
  void dependencies() {
    if (!Get.isRegistered<SecureStorageService>()) {
      Get.lazyPut<SecureStorageService>(
            () => SecureStorageService(),
        fenix: true,
      );
    }

    Get.lazyPut<FollowingProvider>(
          () => FollowingProvider(
        secureStorageService: Get.find<SecureStorageService>(),
      ),
      fenix: true,
    );

    Get.lazyPut<FollowingRepository>(
          () => FollowingRepositoryImpl(
        provider: Get.find<FollowingProvider>(),
      ),
      fenix: true,
    );

    Get.lazyPut<GetFollowingUseCase>(
          () => GetFollowingUseCase(
        repository: Get.find<FollowingRepository>(),
      ),
      fenix: true,
    );

    Get.lazyPut<FollowingController>(
          () => FollowingController(
        getFollowingUseCase: Get.find<GetFollowingUseCase>(),
      ),
      fenix: true,
    );
  }
}