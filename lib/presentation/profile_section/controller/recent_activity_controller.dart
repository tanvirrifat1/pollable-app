import 'package:get/get.dart';

import '../../../domain/entities/social/recent_activity_entity.dart';
import '../../../domain/usecases/social/delete_recent_activity_usecase.dart';
import '../../../domain/usecases/social/get_recent_activities_usecase.dart';

class RecentActivityController extends GetxController {
  final GetRecentActivitiesUseCase getRecentActivitiesUseCase;
  final DeleteRecentActivityUseCase deleteRecentActivityUseCase;

  RecentActivityController({
    required this.getRecentActivitiesUseCase,
    required this.deleteRecentActivityUseCase,
  });

  final RxBool isLoading = false.obs;
  final RxBool isDeleting = false.obs;
  final RxString errorMessage = ''.obs;
  final RxList<RecentActivityEntity> activities = <RecentActivityEntity>[].obs;
  // Pagination: the backend returns 20 per page.
  static const int _pageSize = 20;
  int _page = 1;
  final RxBool hasMore = true.obs;
  final RxBool isLoadingMore = false.obs;

  @override
  void onInit() {
    super.onInit();
    fetchRecentActivities();
  }

  Future<void> fetchRecentActivities() async {
    try {
      isLoading.value = true;
      errorMessage.value = '';
      activities.clear();

      _page = 1;
      final result = await getRecentActivitiesUseCase(page: 1);
      activities.assignAll(result);
      hasMore.value = result.length >= _pageSize;
    } catch (e) {
      errorMessage.value = e.toString();
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> deleteActivity({
    required int activityId,
  }) async {
    try {
      isDeleting.value = true;
      errorMessage.value = '';

      await deleteRecentActivityUseCase(activityId: activityId);

      activities.removeWhere((item) => item.id == activityId);
      activities.refresh();

      await fetchRecentActivities();
    } catch (e) {
      errorMessage.value = e.toString();
      rethrow;
    } finally {
      isDeleting.value = false;
    }
  }

  /// Loads the next page; the screen calls it near the end of the list.
  Future<void> loadMore() async {
    if (isLoading.value || isLoadingMore.value || !hasMore.value) return;
    isLoadingMore.value = true;
    try {
      final result = await getRecentActivitiesUseCase(page: _page + 1);
      final known = activities.map((e) => e.id).toSet();
      final fresh = result.where((e) => !known.contains(e.id)).toList();
      activities.addAll(fresh);
      _page++;
      hasMore.value = result.length >= _pageSize && fresh.isNotEmpty;
    } catch (_) {
      hasMore.value = false;
    } finally {
      isLoadingMore.value = false;
    }
  }
}
