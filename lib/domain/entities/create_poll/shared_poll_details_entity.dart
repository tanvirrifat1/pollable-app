class SharedPollDetailsEntity {
  final int id;
  final String title;
  final String userName;
  final String? profileImage;
  final String? image;
  final String? imageFullUrl;
  final int duration;
  final bool allowComment;
  final String privacy;
  final String? endDate;
  final bool isAnonymous;
  final bool isDraft;
  final DateTime? createdAt;
  final List<SharedPollOptionEntity> options;
  final int voteCount;
  final int commentCount;
  final int reactCount;
  final int bookmarkCount;
  final SharedPollMyReactionEntity myReaction;
  final String pollType;
  final bool isMyPoll;
  final bool isBoosted;
  final List<String> tags;

  const SharedPollDetailsEntity({
    required this.id,
    required this.title,
    required this.userName,
    required this.profileImage,
    required this.image,
    required this.imageFullUrl,
    required this.duration,
    required this.allowComment,
    required this.privacy,
    required this.endDate,
    required this.isAnonymous,
    required this.isDraft,
    required this.createdAt,
    required this.options,
    required this.voteCount,
    required this.commentCount,
    required this.reactCount,
    required this.bookmarkCount,
    required this.myReaction,
    required this.pollType,
    required this.isMyPoll,
    required this.isBoosted,
    required this.tags,
  });
}

class SharedPollOptionEntity {
  final int id;
  final String title;
  final String? image;
  final int voteCount;
  final double percentage;

  const SharedPollOptionEntity({
    required this.id,
    required this.title,
    required this.image,
    required this.voteCount,
    required this.percentage,
  });
}

class SharedPollMyReactionEntity {
  final bool isReacted;
  final bool isBookmarked;
  final bool isVoted;
  final int? votedOptionId;
  final bool votedIsAnonymous;

  const SharedPollMyReactionEntity({
    required this.isReacted,
    required this.isBookmarked,
    required this.isVoted,
    required this.votedOptionId,
    required this.votedIsAnonymous,
  });
}