import 'package:get/get.dart';

import '../../../domain/entities/other_profile/other_user_poll_entity.dart';
import '../../../domain/entities/other_profile/other_user_profile_entity.dart';
import '../../../domain/usecases/other_profile/get_other_user_polls_usecase.dart';
import '../../../domain/usecases/other_profile/get_other_user_profile_usecase.dart';

class OtherProfileController extends GetxController {
  final GetOtherUserProfileUsecase getOtherUserProfileUsecase;
  final GetOtherUserPollsUsecase getOtherUserPollsUsecase;

  OtherProfileController({
    required this.getOtherUserProfileUsecase,
    required this.getOtherUserPollsUsecase,
  });

  final RxBool isLoading = true.obs;
  final RxString errorMessage = ''.obs;
  final Rxn<OtherUserProfileEntity> profile = Rxn<OtherUserProfileEntity>();
  final RxList<OtherUserPollEntity> polls = <OtherUserPollEntity>[].obs;

  Future<void> loadOtherUserProfile({required int userId}) async {
    try {
      isLoading.value = true;
      errorMessage.value = '';

      final userProfile = await getOtherUserProfileUsecase(userId: userId);
      profile.value = userProfile;

      final bool shouldHidePrivateContent =
          userProfile.isPrivate && !userProfile.isFollowing;

      if (shouldHidePrivateContent) {
        polls.clear();
        return;
      }

      final userPolls = await getOtherUserPollsUsecase(userId: userId);
      polls.assignAll(userPolls);
    } catch (e) {
      errorMessage.value = e.toString();
    } finally {
      isLoading.value = false;
    }
  }
}