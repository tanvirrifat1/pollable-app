import '../../repositories/social_follow_repository.dart';

class AcceptFollowRequestUseCase {
  final SocialFollowRepository repository;

  AcceptFollowRequestUseCase({
    required this.repository,
  });

  Future<bool> call({
    required int relationshipId,
  }) {
    return repository.acceptFollowRequest(
      relationshipId: relationshipId,
    );
  }
}