class MyPollEntity {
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

  const MyPollEntity({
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
}