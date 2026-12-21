abstract class SocialFollowRepository {
  Future<void> followUser({
    required int userId,
  });

  Future<void> unfollowUser({
    required int userId,
  });

  Future<bool> acceptFollowRequest({
    required int relationshipId,
  });
}