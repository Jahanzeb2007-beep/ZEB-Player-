// =============================================================================
// ZEB Music Module — Multi-Queue Manager (Up to 20 independent named queues)
// Supports multi-select reorder, smart shuffle, simple/advanced repeat, A-B loop.
// =============================================================================

import 'dart:convert';
import 'dart:math';
import '../models/music_models.dart';

class NamedQueue {
  final String id;
  final String name;
  final String
      sourceKind; // 'custom' | 'album' | 'artist' | 'folder' | 'playlist'
  final String sourceRef;
  final List<String> mediaKeys;
  final int currentIndex;
  final int positionMs;
  final bool shuffleEnabled;
  final RepeatModeAdvanced repeatMode;
  final bool stopAfterCurrent;
  final int updatedAtMs;

  const NamedQueue({
    required this.id,
    required this.name,
    this.sourceKind = 'custom',
    this.sourceRef = '',
    required this.mediaKeys,
    this.currentIndex = 0,
    this.positionMs = 0,
    this.shuffleEnabled = false,
    this.repeatMode = RepeatModeAdvanced.off,
    this.stopAfterCurrent = false,
    this.updatedAtMs = 0,
  });

  String? get currentMediaKey =>
      (currentIndex >= 0 && currentIndex < mediaKeys.length)
          ? mediaKeys[currentIndex]
          : null;

  NamedQueue copyWith({
    String? id,
    String? name,
    String? sourceKind,
    String? sourceRef,
    List<String>? mediaKeys,
    int? currentIndex,
    int? positionMs,
    bool? shuffleEnabled,
    RepeatModeAdvanced? repeatMode,
    bool? stopAfterCurrent,
    int? updatedAtMs,
  }) {
    return NamedQueue(
      id: id ?? this.id,
      name: name ?? this.name,
      sourceKind: sourceKind ?? this.sourceKind,
      sourceRef: sourceRef ?? this.sourceRef,
      mediaKeys: mediaKeys ?? List<String>.from(this.mediaKeys),
      currentIndex: currentIndex ?? this.currentIndex,
      positionMs: positionMs ?? this.positionMs,
      shuffleEnabled: shuffleEnabled ?? this.shuffleEnabled,
      repeatMode: repeatMode ?? this.repeatMode,
      stopAfterCurrent: stopAfterCurrent ?? this.stopAfterCurrent,
      updatedAtMs: updatedAtMs ?? this.updatedAtMs,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'name': name,
        'sourceKind': sourceKind,
        'sourceRef': sourceRef,
        'mediaKeys': mediaKeys,
        'currentIndex': currentIndex,
        'positionMs': positionMs,
        'shuffleEnabled': shuffleEnabled,
        'repeatMode': repeatMode.name,
        'stopAfterCurrent': stopAfterCurrent,
        'updatedAtMs': updatedAtMs,
      };

  factory NamedQueue.fromJson(Map<String, dynamic> m) => NamedQueue(
        id: (m['id'] ?? 'default') as String,
        name: (m['name'] ?? 'Default Queue') as String,
        sourceKind: (m['sourceKind'] ?? 'custom') as String,
        sourceRef: (m['sourceRef'] ?? '') as String,
        mediaKeys: ((m['mediaKeys'] as List<dynamic>?) ?? <dynamic>[])
            .map((dynamic e) => e.toString())
            .toList(),
        currentIndex: (m['currentIndex'] as num?)?.toInt() ?? 0,
        positionMs: (m['positionMs'] as num?)?.toInt() ?? 0,
        shuffleEnabled: (m['shuffleEnabled'] as bool?) ?? false,
        repeatMode: RepeatModeAdvanced.values.firstWhere(
          (RepeatModeAdvanced r) => r.name == m['repeatMode'],
          orElse: () => RepeatModeAdvanced.off,
        ),
        stopAfterCurrent: (m['stopAfterCurrent'] as bool?) ?? false,
        updatedAtMs: (m['updatedAtMs'] as num?)?.toInt() ?? 0,
      );
}

class AbLoopState {
  final Duration? pointA;
  final Duration? pointB;
  const AbLoopState({this.pointA, this.pointB});

