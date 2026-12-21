import '../../../domain/entities/social/recent_activity_pagination_entity.dart';

class RecentActivityPaginationModel extends RecentActivityPaginationEntity {
  const RecentActivityPaginationModel({
    required super.page,
    required super.pageSize,
    required super.total,
    required super.pages,
  });

  factory RecentActivityPaginationModel.fromJson(Map<String, dynamic> json) {
    return RecentActivityPaginationModel(
      page: json['page'] ?? 1,
      pageSize: json['page_size'] ?? 20,
      total: json['total'] ?? 0,
      pages: json['pages'] ?? 1,
    );
  }
}