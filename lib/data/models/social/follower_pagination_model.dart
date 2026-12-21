import '../../../domain/entities/social/follower_pagination_entity.dart';

class FollowerPaginationModel extends FollowerPaginationEntity {
  const FollowerPaginationModel({
    required super.page,
    required super.pageSize,
    required super.total,
    required super.pages,
  });

  factory FollowerPaginationModel.fromJson(Map<String, dynamic> json) {
    return FollowerPaginationModel(
      page: json['page'] ?? 1,
      pageSize: json['page_size'] ?? 10,
      total: json['total'] ?? 0,
      pages: json['pages'] ?? 1,
    );
  }
}