  bool get isActive => pointA != null && pointB != null && pointB! > pointA!;
}

class MultiQueueManager {
  static const int maxQueues = 20;

  final List<NamedQueue> _queues = <NamedQueue>[];
  String _activeQueueId = 'default';
  bool smartShuffleEnabled = true;
  bool smartShuffleLessPlayedFirst = false;

  MultiQueueManager({List<NamedQueue>? initialQueues, String? activeId}) {
    if (initialQueues != null && initialQueues.isNotEmpty) {
      _queues.addAll(initialQueues.take(maxQueues));
      _activeQueueId = activeId ?? _queues.first.id;
    } else {
      _queues.add(const NamedQueue(
        id: 'default',
        name: 'Now Playing',
        mediaKeys: <String>[],
      ));
      _activeQueueId = 'default';
    }
  }

  List<NamedQueue> get queues => List<NamedQueue>.unmodifiable(_queues);
  String get activeQueueId => _activeQueueId;

  NamedQueue get activeQueue {
    return _queues.firstWhere(
      (NamedQueue q) => q.id == _activeQueueId,
      orElse: () => _queues.first,
    );
  }

  NamedQueue? queueById(String id) {
    for (final NamedQueue q in _queues) {
      if (q.id == id) return q;
    }
    return null;
  }

  /// Creates or switches to a named queue (max 20; evicts oldest inactive non-default if full).
  NamedQueue createOrReplaceQueue({
    required String id,
    required String name,
    String sourceKind = 'custom',
    String sourceRef = '',
    required List<String> mediaKeys,
    int startIndex = 0,
    bool makeActive = true,
  }) {
    final int existingIdx = _queues.indexWhere((NamedQueue q) => q.id == id);
    final int clampedIndex =
        mediaKeys.isEmpty ? 0 : startIndex.clamp(0, mediaKeys.length - 1);
    final NamedQueue next = NamedQueue(
      id: id,
      name: name,
      sourceKind: sourceKind,
      sourceRef: sourceRef,
      mediaKeys: List<String>.from(mediaKeys),
      currentIndex: clampedIndex,
      positionMs: 0,
      updatedAtMs: DateTime.now().millisecondsSinceEpoch,
    );

    if (existingIdx >= 0) {
      _queues[existingIdx] = next;
    } else {
      if (_queues.length >= maxQueues) {
        final int evictIdx = _queues.indexWhere(
          (NamedQueue q) => q.id != _activeQueueId && q.id != 'default',
        );
        if (evictIdx >= 0) {
          _queues.removeAt(evictIdx);
        } else {
          _queues.removeLast();
        }
      }
      _queues.add(next);
    }

    if (makeActive) {
      _activeQueueId = id;
    }
    return next;
  }

  bool switchActiveQueue(String id) {
    if (_queues.any((NamedQueue q) => q.id == id)) {
      _activeQueueId = id;
      return true;
    }
    return false;
  }

  bool deleteQueue(String id) {
    if (_queues.length <= 1) return false;
    final int idx = _queues.indexWhere((NamedQueue q) => q.id == id);
    if (idx < 0) return false;
    _queues.removeAt(idx);
    if (_activeQueueId == id) {
      _activeQueueId = _queues.first.id;
    }
    return true;
  }

  void renameQueue(String id, String newName) {
    final int idx = _queues.indexWhere((NamedQueue q) => q.id == id);
    if (idx < 0 || newName.trim().isEmpty) return;
    _queues[idx] = _queues[idx].copyWith(name: newName.trim());
  }

  void updateQueue(NamedQueue updated) {
    final int idx = _queues.indexWhere((NamedQueue q) => q.id == updated.id);
    if (idx >= 0) {
      _queues[idx] = updated.copyWith(
        updatedAtMs: DateTime.now().millisecondsSinceEpoch,
      );
    }
  }

