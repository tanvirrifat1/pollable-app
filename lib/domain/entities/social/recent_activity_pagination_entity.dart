class RecentActivityPaginationEntity {
  final int page;
  final int pageSize;
  final int total;
  final int pages;

  const RecentActivityPaginationEntity({
    required this.page,
    required this.pageSize,
    required this.total,
    required this.pages,
  });
}