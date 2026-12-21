import '../entities/other_profile/other_user_poll_entity.dart';
import '../entities/other_profile/other_user_profile_entity.dart';

abstract class OtherProfileRepository {
  Future<OtherUserProfileEntity> getOtherUserProfile({required int userId});
  Future<List<OtherUserPollEntity>> getOtherUserPolls({required int userId});
}