class FollowingPaginationEntity {
  final int page;
  final int pageSize;
  final int total;
  final int pages;

  const FollowingPaginationEntity({
    required this.page,
    required this.pageSize,
    required this.total,
    required this.pages,
  });
}