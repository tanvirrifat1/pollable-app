import '../../../domain/entities/social/following_pagination_entity.dart';

class FollowingPaginationModel extends FollowingPaginationEntity {
  const FollowingPaginationModel({
    required super.page,
    required super.pageSize,
    required super.total,
    required super.pages,
  });

  factory FollowingPaginationModel.fromJson(Map<String, dynamic> json) {
    return FollowingPaginationModel(
      page: json['page'] ?? 1,
      pageSize: json['page_size'] ?? 10,
      total: json['total'] ?? 0,
      pages: json['pages'] ?? 1,
    );
  }
}