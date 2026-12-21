import 'package:get/get.dart';

import '../../../data/providers/other_profile_provider.dart';
import '../../../data/repositories/other_profile_repository_impl.dart';
import '../../../domain/repositories/other_profile_repository.dart';
import '../../../domain/usecases/other_profile/get_other_user_polls_usecase.dart';
import '../../../domain/usecases/other_profile/get_other_user_profile_usecase.dart';
import '../../../services/secure_storage_service.dart';

class OtherProfileBinding extends Bindings {
  @override
  void dependencies() {
    if (!Get.isRegistered<OtherProfileProvider>()) {
      Get.lazyPut<OtherProfileProvider>(
            () => OtherProfileProvider(
          secureStorageService: SecureStorageService(),
        ),
      );
    }

    if (!Get.isRegistered<OtherProfileRepository>()) {
      Get.lazyPut<OtherProfileRepository>(
            () => OtherProfileRepositoryImpl(
          provider: Get.find<OtherProfileProvider>(),
        ),
      );
    }

    if (!Get.isRegistered<GetOtherUserProfileUsecase>()) {
      Get.lazyPut<GetOtherUserProfileUsecase>(
            () => GetOtherUserProfileUsecase(
          Get.find<OtherProfileRepository>(),
        ),
      );
    }

    if (!Get.isRegistered<GetOtherUserPollsUsecase>()) {
      Get.lazyPut<GetOtherUserPollsUsecase>(
            () => GetOtherUserPollsUsecase(
          Get.find<OtherProfileRepository>(),
        ),
      );
    }
  }
}