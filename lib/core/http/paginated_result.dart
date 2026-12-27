final class PaginatedResult<T> {
  const PaginatedResult({
    required this.items,
    this.nextCursor,
    this.hasMore = false,
    this.total = 0,
    this.unreadCount,
  });

  final List<T> items;
  final String? nextCursor;
  final bool hasMore;
  final int total;
  final int? unreadCount;
}
