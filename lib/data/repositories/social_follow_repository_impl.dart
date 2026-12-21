import '../../domain/repositories/social_follow_repository.dart';
import '../providers/social_follow_provider.dart';

class SocialFollowRepositoryImpl implements SocialFollowRepository {
  final SocialFollowProvider provider;

  SocialFollowRepositoryImpl({
    required this.provider,
  });

  @override
  Future<void> followUser({
    required int userId,
  }) {
    return provider.followUser(userId: userId);
  }

  @override
  Future<void> unfollowUser({
    required int userId,
  }) {
    return provider.unfollowUser(userId: userId);
  }

  @override
  Future<bool> acceptFollowRequest({
    required int relationshipId,
  }) {
    return provider.acceptFollowRequest(
      relationshipId: relationshipId,
    );
  }
}