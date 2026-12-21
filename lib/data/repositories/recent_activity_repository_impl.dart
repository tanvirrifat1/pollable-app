import '../../domain/entities/social/recent_activity_entity.dart';
import '../../domain/repositories/recent_activity_repository.dart';
import '../models/social/recent_activity_model.dart';
import '../providers/recent_activity_provider.dart';

class RecentActivityRepositoryImpl implements RecentActivityRepository {
  final RecentActivityProvider provider;

  RecentActivityRepositoryImpl({
    required this.provider,
  });

  @override
  Future<List<RecentActivityEntity>> getRecentActivities({
    int page = 1,
  }) async {
    final response = await provider.getRecentActivities(page: page);
    final data = response['data'] as Map<String, dynamic>? ?? {};
    final activities = data['activities'] as List<dynamic>? ?? [];

    return RecentActivityModel.listFromJson(activities);
  }

  @override
  Future<void> deleteRecentActivity({
    required int activityId,
  }) {
    return provider.deleteRecentActivity(activityId: activityId);
  }
}