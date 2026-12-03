// =============================================================================
// ZEB Music Module — Adaptive Memory-Bounded Artwork Thumbnail LRU Cache
// Auto-scales between 6 MB (Nano-Butter low-RAM), 12 MB (Balanced), and
// 32 MB (Hyper-Flagship) so 50,000-song lists stay 60/120fps buttery smooth.
// =============================================================================

import 'dart:collection';
import 'dart:typed_data';

class ArtworkThumbnailCache {
  int _maxEntries;
  int _maxBytes;
  final LinkedHashMap<String, Uint8List> _map =
      LinkedHashMap<String, Uint8List>();
  int _currentBytes = 0;

  ArtworkThumbnailCache({
    int maxEntries = 180,
    int maxBytes = 12 * 1024 * 1024, // 12 MB default cap
  })  : _maxEntries = maxEntries,
        _maxBytes = maxBytes;

  int get maxEntries => _maxEntries;
  int get maxBytes => _maxBytes;

  void reconfigure({required int maxEntries, required int maxBytes}) {
    _maxEntries = maxEntries.clamp(24, 1000);
    _maxBytes = maxBytes.clamp(2 * 1024 * 1024, 64 * 1024 * 1024);
    _evictIfNeeded();
  }

  Uint8List? get(String key) {
    final Uint8List? value = _map.remove(key);
    if (value != null) {
      _map[key] = value;
    }
    return value;
  }

  void put(String key, Uint8List bytes) {
    if (bytes.length > _maxBytes ~/ 4) return;
    final Uint8List? existing = _map.remove(key);
    if (existing != null) {
      _currentBytes -= existing.length;
    }
    _map[key] = bytes;
    _currentBytes += bytes.length;
    _evictIfNeeded();
  }

  void trimForLowMemory() {
    final int targetEntries = _maxEntries ~/ 3;
    while (_map.length > targetEntries && _map.isNotEmpty) {
      final String oldestKey = _map.keys.first;
      final Uint8List? removed = _map.remove(oldestKey);
      if (removed != null) _currentBytes -= removed.length;
    }
  }

  void clear() {
    _map.clear();
    _currentBytes = 0;
  }

  int get currentBytes => _currentBytes;
  int get length => _map.length;

  void _evictIfNeeded() {
    while ((_map.length > _maxEntries || _currentBytes > _maxBytes) &&
        _map.isNotEmpty) {
      final String oldestKey = _map.keys.first;
      final Uint8List? removed = _map.remove(oldestKey);
      if (removed != null) {
        _currentBytes -= removed.length;
      }
    }
  }
}
