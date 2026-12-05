import 'package:flutter_test/flutter_test.dart';
import 'package:zeb_player/core/stability/lru_cache.dart';

void main() {
  test('LRU cache evicts least recently used and stays bounded', () {
    final cache = LruCache<String, int>(maxEntries: 2);
    cache.put('a', 1);
    cache.put('b', 2);
    expect(cache.get('a'), 1); // a becomes most recently used.
    cache.put('c', 3);
    expect(cache.get('b'), isNull);
    expect(cache.get('a'), 1);
    expect(cache.get('c'), 3);
    expect(cache.length, 2);
  });

  test('weight ceiling rejects oversized entries and evicts to fit', () {
    final cache = LruCache<String, String>(
      maxEntries: 4,
      maxWeight: 5,
      weightOf: (_, value) => value.length,
    );
    cache.put('a', '123');
    cache.put('b', '456');
    expect(cache.get('a'), isNull);
    expect(cache.get('b'), '456');
    cache.put('large', '123456');
    expect(cache.get('large'), isNull);
    expect(cache.currentWeight, lessThanOrEqualTo(5));
  });

  test('clear releases all entries', () {
    final cache = LruCache<int, String>(maxEntries: 3)..put(1, 'x');
    cache.clear();
    expect(cache.isEmpty, isTrue);
  });
}
