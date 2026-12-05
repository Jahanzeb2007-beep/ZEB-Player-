class CastQueueItem {
  const CastQueueItem({
    required this.id,
    required this.url,
    required this.title,
  });
  final String id, url, title;
}

class CastQueue {
  final List<CastQueueItem> _items = [];
  int _index = -1;
  List<CastQueueItem> get items => List.unmodifiable(_items);
  CastQueueItem? get current =>
      _index >= 0 && _index < _items.length ? _items[_index] : null;
  void add(CastQueueItem x) => _items.add(x);
  CastQueueItem? next() =>
      _index + 1 >= _items.length ? null : _items[++_index];
  CastQueueItem? previous() => _index <= 0 ? null : _items[--_index];
  void select(int i) {
    if (i < 0 || i >= _items.length) throw RangeError.index(i, _items);
    _index = i;
  }

  void clear() {
    _items.clear();
    _index = -1;
  }
}
