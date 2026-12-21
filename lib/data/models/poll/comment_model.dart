import 'comment_parent_model.dart';

class CommentModel {
  final int id;
  final CommentParentModel? parent;
  final int user;
  final String userUsername;
  final String type;
  final String content;
  final bool isAnonymous;
  final String createdAt;

  CommentModel({
    required this.id,
    required this.parent,
    required this.user,
    required this.userUsername,
    required this.type,
    required this.content,
    required this.isAnonymous,
    required this.createdAt,
  });

  factory CommentModel.fromJson(Map<String, dynamic> json) {
    return CommentModel(
      id: _toInt(json['id']),
      parent: json['parent'] is Map<String, dynamic>
          ? CommentParentModel.fromJson(json['parent'])
          : null,
      user: _toInt(json['user']),
      userUsername: (json['user_username'] ?? '').toString(),
      type: (json['type'] ?? '').toString(),
      content: (json['content'] ?? '').toString(),
      isAnonymous: json['is_anonymous'] == true,
      createdAt: (json['created_at'] ?? '').toString(),
    );
  }

  bool get isReply => parent != null;

  static int _toInt(dynamic value) {
    if (value is int) return value;
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }
}