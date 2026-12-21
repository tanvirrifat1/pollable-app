import '../../../domain/entities/profile/my_poll_entity.dart';
import 'my_poll_model.dart';

extension MyPollModelMapper on MyPollModel {
  MyPollEntity toEntity() {
    return MyPollEntity(
      id: id,
      user: user,
      title: title,
      userInfo: userInfo,
      image: image,
      imageFullUrl: imageFullUrl,
      duration: duration,
      allowComment: allowComment,
      privacy: privacy,
      endDate: endDate,
      isAnonymous: isAnonymous,
      isDraft: isDraft,
      createdAt: createdAt,
      updatedAt: updatedAt,
      options: options,
      topics: topics,
      tags: tags,
      taggedPeople: taggedPeople,
      voteCount: voteCount,
      commentCount: commentCount,
      reactCount: reactCount,
      bookmarkCount: bookmarkCount,
      myReaction: myReaction,
      pollType: pollType,
      isMyPoll: isMyPoll,
      isBoosted: isBoosted,
    );
  }
}