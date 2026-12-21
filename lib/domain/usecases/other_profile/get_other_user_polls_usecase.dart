import '../../entities/other_profile/other_user_poll_entity.dart';
import '../../repositories/other_profile_repository.dart';

class GetOtherUserPollsUsecase {
  final OtherProfileRepository repository;

  GetOtherUserPollsUsecase(this.repository);

  Future<List<OtherUserPollEntity>> call({required int userId}) {
    return repository.getOtherUserPolls(userId: userId);
  }
}