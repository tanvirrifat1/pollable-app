import 'package:get/get.dart';

import '../../../data/providers/social_follow_provider.dart';
import '../../../data/repositories/social_follow_repository_impl.dart';
import '../../../domain/repositories/social_follow_repository.dart';
import '../../../domain/usecases/social/accept_follow_request_usecase.dart';
import '../../../domain/usecases/social/follow_user_usecase.dart';
import '../../../domain/usecases/social/unfollow_user_usecase.dart';
import '../../../services/secure_storage_service.dart';

class SocialFollowBinding extends Bindings {
  @override
  void dependencies() {
    if (!Get.isRegistered<SecureStorageService>()) {
      Get.lazyPut<SecureStorageService>(
            () => SecureStorageService(),
        fenix: true,
      );
    }

    if (!Get.isRegistered<SocialFollowProvider>()) {
      Get.lazyPut<SocialFollowProvider>(
            () => SocialFollowProvider(
          secureStorageService: Get.find<SecureStorageService>(),
        ),
        fenix: true,
      );
    }

    if (!Get.isRegistered<SocialFollowRepository>()) {
      Get.lazyPut<SocialFollowRepository>(
            () => SocialFollowRepositoryImpl(
          provider: Get.find<SocialFollowProvider>(),
        ),
        fenix: true,
      );
    }

    if (!Get.isRegistered<FollowUserUseCase>()) {
      Get.lazyPut<FollowUserUseCase>(
            () => FollowUserUseCase(
          repository: Get.find<SocialFollowRepository>(),
        ),
        fenix: true,
      );
    }

    if (!Get.isRegistered<UnfollowUserUseCase>()) {
      Get.lazyPut<UnfollowUserUseCase>(
            () => UnfollowUserUseCase(
          repository: Get.find<SocialFollowRepository>(),
        ),
        fenix: true,
      );
    }

    if (!Get.isRegistered<AcceptFollowRequestUseCase>()) {
      Get.lazyPut<AcceptFollowRequestUseCase>(
            () => AcceptFollowRequestUseCase(
          repository: Get.find<SocialFollowRepository>(),
        ),
        fenix: true,
      );
    }
  }
}