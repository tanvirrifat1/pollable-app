class CreatePollUserInfoEntity {
  final int? id;
  final String username;
  final String name;
  final String? profileImage;

  const CreatePollUserInfoEntity({
    required this.id,
    required this.username,
    required this.name,
    required this.profileImage,
  });
}

class CreatePollOptionEntity {
  final int id;
  final String title;
  final String? image;
  final int voteCount;
  final double percentage;

  const CreatePollOptionEntity({
    required this.id,
    required this.title,
    required this.image,
    required this.voteCount,
    required this.percentage,
  });
}

class CreatePollTopicItemEntity {
  final int id;
  final String title;
  final String? image;

  const CreatePollTopicItemEntity({
    required this.id,
    required this.title,
    required this.image,
  });
}

class CreatePollTagItemEntity {
  final int id;
  final String title;

  const CreatePollTagItemEntity({
    required this.id,
    required this.title,
  });
}

class CreatePollMyReactionEntity {
  final bool isReacted;
  final bool isBookmarked;
  final bool isVoted;
  final int? votedOptionId;
  final bool votedIsAnonymous;

  const CreatePollMyReactionEntity({
    required this.isReacted,
    required this.isBookmarked,
    required this.isVoted,
    required this.votedOptionId,
    required this.votedIsAnonymous,
  });
}

class CreatePollEntity {
  final int? id;
  final int? user;
  final String title;
  final CreatePollUserInfoEntity? userInfo;
  final String? image;
  final String? imageFullUrl;
  final int duration;
  final bool allowComment;
  final String privacy;
  final String? endDate;
  final bool isAnonymous;
  final bool isDraft;
  final String? createdAt;
  final String? updatedAt;
  final List<CreatePollOptionEntity> options;
  final List<CreatePollTopicItemEntity> topics;
  final List<CreatePollTagItemEntity> tags;
  final int voteCount;
  final int commentCount;
  final int reactCount;
  final int bookmarkCount;
  final CreatePollMyReactionEntity? myReaction;
  final String pollType;
  final bool isMyPoll;
  final bool isBoosted;

  const CreatePollEntity({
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
  });
}