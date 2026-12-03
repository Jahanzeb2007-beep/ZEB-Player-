import 'package:flutter_test/flutter_test.dart';
import 'package:zeb_player/features/music/domain/models/music_models.dart';
import 'package:zeb_player/features/music/domain/services/queue_manager.dart';

void main() {
  test('Supports up to 20 independent queues and resumes each cursor', () {
    final MultiQueueManager mgr = MultiQueueManager();
    for (int i = 1; i <= 22; i++) {
      mgr.createOrReplaceQueue(
        id: 'q_$i',
        name: 'Queue $i',
        mediaKeys: <String>['a_$i', 'b_$i', 'c_$i'],
        startIndex: 1,
      );
    }
    expect(mgr.queues.length, MultiQueueManager.maxQueues);
    expect(mgr.activeQueue.currentIndex, 1);
  });

  test('Multi-select reorder moves selected tracks together', () {
    final MultiQueueManager mgr = MultiQueueManager();
    mgr.createOrReplaceQueue(
      id: 'q1',
      name: 'Test',
      mediaKeys: <String>['s0', 's1', 's2', 's3', 's4'],
      startIndex: 2, // s2
    );
    mgr.reorderMulti(
      queueId: 'q1',
      selectedIndices: <int>[1, 3],
      targetIndex: 0,
    );
    expect(mgr.activeQueue.mediaKeys, <String>['s1', 's3', 's0', 's2', 's4']);
    expect(mgr.activeQueue.currentMediaKey, 's2');
  });

  test('Smart shuffle spaces same-artist tracks apart', () {
    final MultiQueueManager mgr = MultiQueueManager();
    final Map<String, SongItem> index = <String, SongItem>{
      'a1': const SongItem(
          mediaKey: 'a1',
          uri: '',
          path: '',
          fileName: '',
          folderPath: '',
          folderName: '',
          title: '1',
          artist: 'ArtistA'),
      'a2': const SongItem(
          mediaKey: 'a2',
          uri: '',
          path: '',
          fileName: '',
          folderPath: '',
          folderName: '',
          title: '2',
          artist: 'ArtistA'),
      'b1': const SongItem(
          mediaKey: 'b1',
          uri: '',
          path: '',
          fileName: '',
          folderPath: '',
          folderName: '',
          title: '3',
          artist: 'ArtistB'),
      'c1': const SongItem(
          mediaKey: 'c1',
          uri: '',
          path: '',
          fileName: '',
          folderPath: '',
          folderName: '',
          title: '4',
          artist: 'ArtistC'),
    };
    mgr.createOrReplaceQueue(
      id: 'q',
      name: 'Q',
      mediaKeys: <String>['a1', 'a2', 'b1', 'c1'],
    );
    mgr.shuffleQueue(queueId: 'q', songIndex: index, seed: 42);
    final List<String> keys = mgr.activeQueue.mediaKeys;
    expect(keys.first, 'a1');
    expect(index[keys[1]]!.artist, isNot('ArtistA'));
  });

  test('Stop after this song halts natural advance', () {
    final MultiQueueManager mgr = MultiQueueManager();
    mgr.createOrReplaceQueue(
      id: 'q',
      name: 'Q',
      mediaKeys: <String>['s1', 's2'],
    );
    mgr.updateQueue(mgr.activeQueue.copyWith(stopAfterCurrent: true));
    expect(mgr.nextIndex(userInitiated: false), isNull);
    expect(mgr.nextIndex(userInitiated: true), 1);
  });
}
