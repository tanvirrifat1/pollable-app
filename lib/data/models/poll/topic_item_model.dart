class TopicItemModel {
  final int id;
  final String title;
  final String? image;

  TopicItemModel({
    required this.id,
    required this.title,
    required this.image,
  });

  factory TopicItemModel.fromJson(Map<String, dynamic> json) {
    return TopicItemModel(
      id: json['id'] is int ? json['id'] : int.tryParse('${json['id']}') ?? 0,
      title: (json['title'] ?? '').toString(),
      image: json['image']?.toString(),
    );
  }
}