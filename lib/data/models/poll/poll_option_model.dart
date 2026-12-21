import '../../../config/api_constants.dart';

class PollOptionModel {
  final int id;
  final String title;
  final String? image;
  int voteCount;
  final double percentage;
  bool isChosen;

  PollOptionModel({
    required this.id,
    required this.title,
    required this.image,
    required this.voteCount,
    required this.percentage,
    this.isChosen = false,
  });

  factory PollOptionModel.fromJson(Map<String, dynamic> json) {
    return PollOptionModel(
      id: _toInt(json['id']),
      title: (json['title'] ?? '').toString(),
      image: _resolveMediaUrl(json['image']?.toString()),
      voteCount: _toInt(json['vote_count']),
      percentage: _toDouble(json['percentage']),
    );
  }

  static int _toInt(dynamic value) {
    if (value is int) return value;
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  static double _toDouble(dynamic value) {
    if (value is double) return value;
    if (value is int) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? 0;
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