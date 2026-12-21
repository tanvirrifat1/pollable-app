import '../../../config/api_constants.dart';
import 'poll_option_model.dart';
import 'poll_tag_model.dart';
import 'poll_topic_model.dart';

enum PollType {
  text,
  image,
  imageText,
}

class PollModel {
  final int id;
  final int user;
  final String userUsername;
  final String title;
  final String? image;
  final int duration;
  final bool allowComment;
  final String privacy;
  final String? endDate;
  final bool isAnonymous;
  final bool isDraft;
  final String createdAt;
  final String updatedAt;
  final List<PollOptionModel> options;
  final List<PollTopicModel> topics;
  final List<PollTagModel> tags;
  final List<dynamic> taggedPeople;
  final int voteCount;
  final int commentCount;
  int reactCount;
  int bookmarkCount;

  bool isVoted;
  bool isVoteCountNormalized;
  bool isReacted;
  bool isBookmarked;
  bool voteAnonymously;

  PollModel({
    required this.id,
    required this.user,
    required this.userUsername,
    required this.title,
    required this.image,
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
    this.isVoted = false,
    this.isVoteCountNormalized = false,
    this.isReacted = false,
    this.isBookmarked = false,
    this.voteAnonymously = true,
  });

  factory PollModel.fromJson(Map<String, dynamic> json) {
    final options = (json['options'] as List? ?? [])
        .whereType<Map<String, dynamic>>()
        .map(PollOptionModel.fromJson)
        .toList();

    final myReaction = json['my_reaction'] is Map<String, dynamic>
        ? json['my_reaction'] as Map<String, dynamic>
        : <String, dynamic>{};

    final votedOptionId = _nullableIntFromDynamic(
      myReaction['voted_option_id'],
    );

    for (final option in options) {
      option.isChosen = votedOptionId != null && option.id == votedOptionId;
    }

    return PollModel(
      id: _toInt(json['id']),
      user: _toInt(json['user']),
      userUsername: (json['user_username'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      image: _resolveMediaUrl(json['image']?.toString()),
      duration: _toInt(json['duration']),
      allowComment: json['allow_comment'] == true,
      privacy: (json['privacy'] ?? '').toString(),
      endDate: json['end_date']?.toString(),
      isAnonymous: json['is_anonymous'] == true,
      isDraft: json['is_draft'] == true,
      createdAt: (json['created_at'] ?? '').toString(),
      updatedAt: (json['updated_at'] ?? '').toString(),
      options: options,
      topics: (json['topics'] as List? ?? [])
          .whereType<Map<String, dynamic>>()
          .map(PollTopicModel.fromJson)
          .toList(),
      tags: (json['tags'] as List? ?? [])
          .whereType<Map<String, dynamic>>()
          .map(PollTagModel.fromJson)
          .toList(),
      taggedPeople: (json['tagged_people'] as List? ?? []),
      voteCount: _toInt(json['vote_count']),
      commentCount: _toInt(json['comment_count']),
      reactCount: _toInt(json['react_count']),
      bookmarkCount: _toInt(json['bookmark_count']),
      isVoted: myReaction['is_voted'] == true,
      isVoteCountNormalized: false,
      isReacted: myReaction['is_reacted'] == true,
      isBookmarked:
      myReaction['is_bookmarked'] == true || json['is_bookmarked'] == true,
      voteAnonymously: myReaction['voted_is_anonymous'] == true,
    );
  }

  static int? _nullableIntFromDynamic(dynamic value) {
    if (value == null || value == false) return null;
    if (value is int) return value;
    return int.tryParse(value.toString());
  }

  PollType get pollType {
    final hasOptionImages = options.any(
          (element) => (element.image ?? '').trim().isNotEmpty,
    );

    if (hasOptionImages) {
      return PollType.image;
    }

    if ((image ?? '').trim().isNotEmpty) {
      return PollType.imageText;
    }

    return PollType.text;
  }

  List<String> get hashtags {
    return tags
        .map((e) => '#${e.title}')
        .where((e) => e.trim().isNotEmpty)
        .toList();
  }

  String get displayTitleWithoutHashtags {
    var cleaned = title.replaceAll(RegExp(r'(?:^|\s)#[A-Za-z0-9_]+'), ' ');
    cleaned = cleaned.replaceAll(RegExp(r'\s+'), ' ').trim();
    return cleaned;
  }

  String get taggedPeopleText {
    if (taggedPeople.isEmpty) return '';

    final names = taggedPeople
        .map((e) {
      if (e is Map<String, dynamic>) {
        return e['user_username']?.toString() ?? '';
      }
      return '';
    })
        .where((e) => e.trim().isNotEmpty)
        .toList();

    if (names.isEmpty) return '';
    if (names.length == 1) return 'with ${names.first}';
    return 'with ${names.first} and ${names.length - 1} others';
  }

  String get hashtag {
    if (tags.isEmpty) return '';
    final first = tags.first.title.trim();
    if (first.isEmpty) return '';
    return '#$first';
  }

  int get totalVotes {
    return options.fold<int>(0, (sum, item) => sum + item.voteCount);
  }

  static int _toInt(dynamic value) {
    if (value is int) return value;
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  static String? _resolveMediaUrl(String? path) {
    if (path == null || path.trim().isEmpty || path == 'null') {
      return null;
    }

    if (path.startsWith('http://') || path.startsWith('https://')) {
      return path;
    }

    return '${ApiConstants.mediaBaseUrl}$path';
  }
}