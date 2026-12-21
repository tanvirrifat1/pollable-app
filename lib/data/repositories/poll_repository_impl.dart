import '../../domain/repositories/poll_repository.dart';
import '../models/poll/add_comment_request_model.dart';
import '../models/poll/comment_model.dart';
import '../models/poll/create_poll_option_request_model.dart';
import '../models/poll/create_poll_request_model.dart';
import '../models/poll/poll_insights_model.dart';
import '../models/poll/poll_model.dart';
import '../models/poll/poll_socket_event_model.dart';
import '../models/poll/report_poll_request_model.dart';
import '../models/poll/tag_user_model.dart';
import '../models/poll/topic_item_model.dart';
import '../models/poll/vote_poll_request_model.dart';
import '../providers/poll_provider.dart';
import '../providers/poll_rest_provider.dart';

class PollRepositoryImpl implements PollRepository {
  final PollProvider pollProvider;
  final PollRestProvider pollRestProvider;

  PollRepositoryImpl({
    required this.pollProvider,
    required this.pollRestProvider,
  });

  @override
  Future<void> connect({
    required void Function(PollSocketEventModel event) onEvent,
    required void Function(dynamic error) onError,
    required void Function() onDone,
  }) async {
    await pollProvider.connect(
      onData: (data) {
        try {
          final event = PollSocketEventModel.fromJson(data);
          onEvent(event);
        } catch (_) {}
      },
      onError: onError,
      onDone: onDone,
    );
  }

  @override
  void getFeed({
    required int limit,
    required int offset,
  }) {
    pollProvider.getFeed(
      limit: limit,
      offset: offset,
    );
  }

  @override
  Future<void> disconnect() async {
    await pollProvider.disconnect();
  }

  @override
  Future<String> votePoll({
    required int pollId,
    required int optionId,
    required bool isAnonymous,
  }) async {
    final response = await pollRestProvider.votePoll(
      pollId: pollId,
      request: VotePollRequestModel(
        optionId: optionId.toString(),
        isAnonymous: isAnonymous,
      ),
    );

    final body = response.body;

    if (body is Map<String, dynamic>) {
      if (response.isOk && body['success'] == true) {
        return (body['message'] ?? 'Vote added successfully').toString();
      }
      throw (body['message'] ?? 'Failed to vote').toString();
    }

    throw 'Invalid server response';
  }

  @override
  Future<String> reactPoll({
    required int pollId,
  }) async {
    final response = await pollRestProvider.reactPoll(pollId: pollId);
    final body = response.body;

    if (body is Map<String, dynamic>) {
      if (response.isOk && body['success'] == true) {
        return (body['message'] ?? 'Reaction updated').toString();
      }
      throw (body['message'] ?? 'Failed to react').toString();
    }

    throw 'Invalid server response';
  }

  @override
  Future<String> bookmarkPoll({
    required int pollId,
  }) async {
    final response = await pollRestProvider.bookmarkPoll(pollId: pollId);
    final body = response.body;

    if (body is Map<String, dynamic>) {
      if (response.isOk && body['success'] == true) {
        return (body['message'] ?? 'Bookmark updated').toString();
      }
      throw (body['message'] ?? 'Failed to bookmark').toString();
    }

    throw 'Invalid server response';
  }

  @override
  Future<List<CommentModel>> getComments({
    required int pollId,
  }) async {
    final response = await pollRestProvider.getComments(pollId: pollId);
    final body = response.body;

    if (body is Map<String, dynamic>) {
      if (response.isOk && body['success'] == true) {
        return (body['data'] as List? ?? [])
            .whereType<Map<String, dynamic>>()
            .map(CommentModel.fromJson)
            .toList();
      }
      throw (body['message'] ?? 'Failed to load comments').toString();
    }

    throw 'Invalid server response';
  }

  @override
  Future<CommentModel> addComment({
    required int pollId,
    required String content,
    int? parentCommentId,
    bool? isAnonymous,
  }) async {
    final response = await pollRestProvider.addComment(
      pollId: pollId,
      request: AddCommentRequestModel(
        content: content,
        parentCommentId: parentCommentId,
        isAnonymous: isAnonymous,
      ),
    );

    final body = response.body;

    if (body is Map<String, dynamic>) {
      if (response.isOk && body['success'] == true && body['data'] is Map<String, dynamic>) {
        return CommentModel.fromJson(body['data']);
      }
      throw (body['message'] ?? 'Failed to add comment').toString();
    }

    throw 'Invalid server response';
  }

  @override
  Future<String> reportPoll({
    required int pollId,
    required String reason,
  }) async {
    final response = await pollRestProvider.reportPoll(
      pollId: pollId,
      request: ReportPollRequestModel(reason: reason),
    );

    final body = response.body;

    if (body is Map<String, dynamic>) {
      if (response.isOk && body['success'] == true) {
        return (body['message'] ?? 'Poll reported successfully').toString();
      }
      throw (body['message'] ?? 'Failed to report poll').toString();
    }

    throw 'Invalid server response';
  }


  /// Create Poll

  @override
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
  }) async {
    print(image);
    final response = await pollRestProvider.createPoll(
      payload: {
        'title': title,
        'duration': duration,
        'allow_comment': allowComment,
        'privacy': privacy,
        'is_anonymous': isAnonymous,
        'is_draft': isDraft,
        'options': options,
        'topics': topics,
        'tags': tags,
        'tagged_people': taggedPeople,
        'image': image,
      },
    );

    final body = response.body;
    print(body);

    if (body is Map<String, dynamic>) {
      if (response.isOk &&
          body['success'] == true &&
          body['data'] is Map<String, dynamic>) {
        return PollModel.fromJson(body['data']);
      }
      throw (body['message'] ?? 'Failed to create poll').toString();
    }

    throw 'Invalid server response';
  }

  @override
  Future<List<TopicItemModel>> getPollTopics() async {
    final response = await pollRestProvider.getPollTopics();
    final body = response.body;

    if (body is Map<String, dynamic>) {
      if (response.isOk && body['success'] == true) {
        return (body['data'] as List? ?? [])
            .whereType<Map<String, dynamic>>()
            .map(TopicItemModel.fromJson)
            .toList();
      }
      throw (body['message'] ?? 'Failed to load topics').toString();
    }

    throw 'Invalid server response';
  }

  @override
  Future<List<TagUserModel>> searchUsers({
    required String search,
    int page = 1,
    int pageSize = 20,
  }) async {
    final response = await pollRestProvider.searchUsers(
      search: search,
      page: page,
      pageSize: pageSize,
    );

    final body = response.body;
    print(body);

    if (body is Map<String, dynamic>) {
      if (response.isOk && body['success'] == true) {
        final data = body['data'];
        if (data is Map<String, dynamic>) {
          return (data['users'] as List? ?? [])
              .whereType<Map<String, dynamic>>()
              .map(TagUserModel.fromJson)
              .toList();
        }
        return [];
      }
      throw (body['message'] ?? 'Failed to load users').toString();
    }

    throw 'Invalid server response';
  }

  @override
  Future<PollInsightsModel> getPollInsights({
    required int pollId,
  }) async {
    final response = await pollRestProvider.getPollInsights(pollId: pollId);
    final body = response.body;

    if (body is Map<String, dynamic>) {
      if (response.isOk && body['success'] == true) {
        return PollInsightsModel.fromJson(body);
      }
      throw (body['message'] ?? 'Failed to load poll insights').toString();
    }

    throw 'Invalid server response';
  }
}