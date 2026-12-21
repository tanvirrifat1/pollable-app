class PollTagModel {
  final int id;
  final String title;

  PollTagModel({
    required this.id,
    required this.title,
  });

  factory PollTagModel.fromJson(Map<String, dynamic> json) {
    return PollTagModel(
      id: _toInt(json['id']),
      title: (json['title'] ?? '').toString(),
    );
  }

  static int _toInt(dynamic value) {
    if (value is int) return value;
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }
}