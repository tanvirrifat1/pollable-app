import '../../../domain/entities/create_poll/draft_poll_entity.dart';

class DraftPollResponseModel extends DraftPollEntity {
  const DraftPollResponseModel({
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
    required super.taggedPeople,
  });

  factory DraftPollResponseModel.fromJson(Map<String, dynamic> json) {
    return DraftPollResponseModel(
      id: _toInt(json['id']),
      user: _toInt(json['user']),
      title: (json['title'] ?? '').toString(),
      userInfo: DraftUserInfoModel.fromJson(
        (json['user_info'] as Map<String, dynamic>?) ?? <String, dynamic>{},
      ),
      image: json['image']?.toString(),
      imageFullUrl: json['image_full_url']?.toString(),
      duration: _toInt(json['duration']),
      allowComment: json['allow_comment'] == true,
      privacy: (json['privacy'] ?? '').toString(),
      endDate: json['end_date']?.toString(),
      isAnonymous: json['is_anonymous'] == true,
      isDraft: json['is_draft'] == true,
      createdAt: DateTime.tryParse((json['created_at'] ?? '').toString()),
      updatedAt: DateTime.tryParse((json['updated_at'] ?? '').toString()),
      options: ((json['options'] as List?) ?? [])
          .whereType<Map<String, dynamic>>()
          .map(DraftPollOptionModel.fromJson)
          .toList(),
      topics: ((json['topics'] as List?) ?? [])
          .whereType<Map<String, dynamic>>()
          .map(DraftPollTagModel.fromJson)
          .toList(),
      tags: ((json['tags'] as List?) ?? [])
          .whereType<Map<String, dynamic>>()
          .map(DraftPollTagModel.fromJson)
          .toList(),
      voteCount: _toInt(json['vote_count']),
      commentCount: _toInt(json['comment_count']),
      reactCount: _toInt(json['react_count']),
      bookmarkCount: _toInt(json['bookmark_count']),
      myReaction: DraftMyReactionModel.fromJson(
        (json['my_reaction'] as Map<String, dynamic>?) ?? <String, dynamic>{},
      ),
      pollType: (json['poll_type'] ?? '').toString(),
      isMyPoll: json['is_my_poll'] == true,
      isBoosted: json['is_boosted'] == true,
      taggedPeople: ((json['tagged_people'] as List?) ?? [])
          .whereType<Map<String, dynamic>>()
          .map(DraftPollTaggedPersonModel.fromJson)
          .toList(),
    );
  }

  static int _toInt(dynamic value) {
    if (value is int) return value;
    if (value is double) return value.toInt();
    if (value is String) return int.tryParse(value) ?? 0;
    return 0;
  }
}

class DraftUserInfoModel extends DraftUserInfoEntity {
  const DraftUserInfoModel({
    required super.id,
    required super.username,
    required super.name,
    required super.profileImage,
  });

  factory DraftUserInfoModel.fromJson(Map<String, dynamic> json) {
    return DraftUserInfoModel(
      id: DraftPollResponseModel._toInt(json['id']),
      username: (json['username'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      profileImage: (json['full_image'] ??
          json['profile_image'] ??
          json['image'] ??
          '')
          .toString(),
    );
  }
}

class DraftPollOptionModel extends DraftPollOptionEntity {
  const DraftPollOptionModel({
    required super.id,
    required super.title,
    required super.image,
    required super.voteCount,
    required super.percentage,
  });

  factory DraftPollOptionModel.fromJson(Map<String, dynamic> json) {
    return DraftPollOptionModel(
      id: DraftPollResponseModel._toInt(json['id']),
      title: (json['title'] ?? '').toString(),
      image: json['image']?.toString(),
      voteCount: DraftPollResponseModel._toInt(json['vote_count']),
      percentage: _toDouble(json['percentage']),
    );
  }

  static double _toDouble(dynamic value) {
    if (value is double) return value;
    if (value is int) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? 0;
    return 0;
  }
}

class DraftPollTagModel extends DraftPollTagEntity {
  const DraftPollTagModel({
    required super.id,
    required super.title,
    required super.image,
  });

  factory DraftPollTagModel.fromJson(Map<String, dynamic> json) {
    return DraftPollTagModel(
      id: DraftPollResponseModel._toInt(json['id']),
      title: (json['title'] ?? '').toString(),
      image: json['image']?.toString(),
    );
  }
}

class DraftMyReactionModel extends DraftMyReactionEntity {
  const DraftMyReactionModel({
    required super.isReacted,
    required super.isBookmarked,
    required super.isVoted,
    required super.votedOptionId,
    required super.votedIsAnonymous,
  });

  factory DraftMyReactionModel.fromJson(Map<String, dynamic> json) {
    return DraftMyReactionModel(
      isReacted: json['is_reacted'] == true,
      isBookmarked: json['is_bookmarked'] == true,
      isVoted: json['is_voted'] == true,
      votedOptionId: json['voted_option_id'],
      votedIsAnonymous: json['voted_is_anonymous'] == true,
    );
  }
}

class DraftPollTaggedPersonModel extends DraftPollTaggedPersonEntity {
  const DraftPollTaggedPersonModel({
    required super.id,
    required super.name,
    required super.username,
    required super.profileImage,
  });

  factory DraftPollTaggedPersonModel.fromJson(Map<String, dynamic> json) {
    final userInfo = json['user_info'] is Map<String, dynamic>
        ? json['user_info'] as Map<String, dynamic>
        : json;

    return DraftPollTaggedPersonModel(
      id: DraftPollResponseModel._toInt(
        userInfo['id'] ??
            json['user_id'] ??
            json['id'] ??
            json['user'],
      ),
      name: (userInfo['name'] ?? json['name'] ?? '').toString(),
      username: (userInfo['username'] ?? json['username'] ?? '').toString(),
      profileImage: (userInfo['full_image'] ??
          userInfo['profile_image'] ??
          userInfo['image'] ??
          json['full_image'] ??
          json['profile_image'] ??
          json['image'] ??
          '')
          .toString(),
    );
  }
}