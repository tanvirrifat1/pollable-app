import '../entities/social/following_entity.dart';

abstract class FollowingRepository {
  Future<List<FollowingEntity>> getFollowing({
    int page = 1,
    int? userId,
  });
}