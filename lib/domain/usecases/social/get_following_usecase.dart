import '../../entities/social/following_entity.dart';
import '../../repositories/following_repository.dart';

class GetFollowingUseCase {
  final FollowingRepository repository;

  GetFollowingUseCase({
    required this.repository,
  });

  Future<List<FollowingEntity>> call({
    int page = 1,
    int? userId,
  }) {
    return repository.getFollowing(
      page: page,
      userId: userId,
    );
  }
}