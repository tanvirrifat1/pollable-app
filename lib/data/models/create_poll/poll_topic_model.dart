import '../../../domain/entities/create_poll/poll_topic_entity.dart';

class PollTopicModel extends PollTopicEntity {
  const PollTopicModel({
    required super.id,
    required super.title,
    required super.image,
  });

  factory PollTopicModel.fromJson(Map<String, dynamic> json) {
    return PollTopicModel(
      id: json['id'] ?? 0,
      title: (json['title'] ?? '').toString(),
      image: (json['image'] ?? '').toString(),
    );
  }
}