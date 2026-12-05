import 'package:flutter_test/flutter_test.dart';
import 'package:zeb_player/features/streaming/channel_watcher.dart';

void main() {
  test(
    'a channel is hidden after two failed checks in a row, not after one',
    () async {
      final Set<String> down = <String>{'b'};
      final List<Set<String>> changes = <Set<String>>[];
      final ChannelWatcher w = ChannelWatcher(
        check: (String id) async => !down.contains(id),
        onChange: changes.add,
      );
      w.start(<String>['a', 'b', 'c'], alive: <String>['a', 'b', 'c']);
      await w.tick();
      expect(w.aliveIds, <String>{
        'a',
        'b',
        'c',
      }, reason: 'one failure is not enough');
      expect(changes, isEmpty);
      await w.tick();
      expect(w.aliveIds, <String>{'a', 'c'});
      expect(changes.length, 1);
      w.stop();
    },
  );

  test('a hidden channel comes back by itself when it answers again', () async {
    final Set<String> down = <String>{'a'};
    final ChannelWatcher w = ChannelWatcher(
      check: (String id) async => !down.contains(id),
      onChange: (_) {},
    );
    w.start(<String>['a', 'b'], alive: <String>['b']);
    expect(w.aliveIds, <String>{'b'});
    await w.tick();
    expect(w.aliveIds, <String>{'b'});
    down.clear();
    await w.tick();
    expect(w.aliveIds, <String>{'a', 'b'});
    w.stop();
  });

  test('a check that throws counts as a failure and never crashes', () async {
    final ChannelWatcher w = ChannelWatcher(
      check: (String id) async => throw StateError('boom'),
      onChange: (_) {},
      failuresToHide: 1,
    );
    w.start(<String>['a'], alive: <String>['a']);
    await w.tick();
    expect(w.aliveIds, isEmpty);
    w.stop();
  });

  test(
    'every tick checks at most maxPerTick channels, going round and round',
    () async {
      final List<String> asked = <String>[];
      final ChannelWatcher w = ChannelWatcher(
        check: (String id) async {
          asked.add(id);
          return true;
        },
        onChange: (_) {},
        maxPerTick: 2,
        concurrency: 1,
      );
      w.start(
        <String>['a', 'b', 'c', 'd', 'e'],
        alive: <String>['a', 'b', 'c', 'd', 'e'],
      );
      await w.tick();
      expect(asked, <String>['a', 'b']);
      await w.tick();
      expect(asked, <String>['a', 'b', 'c', 'd']);
      await w.tick();
      expect(asked, <String>['a', 'b', 'c', 'd', 'e', 'a']);
      w.stop();
    },
  );

  test('ticks never overlap and nothing runs after stop', () async {
    int running = 0, most = 0, calls = 0;
    final ChannelWatcher w = ChannelWatcher(
      check: (String id) async {
        calls++;
        running++;
        if (running > most) most = running;
        await Future<void>.delayed(const Duration(milliseconds: 20));
        running--;
        return true;
      },
      onChange: (_) {},
      concurrency: 1,
    );
    w.start(<String>['a', 'b'], alive: <String>['a', 'b']);
    final Future<void> first = w.tick();
    final Future<void> second = w.tick(); // ignored: the first is still busy
    await Future.wait(<Future<void>>[first, second]);
    expect(calls, 2);
    expect(most, 1);
    w.stop();
    await w.tick();
    expect(calls, 2);
  });

  test('the timer really ticks by itself', () async {
    int calls = 0;
    final ChannelWatcher w = ChannelWatcher(
      check: (String id) async {
        calls++;
        return true;
      },
      onChange: (_) {},
      interval: const Duration(milliseconds: 30),
    );
    w.start(<String>['a'], alive: <String>['a']);
    await Future<void>.delayed(const Duration(milliseconds: 200));
    w.stop();
    expect(calls >= 3, isTrue);
  });
}
