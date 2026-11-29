import 'dart:collection';

/// Insertion-ordered LRU with strict entry and optional weight ceilings.
class LruCache<K, V> {
  LruCache({
    required this.maxEntries,
    this.maxWeight,
    int Function(K key, V value)? weightOf,
  })  : assert(maxEntries > 0),
        weightOf = weightOf ?? ((key, value) => 1);

  final int maxEntries;
  final int? maxWeight;
  final int Function(K key, V value) weightOf;
  final LinkedHashMap<K, V> _items = LinkedHashMap<K, V>();
  final Map<K, int> _weights = <K, int>{};
  int _currentWeight = 0;


  int get length => _items.length;
  int get currentWeight => _currentWeight;
  bool get isEmpty => _items.isEmpty;

  V? get(K key) {
    final value = _items.remove(key);
    if (value != null) _items[key] = value;
    return value;
  }

  void put(K key, V value) {
    _remove(key);
    final weight = weightOf(key, value).clamp(1, 1 << 30).toInt();
    if (maxWeight != null && weight > maxWeight!) return;
    _items[key] = value;
    _weights[key] = weight;
    _currentWeight += weight;
    while (_items.length > maxEntries ||
        (maxWeight != null && _currentWeight > maxWeight!)) {
      _remove(_items.keys.first);
    }
  }

  void _remove(K key) {
    _items.remove(key);
    _currentWeight -= _weights.remove(key) ?? 0;
  }

  void remove(K key) => _remove(key);

  void clear() {
    _items.clear();
    _weights.clear();
    _currentWeight = 0;
  }
}
