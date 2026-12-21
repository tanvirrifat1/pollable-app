class DraftPollEntity {
  final int id;
  final int user;
  final String title;
  final DraftUserInfoEntity userInfo;
  final String? image;
  final String? imageFullUrl;
  final int duration;
  final bool allowComment;
  final String privacy;
  final String? endDate;
  final bool isAnonymous;
  final bool isDraft;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final List<DraftPollOptionEntity> options;
  final List<DraftPollTagEntity> topics;
  final List<DraftPollTagEntity> tags;
  final int voteCount;
  final int commentCount;
  final int reactCount;
  final int bookmarkCount;
  final DraftMyReactionEntity myReaction;
  final String pollType;
  final bool isMyPoll;
  final bool isBoosted;
  final List<DraftPollTaggedPersonEntity> taggedPeople;

  const DraftPollEntity({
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
    required this.voteCount,
    required this.commentCount,
    required this.reactCount,
    required this.bookmarkCount,
    required this.myReaction,
    required this.pollType,
    required this.isMyPoll,
    required this.isBoosted,
    this.taggedPeople = const [],
  });
}

class DraftUserInfoEntity {
  final int? id;
  final String username;
  final String name;
  final String? profileImage;

  const DraftUserInfoEntity({
    required this.id,
    required this.username,
    required this.name,
    required this.profileImage,
  });
}

class DraftPollOptionEntity {
  final int id;
  final String title;
  final String? image;
  final int voteCount;
  final double percentage;

  const DraftPollOptionEntity({
    required this.id,
    required this.title,
    required this.image,
    required this.voteCount,
    required this.percentage,
  });
}

class DraftPollTagEntity {
  final int id;
  final String title;
  final String? image;

  const DraftPollTagEntity({
    required this.id,
    required this.title,
    required this.image,
  });
}

class DraftMyReactionEntity {
  final bool isReacted;
  final bool isBookmarked;
  final bool isVoted;
  final dynamic votedOptionId;
  final bool votedIsAnonymous;

  const DraftMyReactionEntity({
    required this.isReacted,
    required this.isBookmarked,
    required this.isVoted,
    required this.votedOptionId,
    required this.votedIsAnonymous,
  });
}

class DraftPollTaggedPersonEntity {
  final int id;
  final String name;
  final String username;
  final String profileImage;

  const DraftPollTaggedPersonEntity({
    required this.id,
    required this.name,
    required this.username,
    required this.profileImage,
  });
}