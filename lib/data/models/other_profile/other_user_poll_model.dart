import '../../../domain/entities/other_profile/other_user_poll_entity.dart';

int _parseInt(dynamic value) {
  if (value is int) return value;
  if (value is double) return value.toInt();
  if (value is String) return int.tryParse(value) ?? 0;
  return 0;
}

double _parseDouble(dynamic value) {
  if (value is double) return value;
  if (value is int) return value.toDouble();
  if (value is String) return double.tryParse(value) ?? 0.0;
  return 0.0;
}

int? _parseNullableInt(dynamic value) {
  if (value is int) return value;
  if (value is double) return value.toInt();
  if (value is String) return int.tryParse(value);
  return null;
}

class OtherUserPollOptionModel extends OtherUserPollOptionEntity {
  const OtherUserPollOptionModel({
    required super.id,
    required super.title,
    required super.image,
    required super.voteCount,
    required super.percentage,
  });

  factory OtherUserPollOptionModel.fromJson(Map<String, dynamic> json) {
    return OtherUserPollOptionModel(
      id: _parseInt(json['id']),
      title: (json['title'] ?? '').toString(),
      image: (json['image'] ?? '').toString(),
      voteCount: _parseInt(json['vote_count']),
      percentage: _parseDouble(json['percentage']),
    );
  }
}

class OtherUserPollTopicModel extends OtherUserPollTopicEntity {
  const OtherUserPollTopicModel({
    required super.id,
    required super.title,
    required super.image,
  });

  factory OtherUserPollTopicModel.fromJson(Map<String, dynamic> json) {
    return OtherUserPollTopicModel(
      id: _parseInt(json['id']),
      title: (json['title'] ?? '').toString(),
      image: (json['image'] ?? '').toString(),
    );
  }
}

class OtherUserPollTagModel extends OtherUserPollTagEntity {
  const OtherUserPollTagModel({
    required super.id,
    required super.title,
  });

  factory OtherUserPollTagModel.fromJson(Map<String, dynamic> json) {
    return OtherUserPollTagModel(
      id: _parseInt(json['id']),
      title: (json['title'] ?? '').toString(),
    );
  }
}

class OtherUserPollReactionModel extends OtherUserPollReactionEntity {
  const OtherUserPollReactionModel({
    required super.isReacted,
    required super.isBookmarked,
    required super.isVoted,
    required super.votedOptionId,
    required super.votedIsAnonymous,
  });

  factory OtherUserPollReactionModel.fromJson(Map<String, dynamic> json) {
    return OtherUserPollReactionModel(
      isReacted: json['is_reacted'] == true,
      isBookmarked: json['is_bookmarked'] == true,
      isVoted: json['is_voted'] == true,
      votedOptionId: _parseNullableInt(json['voted_option_id']),
      votedIsAnonymous: json['voted_is_anonymous'] == true,
    );
  }
}

class OtherUserPollModel extends OtherUserPollEntity {
  const OtherUserPollModel({
    required super.id,
    required super.userId,
    required super.userName,
    required super.userProfileImage,
    required super.title,
    required super.image,
    required super.imageFullUrl,
    required super.createdAt,
    required super.voteCount,
    required super.commentCount,
    required super.reactCount,
    required super.pollType,
    required super.allowComment,
    required super.options,
    required super.topics,
    required super.tags,
    required super.myReaction,
  });

  factory OtherUserPollModel.fromJson(Map<String, dynamic> json) {
    return OtherUserPollModel(
      id: _parseInt(json['id']),
      userId: _parseInt(json['user']),
      userName: (json['user_info']['name'] ?? '').toString(),
      userProfileImage: (json['user_info']['profile_image'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      image: (json['image'] ?? '').toString(),
      imageFullUrl: (json['image_full_url'] ?? '').toString(),
      createdAt: (json['created_at'] ?? '').toString(),
      voteCount: _parseInt(json['vote_count']),
      commentCount: _parseInt(json['comment_count']),
      reactCount: _parseInt(json['react_count']),
      pollType: (json['poll_type'] ?? '').toString(),
      allowComment: json['allow_comment'] == true,
      options: ((json['options'] ?? []) as List)
          .whereType<Map<String, dynamic>>()
          .map((e) => OtherUserPollOptionModel.fromJson(e))
          .toList(),
      topics: ((json['topics'] ?? []) as List)
          .whereType<Map<String, dynamic>>()
          .map((e) => OtherUserPollTopicModel.fromJson(e))
          .toList(),
      tags: ((json['tags'] ?? []) as List)
          .whereType<Map<String, dynamic>>()
          .map((e) => OtherUserPollTagModel.fromJson(e))
          .toList(),
      myReaction: OtherUserPollReactionModel.fromJson(
        json['my_reaction'] as Map<String, dynamic>? ?? {},
      ),
    );
  }

  static List<OtherUserPollModel> listFromJson(Map<String, dynamic> json) {
    final dynamic rawData = json['data'];

    if (rawData is List) {
      return rawData
          .whereType<Map<String, dynamic>>()
          .map((e) => OtherUserPollModel.fromJson(e))
          .toList();
    }

    return [];
  }
}