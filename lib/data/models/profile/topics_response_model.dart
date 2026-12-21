import 'topic_model.dart';

class TopicsResponseModel {
  final bool success;
  final String message;
  final List<TopicModel> data;

  TopicsResponseModel({
    required this.success,
    required this.message,
    required this.data,
  });

  factory TopicsResponseModel.fromJson(Map<String, dynamic> json) {
    final list = (json['data'] as List? ?? [])
        .map((e) => TopicModel.fromJson(e as Map<String, dynamic>))
        .toList();

    return TopicsResponseModel(
      success: json['success'] == true,
      message: (json['message'] ?? '').toString(),
      data: list,
    );
  }
}