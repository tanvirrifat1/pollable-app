class OtherUserPollOptionEntity {
  final int id;
  final String title;
  final String image;
  final int voteCount;
  final double percentage;

  const OtherUserPollOptionEntity({
    required this.id,
    required this.title,
    required this.image,
    required this.voteCount,
    required this.percentage,
  });
}

class OtherUserPollTopicEntity {
  final int id;
  final String title;
  final String image;

  const OtherUserPollTopicEntity({
    required this.id,
    required this.title,
    required this.image,
  });
}

class OtherUserPollTagEntity {
  final int id;
  final String title;

  const OtherUserPollTagEntity({
    required this.id,
    required this.title,
  });
}

class OtherUserPollReactionEntity {
  final bool isReacted;
  final bool isBookmarked;
  final bool isVoted;
  final int? votedOptionId;
  final bool votedIsAnonymous;

  const OtherUserPollReactionEntity({
    required this.isReacted,
    required this.isBookmarked,
    required this.isVoted,
    required this.votedOptionId,
    required this.votedIsAnonymous,
  });
}

class OtherUserPollEntity {
  final int id;
  final int userId;
  final String userName;
  final String userProfileImage;
  final String title;
  final String image;
  final String imageFullUrl;
  final String createdAt;
  final int voteCount;
  final int commentCount;
  final int reactCount;
  final String pollType;
  final bool allowComment;
  final List<OtherUserPollOptionEntity> options;
  final List<OtherUserPollTopicEntity> topics;
  final List<OtherUserPollTagEntity> tags;
  final OtherUserPollReactionEntity myReaction;

  const OtherUserPollEntity({
    required this.id,
    required this.userId,
    required this.userName,
    required this.userProfileImage,
    required this.title,
    required this.image,
    required this.imageFullUrl,
    required this.createdAt,
    required this.voteCount,
    required this.commentCount,
    required this.reactCount,
    required this.pollType,
    required this.allowComment,
    required this.options,
    required this.topics,
    required this.tags,
    required this.myReaction,
  });
}