class CreatePollOptionRequestModel {
  final String title;
  final String? image;

  CreatePollOptionRequestModel({
    required this.title,
    this.image,
  });

  Map<String, dynamic> toJson() {
    return {
      'title': title,
      'image': image,
    };
  }
}