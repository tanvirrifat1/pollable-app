import 'package:get/get_rx/src/rx_types/rx_types.dart';
import 'package:get/get_state_manager/src/simple/get_controllers.dart';

import '../../../domain/usecases/polls/get_saved_polls_usecase.dart';
import '../../home/home.dart';

class SavedPollsController extends GetxController {
  final GetSavedPollsUsecase useCase;

  SavedPollsController({required this.useCase});

  RxBool isLoading = false.obs;
  RxList<PollFeedItem> polls = <PollFeedItem>[].obs;
  RxString error = ''.obs;

  @override
  void onInit() {
    fetchSavedPolls();
    super.onInit();
  }

  Future<void> fetchSavedPolls() async {
    try {
      isLoading.value = true;

      final result = await useCase();

      polls.value = result.map((e) => _mapPoll(e)).toList();

    } catch (e) {
      error.value = e.toString();
    } finally {
      isLoading.value = false;
    }
  }

  // 🔥 SAME mapping logic from HomeScreen
  PollFeedItem _mapPoll(Map<String, dynamic> json) {
    final options = (json['options'] as List?) ?? [];
    final myReaction = json['my_reaction'] ?? {};

    return PollFeedItem(
      id: json['id'],
      allowComment: json['allow_comment'] == true,
      pollType: _mapType(json),
      userName: json['user_info']?['name'] ?? '',
      timeAgo: _timeAgo(DateTime.tryParse(json['created_at'] ?? '')),
      question: json['title'] ?? '',
      hashtag: '',
      headerImageUrl: json['image_full_url'],
      profileImageUrl: json['user_info']?['profile_image'],
      options: options.map<PollOption>((opt) {
        return PollOption(
          id: opt['id'],
          title: opt['title'],
          imageUrl: opt['image'],
          votes: opt['vote_count'] ?? 0,
          isChosen: myReaction['voted_option_id'] == opt['id'],
        );
      }).toList(),
      isAnonymous: json['is_anonymous'] == true,
      likes: json['react_count'] ?? 0,
      comments: json['comment_count'] ?? 0,
      isVoted: myReaction['is_voted'] == true,
      isReacted: myReaction['is_reacted'] == true,
      isBookmarked: true,
      userId: json['user'],
      userHandle: "@${json['user_info']?['username'] ?? ''}",
    );
  }

  PollType _mapType(Map<String, dynamic> json) {
    final type = json['poll_type'];

    if (type == "text_only") return PollType.text;
    if (type == "multiple_images") return PollType.image;
    if (type == "single_image") return PollType.imageText;

    return PollType.text;
  }

  String _timeAgo(DateTime? dateTime) {
    if (dateTime == null) return '';

    final diff = DateTime.now().difference(dateTime);

    if (diff.inMinutes < 60) return "${diff.inMinutes}m Ago";
    if (diff.inHours < 24) return "${diff.inHours}h Ago";
    return "${diff.inDays}d Ago";
  }
}