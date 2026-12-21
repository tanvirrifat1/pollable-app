import 'package:get/get.dart';

import '../../../domain/entities/social/following_entity.dart';
import '../../../domain/usecases/social/get_following_usecase.dart';

class FollowingController extends GetxController {
  final GetFollowingUseCase getFollowingUseCase;

  FollowingController({
    required this.getFollowingUseCase,
  });

  final RxBool isLoading = false.obs;
  final RxString errorMessage = ''.obs;
  final RxList<FollowingEntity> following = <FollowingEntity>[].obs;
  // Pagination: the backend returns 10 per page.
  static const int _pageSize = 10;
  int _page = 1;
  int? _userId;
  final RxBool hasMore = true.obs;
  final RxBool isLoadingMore = false.obs;

  Future<void> fetchFollowing({
    int? userId,
  }) async {
    try {
      isLoading.value = true;
      errorMessage.value = '';
      following.clear();

      _page = 1;
      _userId = userId;
      final result = await getFollowingUseCase(
        page: 1,
        userId: userId,
      );
      following.assignAll(result);
      hasMore.value = result.length >= _pageSize;
    } catch (e) {
      errorMessage.value = e.toString();
    } finally {
      isLoading.value = false;
    }
  }

  /// Loads the next page; the screen calls it near the end of the list.
  Future<void> loadMore() async {
    if (isLoading.value || isLoadingMore.value || !hasMore.value) return;
    isLoadingMore.value = true;
    try {
      final result = await getFollowingUseCase(page: _page + 1, userId: _userId);
      final known = following.map((e) => e.id).toSet();
      final fresh = result.where((e) => !known.contains(e.id)).toList();
      following.addAll(fresh);
      _page++;
      hasMore.value = result.length >= _pageSize && fresh.isNotEmpty;
    } catch (_) {
      hasMore.value = false;
    } finally {
      isLoadingMore.value = false;
    }
  }
}