  void enqueueNext(String queueId, List<String> keys) {
    final NamedQueue? q = queueById(queueId);
    if (q == null || keys.isEmpty) return;
    final List<String> list = List<String>.from(q.mediaKeys);
    final int insertAt =
        list.isEmpty ? 0 : (q.currentIndex + 1).clamp(0, list.length);
    list.insertAll(insertAt, keys);
    updateQueue(q.copyWith(mediaKeys: list));
  }

  void enqueueEnd(String queueId, List<String> keys) {
    final NamedQueue? q = queueById(queueId);
    if (q == null || keys.isEmpty) return;
    final List<String> list = List<String>.from(q.mediaKeys)..addAll(keys);
    updateQueue(q.copyWith(mediaKeys: list));
  }

  /// Reorders a single item or multiple selected indices together as a contiguous block.
  void reorderMulti({
    required String queueId,
    required List<int> selectedIndices,
    required int targetIndex,
  }) {
    final NamedQueue? q = queueById(queueId);
    if (q == null || selectedIndices.isEmpty) return;

    final List<int> sorted = selectedIndices.toSet().toList()..sort();
    final String? activeKey = q.currentMediaKey;
    final List<String> moving = <String>[];
    final List<String> remaining = <String>[];

    final Set<int> selectedSet = sorted.toSet();
    int removedBeforeTarget = 0;
    for (int i = 0; i < q.mediaKeys.length; i++) {
      if (selectedSet.contains(i)) {
        moving.add(q.mediaKeys[i]);
        if (i < targetIndex) removedBeforeTarget++;
      } else {
        remaining.add(q.mediaKeys[i]);
      }
    }

    final int insertAt =
        (targetIndex - removedBeforeTarget).clamp(0, remaining.length);
    remaining.insertAll(insertAt, moving);

    int newCurrentIdx = q.currentIndex;
    if (activeKey != null) {
      final int found = remaining.indexOf(activeKey);
      if (found >= 0) newCurrentIdx = found;
    }

    updateQueue(q.copyWith(mediaKeys: remaining, currentIndex: newCurrentIdx));
  }

  /// Smart Shuffle: avoids repeating the same artist back-to-back and optionally favors less-played tracks.
  void shuffleQueue({
    required String queueId,
    required Map<String, SongItem> songIndex,
    int? seed,
  }) {
    final NamedQueue? q = queueById(queueId);
    if (q == null || q.mediaKeys.length <= 2) return;

    final Random rng = Random(seed);
    final String? currentKey = q.currentMediaKey;
    final List<String> pool = List<String>.from(q.mediaKeys);
    if (currentKey != null) {
      pool.remove(currentKey);
    }

    if (smartShuffleLessPlayedFirst) {
      pool.sort((String a, String b) {
        final int pa = songIndex[a]?.playCount ?? 0;
        final int pb = songIndex[b]?.playCount ?? 0;
        final int sa = songIndex[a]?.skipCount ?? 0;
        final int sb = songIndex[b]?.skipCount ?? 0;
        final int scoreA = pa + sa * 2 + rng.nextInt(3);
        final int scoreB = pb + sb * 2 + rng.nextInt(3);
        return scoreA.compareTo(scoreB);
      });
    } else {
      pool.shuffle(rng);
    }

    if (smartShuffleEnabled) {
      // Spread identical artists apart greedily
      final List<String> spaced = <String>[];
      String lastArtist =
          currentKey != null ? (songIndex[currentKey]?.artist ?? '') : '';
      final List<String> remaining = List<String>.from(pool);
      while (remaining.isNotEmpty) {
        int pickIdx = remaining.indexWhere(
          (String k) => (songIndex[k]?.artist ?? '') != lastArtist,
        );
        if (pickIdx < 0) pickIdx = 0;
        final String chosen = remaining.removeAt(pickIdx);
        spaced.add(chosen);
        lastArtist = songIndex[chosen]?.artist ?? '';
      }
      pool
        ..clear()
        ..addAll(spaced);
    }

    final List<String> result = <String>[
      if (currentKey != null) currentKey,
      ...pool,
    ];
    updateQueue(q.copyWith(
      mediaKeys: result,
      currentIndex: 0,
      shuffleEnabled: true,
    ));
  }

