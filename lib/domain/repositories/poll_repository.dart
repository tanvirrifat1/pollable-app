import '../../data/models/poll/comment_model.dart';
import '../../data/models/poll/poll_insights_model.dart';
import '../../data/models/poll/poll_model.dart';
import '../../data/models/poll/poll_socket_event_model.dart';
import '../../data/models/poll/tag_user_model.dart';
import '../../data/models/poll/topic_item_model.dart';

abstract class PollRepository {
  Future<void> connect({
    required void Function(PollSocketEventModel event) onEvent,
    required void Function(dynamic error) onError,
    required void Function() onDone,
  });

  void getFeed({
    required int limit,
    required int offset,
  });

  Future<void> disconnect();

  Future<String> votePoll({
    required int pollId,
    required int optionId,
    required bool isAnonymous,
  });

  Future<String> reactPoll({
    required int pollId,
  });

  Future<String> bookmarkPoll({
    required int pollId,
  });

  Future<List<CommentModel>> getComments({
    required int pollId,
  });

  Future<CommentModel> addComment({
    required int pollId,
    required String content,
    int? parentCommentId,
    bool? isAnonymous,
  });

  Future<String> reportPoll({
    required int pollId,
    required String reason,
  });


  /// Create Poll

  Future<PollModel> createPoll({
    required String title,
    required int duration,
    required bool allowComment,
    required String privacy,
    required bool isAnonymous,
    required bool isDraft,
    required List<Map<String, dynamic>> options,
    required List<int> topics,
    required List<String> tags,
    required List<int> taggedPeople,
    String? image,
  });

  Future<List<TopicItemModel>> getPollTopics();

  Future<List<TagUserModel>> searchUsers({
    required String search,
    int page,
    int pageSize,
  });

  Future<PollInsightsModel> getPollInsights({
    required int pollId,
  });
}