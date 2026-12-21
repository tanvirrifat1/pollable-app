class PollTopicModel {
  final int id;
  final String title;
  final String image;

  PollTopicModel({
    required this.id,
    required this.title,
    required this.image,
  });

  factory PollTopicModel.fromJson(Map<String, dynamic> json) {
    return PollTopicModel(
      id: _toInt(json['id']),
      title: (json['title'] ?? '').toString(),
      image: (json['image'] ?? '').toString(),
    );
  }

  static int _toInt(dynamic value) {
    if (value is int) return value;
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }
}