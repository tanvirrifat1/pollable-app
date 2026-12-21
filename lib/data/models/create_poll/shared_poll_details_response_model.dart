import '../../../domain/entities/create_poll/shared_poll_details_entity.dart';

class SharedPollDetailsResponseModel extends SharedPollDetailsEntity {
  const SharedPollDetailsResponseModel({
    required super.id,
    required super.title,
    required super.userName,
    required super.profileImage,
    required super.image,
    required super.imageFullUrl,
    required super.duration,
    required super.allowComment,
    required super.privacy,
    required super.endDate,
    required super.isAnonymous,
    required super.isDraft,
    required super.createdAt,
    required super.options,
    required super.voteCount,
    required super.commentCount,
    required super.reactCount,
    required super.bookmarkCount,
    required super.myReaction,
    required super.pollType,
    required super.isMyPoll,
    required super.isBoosted,
    required super.tags,
  });

  factory SharedPollDetailsResponseModel.fromJson(Map<String, dynamic> json) {
    final data = (json['data'] as Map<String, dynamic>? ?? {});
    final userInfo = (data['user_info'] as Map<String, dynamic>? ?? {});
    final myReaction = (data['my_reaction'] as Map<String, dynamic>? ?? {});
    final optionsJson = (data['options'] as List? ?? []);
    final tagsJson = (data['tags'] as List? ?? []);

    return SharedPollDetailsResponseModel(
      id: data['id'] ?? 0,
      title: (data['title'] ?? '').toString(),
      userName: (userInfo['name'] ?? userInfo['username'] ?? '').toString(),
      profileImage: userInfo['profile_image']?.toString(),
      image: data['image']?.toString(),
      imageFullUrl: data['image_full_url']?.toString(),
      duration: data['duration'] ?? 0,
      allowComment: data['allow_comment'] ?? false,
      privacy: (data['privacy'] ?? '').toString(),
      endDate: data['end_date']?.toString(),
      isAnonymous: data['is_anonymous'] ?? false,
      isDraft: data['is_draft'] ?? false,
      createdAt: DateTime.tryParse((data['created_at'] ?? '').toString()),
      options: optionsJson
          .whereType<Map<String, dynamic>>()
          .map(
            (e) => SharedPollOptionEntity(
          id: e['id'] ?? 0,
          title: (e['title'] ?? '').toString(),
          image: e['image']?.toString(),
          voteCount: e['vote_count'] ?? 0,
          percentage: (e['percentage'] is num)
              ? (e['percentage'] as num).toDouble()
              : double.tryParse(e['percentage']?.toString() ?? '0') ?? 0,
        ),
      )
          .toList(),
      voteCount: data['vote_count'] ?? 0,
      commentCount: data['comment_count'] ?? 0,
      reactCount: data['react_count'] ?? 0,
      bookmarkCount: data['bookmark_count'] ?? 0,
      myReaction: SharedPollMyReactionEntity(
        isReacted: myReaction['is_reacted'] ?? false,
        isBookmarked: myReaction['is_bookmarked'] ?? false,
        isVoted: myReaction['is_voted'] ?? false,
        votedOptionId: myReaction['voted_option_id'] is int
            ? myReaction['voted_option_id']
            : null,
        votedIsAnonymous: myReaction['voted_is_anonymous'] ?? false,
      ),
      pollType: (data['poll_type'] ?? '').toString(),
      isMyPoll: data['is_my_poll'] ?? false,
      isBoosted: data['is_boosted'] ?? false,
      tags: tagsJson
          .map((e) {
        if (e is Map<String, dynamic>) {
          return (e['title'] ?? '').toString();
        }
        return e.toString();
      })
          .where((e) => e.trim().isNotEmpty)
          .toList(),
    );
  }
}