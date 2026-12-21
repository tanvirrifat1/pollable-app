import '../entities/social/recent_activity_entity.dart';

abstract class RecentActivityRepository {
  Future<List<RecentActivityEntity>> getRecentActivities({
    int page = 1,
  });

  Future<void> deleteRecentActivity({
    required int activityId,
  });
}