/// Page state for paginated lists. When the API returns a total, set
/// [totalItem] before calling [addItems]; otherwise leave it at 0 and a full
/// page ([perPage] items) means there may be more.
mixin PaginationMixin<T> {
  int page = 1;
  int perPage = 10;
  bool hasMore = true;
  List<T> items = [];
  int totalItem = 0;

  void reset() {
    page = 1;
    hasMore = true;
    totalItem = 0;
    items.clear();
  }

  void addItems(List<T> newItems) {
    items.addAll(newItems);
    page++;
    hasMore =
        newItems.isNotEmpty &&
        (totalItem > 0 ? items.length < totalItem : newItems.length >= perPage);
  }
}
