class TopicModel {
  final int id;
  final String title;
  final String image;

  TopicModel({
    required this.id,
    required this.title,
    required this.image,
  });

  factory TopicModel.fromJson(Map<String, dynamic> json) {
    return TopicModel(
      id: (json['id'] ?? 0) as int,
      title: (json['title'] ?? '').toString(),
      image: (json['image'] ?? '').toString(),
    );
  }
}