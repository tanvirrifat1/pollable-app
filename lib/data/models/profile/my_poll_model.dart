class MyPollModel {
  final int id;
  final int user;
  final String title;
  final Map<String, dynamic> userInfo;
  final String? image;
  final String? imageFullUrl;
  final int duration;
  final bool allowComment;
  final String privacy;
  final String? endDate;
  final bool isAnonymous;
  final bool isDraft;
  final String createdAt;
  final String updatedAt;
  final List<Map<String, dynamic>> options;
  final List<Map<String, dynamic>> topics;
  final List<Map<String, dynamic>> tags;
  final List<Map<String, dynamic>> taggedPeople;
  final int voteCount;
  final int commentCount;
  final int reactCount;
  final int bookmarkCount;
  final Map<String, dynamic> myReaction;
  final String pollType;
  final bool isMyPoll;
  final bool isBoosted;

  const MyPollModel({
    required this.id,
    required this.user,
    required this.title,
    required this.userInfo,
    required this.image,
    required this.imageFullUrl,
    required this.duration,
    required this.allowComment,
    required this.privacy,
    required this.endDate,
    required this.isAnonymous,
    required this.isDraft,
    required this.createdAt,
    required this.updatedAt,
    required this.options,
    required this.topics,
    required this.tags,
    required this.taggedPeople,
    required this.voteCount,
    required this.commentCount,
    required this.reactCount,
    required this.bookmarkCount,
    required this.myReaction,
    required this.pollType,
    required this.isMyPoll,
    required this.isBoosted,
  });

  factory MyPollModel.fromJson(Map<String, dynamic> json) {
    return MyPollModel(
      id: _toInt(json['id']),
      user: _toInt(json['user']),
      title: (json['title'] ?? '').toString(),
      userInfo: (json['user_info'] as Map<String, dynamic>?) ?? <String, dynamic>{},
      image: json['image']?.toString(),
      imageFullUrl: json['image_full_url']?.toString(),
      duration: _toInt(json['duration']),
      allowComment: json['allow_comment'] == true,
      privacy: (json['privacy'] ?? '').toString(),
      endDate: json['end_date']?.toString(),
      isAnonymous: json['is_anonymous'] == true,
      isDraft: json['is_draft'] == true,
      createdAt: (json['created_at'] ?? '').toString(),
      updatedAt: (json['updated_at'] ?? '').toString(),
      options: ((json['options'] as List?) ?? [])
          .whereType<Map<String, dynamic>>()
          .toList(),
      topics: ((json['topics'] as List?) ?? [])
          .whereType<Map<String, dynamic>>()
          .toList(),
      tags: ((json['tags'] as List?) ?? [])
          .whereType<Map<String, dynamic>>()
          .toList(),
      taggedPeople: ((json['tagged_people'] as List?) ?? [])
          .whereType<Map<String, dynamic>>()
          .toList(),
      voteCount: _toInt(json['vote_count']),
      commentCount: _toInt(json['comment_count']),
      reactCount: _toInt(json['react_count']),
      bookmarkCount: _toInt(json['bookmark_count']),
      myReaction: (json['my_reaction'] as Map<String, dynamic>?) ?? <String, dynamic>{},
      pollType: (json['poll_type'] ?? '').toString(),
      isMyPoll: json['is_my_poll'] == true,
      isBoosted: json['is_boosted'] == true,
    );
  }

  static int _toInt(dynamic value) {
    if (value is int) return value;
    if (value is double) return value.toInt();
    if (value is String) return int.tryParse(value) ?? 0;
    return 0;
  }
}