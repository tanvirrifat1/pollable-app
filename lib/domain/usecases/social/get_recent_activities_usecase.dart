import '../../entities/social/recent_activity_entity.dart';
import '../../repositories/recent_activity_repository.dart';

class GetRecentActivitiesUseCase {
  final RecentActivityRepository repository;

  GetRecentActivitiesUseCase({
    required this.repository,
  });

  Future<List<RecentActivityEntity>> call({
    int page = 1,
  }) {
    return repository.getRecentActivities(page: page);
  }
}