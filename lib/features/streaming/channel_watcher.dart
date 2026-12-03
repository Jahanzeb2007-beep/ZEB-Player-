import 'dart:async';

/// Re-checks the channels on a timer so the list stays true while the screen is open:
///  * a channel that fails [failuresToHide] checks in a row is hidden (broken or bad link),
///  * a hidden channel that answers again comes back by itself.
///
/// Every tick checks at most [maxPerTick] channels, going round-robin, so a long list never
/// floods the network or the battery; with the current list every channel is re-checked on every
/// tick (every [interval], 30 seconds by default). Ticks never overlap: a slow check just delays
/// the next one.
///
/// Pure Dart (works on channel ids), so it can be unit-tested without Flutter.
class ChannelWatcher {
  ChannelWatcher({
    required this.check,
    required this.onChange,
    this.interval = const Duration(seconds: 30),
    this.failuresToHide = 2,
    this.maxPerTick = 40,
    this.concurrency = 4,
  })  : assert(failuresToHide >= 1),
        assert(maxPerTick >= 1),
        assert(concurrency >= 1);

  /// Returns true when the channel answers like a real stream right now.
  final Future<bool> Function(String id) check;

  /// Called with the ids that are alive after a change.
  final void Function(Set<String> aliveIds) onChange;
  final Duration interval;
  final int failuresToHide;
  final int maxPerTick;
  final int concurrency;

  final List<String> _ids = [];
  final Map<String, int> _failures = {};
  Timer? _timer;
  bool _busy = false;
  bool _stopped = false;
  int _cursor = 0;

  Set<String> get aliveIds => {
        for (final id in _ids)
          if ((_failures[id] ?? 0) < failuresToHide) id
      };
  bool get running => _timer != null && !_stopped;

  /// [alive] = the channels that passed the first check; every other id starts as hidden.
  void start(Iterable<String> all, {required Iterable<String> alive}) {
    stop();
    _stopped = false;
    _ids
      ..clear()
      ..addAll(all);
    _failures.clear();
    final ok = alive.toSet();
    for (final id in _ids) {
      _failures[id] = ok.contains(id) ? 0 : failuresToHide;
    }
    _cursor = 0;
    _timer = Timer.periodic(interval, (_) => tick());
  }

  void stop() {
    _stopped = true;
    _timer?.cancel();
    _timer = null;
  }

  /// One round of checks. Public so tests and "pull to refresh" can call it directly.
  Future<void> tick() async {
    if (_busy || _stopped || _ids.isEmpty) return;
    _busy = true;
    try {
      final before = aliveIds;
      final take = _ids.length < maxPerTick ? _ids.length : maxPerTick;
      final batch = <String>[
        for (var i = 0; i < take; i++) _ids[(_cursor + i) % _ids.length]
      ];
      _cursor = (_cursor + take) % _ids.length;

      var next = 0;
      Future<void> worker() async {
        while (!_stopped) {
          final i = next++;
          if (i >= batch.length) return;
          final id = batch[i];
          bool ok;
          try {
            ok = await check(id);
          } catch (_) {
            ok = false;
          }
          if (_stopped) return;
          _failures[id] = ok ? 0 : (_failures[id] ?? 0) + 1;
        }
      }

      await Future.wait(List.generate(concurrency, (_) => worker()));
      if (_stopped) return;
      final after = aliveIds;
      if (before.length != after.length || !before.containsAll(after))
        onChange(after);
    } finally {
      _busy = false;
    }
  }
}
