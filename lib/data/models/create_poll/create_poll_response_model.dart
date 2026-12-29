import '../../../domain/entities/create_poll/create_poll_entity.dart';

class CreatePollResponseModel extends CreatePollEntity {
  const CreatePollResponseModel({
    required super.id,
    required super.user,
    required super.title,
    required super.userInfo,
    required super.image,
    required super.imageFullUrl,
    required super.duration,
    required super.allowComment,
    required super.privacy,
    required super.endDate,
    required super.isAnonymous,
    required super.isDraft,
    required super.createdAt,
    required super.updatedAt,
    required super.options,
    required super.topics,
    required super.tags,
    required super.voteCount,
    required super.commentCount,
    required super.reactCount,
    required super.bookmarkCount,
    required super.myReaction,
    required super.pollType,
    required super.isMyPoll,
    required super.isBoosted,
  });

  factory CreatePollResponseModel.fromJson(Map<String, dynamic> json) {
    final data = (json['data'] as Map<String, dynamic>? ?? {});

    final userInfoJson = data['user_info'] as Map<String, dynamic>?;
    final myReactionJson = data['my_reaction'] as Map<String, dynamic>?;

    return CreatePollResponseModel(
      id: data['id'],
      user: data['user'],
      title: (data['title'] ?? '').toString(),
      userInfo: userInfoJson == null
          ? null
          : CreatePollUserInfoEntity(
        id: userInfoJson['id'],
        username: (userInfoJson['username'] ?? '').toString(),
        name: (userInfoJson['name'] ?? '').toString(),
        profileImage: userInfoJson['profile_image']?.toString(),
      ),
      image: data['image']?.toString(),
      imageFullUrl: data['image_full_url']?.toString(),
      duration: data['duration'] ?? 0,
      allowComment: data['allow_comment'] ?? false,
      privacy: (data['privacy'] ?? 'everyone').toString(),
      endDate: data['end_date']?.toString(),
      isAnonymous: data['is_anonymous'] ?? false,
      isDraft: data['is_draft'] ?? false,
      createdAt: data['created_at']?.toString(),
      updatedAt: data['updated_at']?.toString(),
      options: ((data['options'] as List?) ?? [])
          .whereType<Map<String, dynamic>>()
          .map(
            (e) => CreatePollOptionEntity(
          id: e['id'] ?? 0,
          title: (e['title'] ?? '').toString(),
          image: e['image']?.toString(),
          voteCount: e['vote_count'] ?? 0,
          // The server sends a decimal once a poll has votes.
          percentage: (e['percentage'] as num? ?? 0).toDouble(),
        ),
      )
          .toList(),
      topics: ((data['topics'] as List?) ?? [])
          .whereType<Map<String, dynamic>>()
          .map(
            (e) => CreatePollTopicItemEntity(
          id: e['id'] ?? 0,
          title: (e['title'] ?? '').toString(),
          image: e['image']?.toString(),
        ),
      )
          .toList(),
      tags: ((data['tags'] as List?) ?? [])
          .whereType<Map<String, dynamic>>()
          .map(
            (e) => CreatePollTagItemEntity(
          id: e['id'] ?? 0,
          title: (e['title'] ?? '').toString(),
        ),
      )
          .toList(),
      voteCount: data['vote_count'] ?? 0,
      commentCount: data['comment_count'] ?? 0,
      reactCount: data['react_count'] ?? 0,
      bookmarkCount: data['bookmark_count'] ?? 0,
      myReaction: myReactionJson == null
          ? null
          : CreatePollMyReactionEntity(
        isReacted: myReactionJson['is_reacted'] ?? false,
        isBookmarked: myReactionJson['is_bookmarked'] ?? false,
        isVoted: myReactionJson['is_voted'] ?? false,
        votedOptionId: myReactionJson['voted_option_id'] is int
            ? myReactionJson['voted_option_id']
            : null,
        votedIsAnonymous: myReactionJson['voted_is_anonymous'] ?? false,
      ),
      pollType: (data['poll_type'] ?? 'text_only').toString(),
      isMyPoll: data['is_my_poll'] ?? false,
      isBoosted: data['is_boosted'] ?? false,
    );
  }
}