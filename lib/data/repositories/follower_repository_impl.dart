import '../../domain/entities/social/follower_entity.dart';
import '../../domain/repositories/follower_repository.dart';
import '../models/social/follower_model.dart';
import '../providers/follower_provider.dart';

class FollowerRepositoryImpl implements FollowerRepository {
  final FollowerProvider provider;

  FollowerRepositoryImpl({
    required this.provider,
  });

  @override
  Future<List<FollowerEntity>> getFollowers({
    int page = 1,
    int? userId,
  }) async {
    final response = await provider.getFollowers(
      page: page,
      userId: userId,
    );
    final data = response['data'] as Map<String, dynamic>? ?? {};
    final followers = data['followers'] as List<dynamic>? ?? [];

    return FollowerModel.listFromJson(followers);
  }
}