class RecentActivityEntity {
  final int id;
  final String type;
  final String content;
  final String? pollTitle;
  final String? pollImage;
  final String? fromUserName;
  final String? fromUserImage;
  final DateTime createdAt;
  final bool isDeleted;
  final int? actorId;
  final String? receiverUsername;

  const RecentActivityEntity({
    required this.id,
    required this.type,
    required this.content,
    required this.createdAt,
    required this.isDeleted,
    this.pollTitle,
    this.pollImage,
    this.fromUserName,
    this.fromUserImage,
    this.actorId,
    this.receiverUsername,
  });
}