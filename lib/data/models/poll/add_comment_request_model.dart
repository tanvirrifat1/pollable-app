class AddCommentRequestModel {
  final String content;
  final int? parentCommentId;
  final bool? isAnonymous;

  AddCommentRequestModel({
    required this.content,
    this.parentCommentId,
    this.isAnonymous,
  });

  Map<String, dynamic> toJson() {
    return {
      'content': content,
      if (parentCommentId != null) 'parent_comment_id': parentCommentId.toString(),
      if (isAnonymous != null) 'is_anonymous': isAnonymous,
    };
  }
}