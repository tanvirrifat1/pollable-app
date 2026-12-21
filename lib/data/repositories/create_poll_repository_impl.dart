import '../../config/api_constants.dart';
import '../../domain/entities/create_poll/create_poll_entity.dart';
import '../../domain/entities/create_poll/draft_poll_entity.dart';
import '../../domain/entities/create_poll/poll_insights_entity.dart';
import '../../domain/entities/create_poll/poll_topic_entity.dart';
import '../../domain/entities/create_poll/shared_poll_details_entity.dart';
import '../../domain/entities/create_poll/tag_user_entity.dart';
import '../../domain/repositories/create_poll_repository.dart';
import '../models/create_poll/create_poll_response_model.dart';
import '../models/create_poll/poll_insights_response_model.dart';
import '../models/create_poll/poll_topic_model.dart';
import '../models/create_poll/shared_poll_details_response_model.dart';
import '../models/create_poll/tag_user_model.dart';
import '../providers/create_poll_provider.dart';

class CreatePollRepositoryImpl implements CreatePollRepository {
  final CreatePollProvider provider;

  CreatePollRepositoryImpl({
    required this.provider,
  });

  @override
  Future<List<PollTopicEntity>> getTopics() async {
    final response = await provider.getTopics();
    final List data = (response['data'] as List?) ?? [];
    return data
        .whereType<Map<String, dynamic>>()
        .map(PollTopicModel.fromJson)
        .toList();
  }

  @override
  Future<List<TagUserEntity>> getUsers({
    required String search,
    int page = 1,
    int pageSize = 20,
  }) async {
    final response = await provider.getUsers(
      search: search,
      page: page,
      pageSize: pageSize,
    );

    final List users = (response['data']?['users'] as List?) ?? [];
    return users
        .whereType<Map<String, dynamic>>()
        .map(TagUserModel.fromJson)
        .toList();
  }

  @override
  Future<PollInsightsEntity> getPollInsights({
    required int pollId,
  }) async {
    final response = await provider.getPollInsights(pollId: pollId);
    return PollInsightsResponseModel.fromJson(response);
  }

  @override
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
  }) async {
    final response = await provider.createPoll(
      title: title,
      duration: duration,
      allowComment: allowComment,
      privacy: privacy,
      isAnonymous: isAnonymous,
      isDraft: isDraft,
      options: options,
      topics: topics,
      tags: tags,
      image: image,
    );

    return CreatePollResponseModel.fromJson(response);
  }

  @override
  Future<bool> createTag({
    required int pollId,
    List<int>? userIds,
  }) async {
    final response = await provider.createTag(
      pollId: pollId,
      userIds: userIds,
    );

    return response;
  }



  @override
  Future<SharedPollDetailsEntity> getSharedPollDetails({
    required int pollId,
  }) async {
    final response = await provider.getSharedPollDetails(pollId: pollId);
    return SharedPollDetailsResponseModel.fromJson(response);
  }




  @override
  Future<List<DraftPollEntity>> getMyDrafts({
    int limit = 20,
    int offset = 0,
  }) {
    return provider.getMyDrafts(
      limit: limit,
      offset: offset,
    );
  }



  @override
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
  }) async {
    final response = await provider.updatePoll(
      pollId: pollId,
      title: title,
      duration: duration,
      allowComment: allowComment,
      privacy: privacy,
      isAnonymous: isAnonymous,
      isDraft: isDraft,
      options: options,
      topics: topics,
      tags: tags,
      taggedPeople: taggedPeople,
      image: image,
    );

    return CreatePollResponseModel.fromJson(response);
  }



  @override
  Future<bool> publishDraft({
    required int pollId,
  }) {
    return provider.publishDraft(pollId: pollId);
  }

  @override
  Future<bool> deletePoll({
    required int pollId,
  }) {
    return provider.deletePoll(
      pollId: pollId,
    );
  }



  @override
  Future<void> disconnectDraftSocket() {
    return provider.disconnectDraftSocket();
  }
}