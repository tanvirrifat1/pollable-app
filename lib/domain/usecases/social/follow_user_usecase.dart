import '../../repositories/social_follow_repository.dart';

class FollowUserUseCase {
  final SocialFollowRepository repository;

  FollowUserUseCase({
    required this.repository,
  });

  Future<void> call({
    required int userId,
  }) {
    return repository.followUser(userId: userId);
  }
}