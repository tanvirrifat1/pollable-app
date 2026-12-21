import '../../domain/entities/social/following_entity.dart';
import '../../domain/repositories/following_repository.dart';
import '../models/social/following_model.dart';
import '../providers/following_provider.dart';

class FollowingRepositoryImpl implements FollowingRepository {
  final FollowingProvider provider;

  FollowingRepositoryImpl({
    required this.provider,
  });

  @override
  Future<List<FollowingEntity>> getFollowing({
    int page = 1,
    int? userId,
  }) async {
    final response = await provider.getFollowing(
      page: page,
      userId: userId,
    );
    final data = response['data'] as Map<String, dynamic>? ?? {};
    final following = data['following'] as List<dynamic>? ?? [];

    return FollowingModel.listFromJson(following);
  }
}