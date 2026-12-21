import '../entities/social/follower_entity.dart';

abstract class FollowerRepository {
  Future<List<FollowerEntity>> getFollowers({
    int page = 1,
    int? userId,
  });
}