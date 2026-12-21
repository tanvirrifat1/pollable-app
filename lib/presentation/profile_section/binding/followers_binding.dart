import 'package:get/get.dart';

import '../../../data/providers/follower_provider.dart';
import '../../../data/repositories/follower_repository_impl.dart';
import '../../../domain/repositories/follower_repository.dart';
import '../../../domain/usecases/social/get_followers_usecase.dart';
import '../../../services/secure_storage_service.dart';
import '../controller/followers_controller.dart';

class FollowersBinding extends Bindings {
  @override
  void dependencies() {
    if (!Get.isRegistered<SecureStorageService>()) {
      Get.lazyPut<SecureStorageService>(
            () => SecureStorageService(),
        fenix: true,
      );
    }

    Get.lazyPut<FollowerProvider>(
          () => FollowerProvider(
        secureStorageService: Get.find<SecureStorageService>(),
      ),
      fenix: true,
    );

    Get.lazyPut<FollowerRepository>(
          () => FollowerRepositoryImpl(
        provider: Get.find<FollowerProvider>(),
      ),
      fenix: true,
    );

    Get.lazyPut<GetFollowersUseCase>(
          () => GetFollowersUseCase(
        repository: Get.find<FollowerRepository>(),
      ),
      fenix: true,
    );

    Get.lazyPut<FollowersController>(
          () => FollowersController(
        getFollowersUseCase: Get.find<GetFollowersUseCase>(),
      ),
      fenix: true,
    );
  }
}