  /// World-first Smooth DJ Flow Sorter:
  /// Orders upcoming tracks along a coherent warm-up -> peak -> cool-down energy & BPM arc,
  /// keeping the currently playing track pinned at index 0.
  void sortBySmoothFlow({
    required String queueId,
    required Map<String, AudioDnaProfile> dnaMap,
  }) {
    final NamedQueue? q = queueById(queueId);
    if (q == null || q.mediaKeys.length <= 2) return;

    final String? currentKey = q.currentMediaKey;
    final List<String> pool = List<String>.from(q.mediaKeys);
    if (currentKey != null) {
      pool.remove(currentKey);
    }

    int scoreFor(String key) {
      final AudioDnaProfile? dna = dnaMap[key];
      if (dna == null) return 90 + (key.hashCode.abs() % 40);
      return dna.estimatedBpm + (dna.energyPercent ~/ 2);
    }

    pool.sort((String a, String b) => scoreFor(a).compareTo(scoreFor(b)));

    // Shape ascending first 60% -> peak -> smooth cool-down tail 40%
    final int pivot = (pool.length * 0.65).ceil().clamp(1, pool.length);
    final List<String> warmupAndPeak = pool.sublist(0, pivot);
    final List<String> cooldown = pool.sublist(pivot).reversed.toList();
    final List<String> ordered = <String>[
      if (currentKey != null) currentKey,
      ...warmupAndPeak,
      ...cooldown,
    ];

    updateQueue(q.copyWith(
      mediaKeys: ordered,
      currentIndex: 0,
      shuffleEnabled: false,
    ));
  }

  /// Resolves next track index respecting repeatMode and stopAfterCurrent.
  /// Returns null when playback should stop.
  int? nextIndex({bool userInitiated = false}) {
    final NamedQueue q = activeQueue;
    if (q.mediaKeys.isEmpty) return null;

    if (!userInitiated &&
        (q.stopAfterCurrent ||
            q.repeatMode == RepeatModeAdvanced.stopAfterTrack)) {
      return null;
    }

    if (!userInitiated && q.repeatMode == RepeatModeAdvanced.repeatOne) {
      return q.currentIndex;
    }

    if (q.currentIndex + 1 < q.mediaKeys.length) {
      return q.currentIndex + 1;
    }

    if (q.repeatMode == RepeatModeAdvanced.repeatAll ||
        (userInitiated && q.repeatMode == RepeatModeAdvanced.repeatOne)) {
      return 0;
    }

    return null;
  }

  int? previousIndex() {
    final NamedQueue q = activeQueue;
    if (q.mediaKeys.isEmpty) return null;
    if (q.currentIndex - 1 >= 0) return q.currentIndex - 1;
    if (q.repeatMode == RepeatModeAdvanced.repeatAll) {
      return q.mediaKeys.length - 1;
    }
    return 0;
  }

  String encodeAll() => jsonEncode(<String, dynamic>{
        'activeQueueId': _activeQueueId,
        'smartShuffleEnabled': smartShuffleEnabled,
        'smartShuffleLessPlayedFirst': smartShuffleLessPlayedFirst,
        'queues': _queues.map((NamedQueue q) => q.toJson()).toList(),
      });

  static MultiQueueManager decodeAll(String raw) {
    final Map<String, dynamic> m = jsonDecode(raw) as Map<String, dynamic>;
    final List<NamedQueue> list =
        ((m['queues'] as List<dynamic>?) ?? <dynamic>[])
            .map((dynamic e) => NamedQueue.fromJson(e as Map<String, dynamic>))
            .toList();
    final MultiQueueManager mgr = MultiQueueManager(
      initialQueues: list,
      activeId: m['activeQueueId'] as String?,
    );
    mgr.smartShuffleEnabled = (m['smartShuffleEnabled'] as bool?) ?? true;
    mgr.smartShuffleLessPlayedFirst =
        (m['smartShuffleLessPlayedFirst'] as bool?) ?? false;
    return mgr;
  }
}
