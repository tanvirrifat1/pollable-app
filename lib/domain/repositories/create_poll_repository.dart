import '../entities/create_poll/create_poll_entity.dart';
import '../entities/create_poll/draft_poll_entity.dart';
import '../entities/create_poll/poll_insights_entity.dart';
import '../entities/create_poll/poll_topic_entity.dart';
import '../entities/create_poll/shared_poll_details_entity.dart';
import '../entities/create_poll/tag_user_entity.dart';

abstract class CreatePollRepository {
  Future<List<PollTopicEntity>> getTopics();

  Future<List<TagUserEntity>> getUsers({
    required String search,
    int page = 1,
    int pageSize = 20,
  });

  Future<PollInsightsEntity> getPollInsights({
    required int pollId,
  });

  Future<CreatePollEntity> createPoll({
    required String title,
    required int duration,
    required bool allowComment,
    required String privacy,
    required bool isAnonymous,
    required bool isDraft,
    required List<Map<String, dynamic>> options,
    required List<int> topics,
    required List<String> tags,
    String? image,
  });

  Future<bool> createTag({
    required int pollId,
    List<int>? userIds,
  });

  Future<SharedPollDetailsEntity> getSharedPollDetails({
    required int pollId,
  });

  Future<List<DraftPollEntity>> getMyDrafts({
    int limit = 20,
    int offset = 0,
  });

  Future<CreatePollEntity> updatePoll({
    required int pollId,
    required String title,
    required int duration,
    required bool allowComment,
    required String privacy,
    required bool isAnonymous,
    required bool isDraft,
    required List<Map<String, dynamic>> options,
    required List<int> topics,
    required List<String> tags,
    List<int>? taggedPeople,
    String? image,
  });

  Future<bool> publishDraft({
    required int pollId,
  });

  Future<bool> deletePoll({
    required int pollId,
  });

  Future<void> disconnectDraftSocket();
}