import '../../entities/social/follower_entity.dart';
import '../../repositories/follower_repository.dart';

class GetFollowersUseCase {
  final FollowerRepository repository;

  GetFollowersUseCase({
    required this.repository,
  });

  Future<List<FollowerEntity>> call({
    int page = 1,
    int? userId,
  }) {
    return repository.getFollowers(
      page: page,
      userId: userId,
    );
  }
}