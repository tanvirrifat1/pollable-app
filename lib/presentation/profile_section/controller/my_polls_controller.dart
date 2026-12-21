import 'package:get/get.dart';

import '../../../domain/entities/profile/my_poll_entity.dart';
import '../../../domain/usecases/get_my_polls_usecase.dart';

enum MyPollFilter {
  recent,
  onlyMe,
  everyone,
}

class MyPollsController extends GetxController {
  final GetMyPollsUseCase getMyPollsUseCase;

  MyPollsController({
    required this.getMyPollsUseCase,
  });

  final RxBool isLoading = false.obs;
  final RxString errorMessage = ''.obs;
  final RxList<MyPollEntity> polls = <MyPollEntity>[].obs;
  final Rx<MyPollFilter> selectedFilter = MyPollFilter.recent.obs;

  @override
  void onInit() {
    super.onInit();
    fetchMyPolls();
  }

  Future<void> fetchMyPolls() async {
    try {
      isLoading.value = true;
      errorMessage.value = '';

      final result = await getMyPollsUseCase();
      polls.assignAll(result);
    } catch (e) {
      errorMessage.value = e.toString();
    } finally {
      isLoading.value = false;
    }
  }

  void setFilter(MyPollFilter filter) {
    selectedFilter.value = filter;
  }

  List<MyPollEntity> get filteredPolls {
    final items = [...polls];

    switch (selectedFilter.value) {
      case MyPollFilter.onlyMe:
        return items.where((e) => e.privacy == 'only_me').toList();
      case MyPollFilter.everyone:
        return items.where((e) => e.privacy == 'everyone').toList();
      case MyPollFilter.recent:
        items.sort(
              (a, b) => DateTime.tryParse(b.createdAt)
              ?.compareTo(DateTime.tryParse(a.createdAt) ?? DateTime(1970)) ??
              0,
        );
        return items;
    }
  }
}