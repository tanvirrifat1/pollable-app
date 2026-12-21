import '../../entities/other_profile/other_user_profile_entity.dart';
import '../../repositories/other_profile_repository.dart';

class GetOtherUserProfileUsecase {
  final OtherProfileRepository repository;

  GetOtherUserProfileUsecase(this.repository);

  Future<OtherUserProfileEntity> call({required int userId}) {
    return repository.getOtherUserProfile(userId: userId);
  }
}