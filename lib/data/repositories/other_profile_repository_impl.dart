import '../../domain/entities/other_profile/other_user_poll_entity.dart';
import '../../domain/entities/other_profile/other_user_profile_entity.dart';
import '../../domain/repositories/other_profile_repository.dart';
import '../models/other_profile/other_user_poll_model.dart';
import '../models/other_profile/other_user_profile_model.dart';
import '../providers/other_profile_provider.dart';

class OtherProfileRepositoryImpl implements OtherProfileRepository {
  final OtherProfileProvider provider;

  OtherProfileRepositoryImpl({required this.provider});

  @override
  Future<OtherUserProfileEntity> getOtherUserProfile({required int userId}) async {
    final response = await provider.getOtherUserProfile(userId: userId);
    return OtherUserProfileModel.fromJson(response);
  }

  @override
  Future<List<OtherUserPollEntity>> getOtherUserPolls({required int userId}) async {
    final response = await provider.getOtherUserPolls(userId: userId);
    return OtherUserPollModel.listFromJson(response);
  }
}