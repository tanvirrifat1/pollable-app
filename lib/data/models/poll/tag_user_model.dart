import '../../../config/api_constants.dart';

class TagUserModel {
  final int id;
  final String username;
  final String? name;
  final String phone;
  final String? image;

  TagUserModel({
    required this.id,
    required this.username,
    required this.name,
    required this.phone,
    required this.image,
  });

  factory TagUserModel.fromJson(Map<String, dynamic> json) {
    final rawImage = json['image']?.toString();

    return TagUserModel(
      id: json['id'] is int ? json['id'] : int.tryParse('${json['id']}') ?? 0,
      username: (json['username'] ?? '').toString(),
      name: json['name']?.toString(),
      phone: (json['phone'] ?? '').toString(),
      image: rawImage == null || rawImage.isEmpty
          ? null
          : rawImage.startsWith('http')
          ? rawImage
          : '${ApiConstants.mediaBaseUrl}$rawImage',
    );
  }

  String get displayName => (name != null && name!.trim().isNotEmpty) ? name! : username;
}