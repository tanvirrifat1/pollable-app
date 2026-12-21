import '../../repositories/social_follow_repository.dart';

class UnfollowUserUseCase {
  final SocialFollowRepository repository;

  UnfollowUserUseCase({
    required this.repository,
  });

  Future<void> call({
    required int userId,
  }) {
    return repository.unfollowUser(userId: userId);
  }
}