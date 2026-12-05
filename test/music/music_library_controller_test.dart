import 'package:flutter_test/flutter_test.dart';
import 'package:zeb_player/features/music/controller/music_library_controller.dart';
import 'package:zeb_player/features/music/domain/models/music_models.dart';

void main() {
  test('a new library is empty and shows no songs', () {
    final MusicLibraryController c = MusicLibraryController();
    addTearDown(c.dispose);
    expect(c.allSongs, isEmpty);
    expect(c.visibleSongs, isEmpty);
    expect(c.isScanning, isFalse);
    expect(c.showHidden, isFalse);
    expect(c.searchQuery, '');
    expect(c.sortField, MusicSortField.title);
    expect(c.sortAscending, isTrue);
  });

  test(
    'search, sort and hidden-songs choices are remembered and tell the screen',
    () {
      final MusicLibraryController c = MusicLibraryController();
      addTearDown(c.dispose);
      int changes = 0;
      c.addListener(() => changes++);

      c.setSearchQuery('abc');
      expect(c.searchQuery, 'abc');

      c.setSort(MusicSortField.artist);
      expect(c.sortField, MusicSortField.artist);
      expect(c.sortAscending, isTrue);

      // Choosing the same field again flips the direction.
      c.setSort(MusicSortField.artist);
      expect(c.sortAscending, isFalse);

      c.setSort(MusicSortField.album, ascending: false);
      expect(c.sortField, MusicSortField.album);
      expect(c.sortAscending, isFalse);

      c.setShowHidden(true);
      expect(c.showHidden, isTrue);

      expect(changes, 5);
    },
  );

  test('cancelling a scan that never started is harmless', () {
    final MusicLibraryController c = MusicLibraryController();
    addTearDown(c.dispose);
    c.cancelScan();
    expect(c.isScanning, isFalse);
  });
}
