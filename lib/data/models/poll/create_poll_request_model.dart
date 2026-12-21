import 'create_poll_option_request_model.dart';

class CreatePollRequestModel {
  final String title;
  final int duration;
  final bool allowComment;
  final String privacy;
  final bool isAnonymous;
  final bool isDraft;
  final List<CreatePollOptionRequestModel> options;
  final List<int> topics;
  final List<String> tags;
  final List<int> taggedPeople;
  final String? image;

  CreatePollRequestModel({
    required this.title,
    required this.duration,
    required this.allowComment,
    required this.privacy,
    required this.isAnonymous,
    required this.isDraft,
    required this.options,
    required this.topics,
    required this.tags,
    required this.taggedPeople,
    required this.image,
  });

  Map<String, dynamic> toJson() {
    return {
      'title': title,
      'duration': duration,
      'allow_comment': allowComment,
      'privacy': privacy,
      'is_anonymous': isAnonymous,
      'is_draft': isDraft,
      'options': options.map((e) => e.toJson()).toList(),
      'topics': topics,
      'tags': tags,
      'tagged_people': taggedPeople,
      'image': image,
    };
  }
}