import 'package:get/get.dart';

import '../../../domain/entities/social/follower_entity.dart';
import '../../../domain/usecases/social/get_followers_usecase.dart';

class FollowersController extends GetxController {
  final GetFollowersUseCase getFollowersUseCase;

  FollowersController({
    required this.getFollowersUseCase,
  });

  final RxBool isLoading = false.obs;
  final RxString errorMessage = ''.obs;
  final RxList<FollowerEntity> followers = <FollowerEntity>[].obs;
  // Pagination: the backend returns 10 per page.
  static const int _pageSize = 10;
  int _page = 1;
  int? _userId;
  final RxBool hasMore = true.obs;
  final RxBool isLoadingMore = false.obs;

  Future<void> fetchFollowers({
    int? userId,
  }) async {
    try {
      isLoading.value = true;
      errorMessage.value = '';
      followers.clear();

      _page = 1;
      _userId = userId;
      final result = await getFollowersUseCase(
        page: 1,
        userId: userId,
      );
      followers.assignAll(result);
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
      final result = await getFollowersUseCase(page: _page + 1, userId: _userId);
      final known = followers.map((e) => e.id).toSet();
      final fresh = result.where((e) => !known.contains(e.id)).toList();
      followers.addAll(fresh);
      _page++;
      hasMore.value = result.length >= _pageSize && fresh.isNotEmpty;
    } catch (_) {
      hasMore.value = false;
    } finally {
      isLoadingMore.value = false;
    }
  }
}
