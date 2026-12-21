import '../../repositories/recent_activity_repository.dart';

class DeleteRecentActivityUseCase {
  final RecentActivityRepository repository;

  DeleteRecentActivityUseCase({
    required this.repository,
  });

  Future<void> call({
    required int activityId,
  }) {
    return repository.deleteRecentActivity(activityId: activityId);
  }
}