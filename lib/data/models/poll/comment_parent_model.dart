class CommentParentModel {
  final int id;
  final int user;
  final String userUsername;
  final String content;
  final String type;
  final bool isAnonymous;
  final String createdAt;

  CommentParentModel({
    required this.id,
    required this.user,
    required this.userUsername,
    required this.content,
    required this.type,
    required this.isAnonymous,
    required this.createdAt,
  });

  factory CommentParentModel.fromJson(Map<String, dynamic> json) {
    return CommentParentModel(
      id: _toInt(json['id']),
      user: _toInt(json['user']),
      userUsername: (json['user_username'] ?? '').toString(),
      content: (json['content'] ?? '').toString(),
      type: (json['type'] ?? '').toString(),
      isAnonymous: json['is_anonymous'] == true,
      createdAt: (json['created_at'] ?? '').toString(),
    );
  }

  static int _toInt(dynamic value) {
    if (value is int) return value;
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }
}