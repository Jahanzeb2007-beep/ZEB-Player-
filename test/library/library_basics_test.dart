import 'package:flutter_test/flutter_test.dart';
import 'package:zeb_player/features/library/folder_card.dart';
import 'package:zeb_player/features/library/library_screen.dart';

void main() {
  group('folder colour', () {
    const allowed = <double>[28, 8, 330, 275, 225, 190, 150, 45];

    test('the same folder name always gets the same colour', () {
      expect(FolderCard.hueFor('Movies'), FolderCard.hueFor('Movies'));
      expect(
        FolderCard.hueFor('WhatsApp Video'),
        FolderCard.hueFor('WhatsApp Video'),
      );
    });

    test('colour is always one of the eight chosen hues', () {
      for (final n in [
        '',
        'a',
        'Movies',
        'Download',
        'Camera',
        'اردو فولڈر',
        'ZEB Player',
        'x' * 500,
      ]) {
        expect(allowed, contains(FolderCard.hueFor(n)), reason: n);
      }
    });

    test('different names are spread over several colours', () {
      final hues = {
        for (var i = 0; i < 40; i++) FolderCard.hueFor('Folder $i'),
      };
      expect(hues.length, greaterThan(3));
    });
  });

  group('video size text', () {
    test('unknown or zero size shows nothing', () {
      expect(VideoList.sizeText(0), '');
      expect(VideoList.sizeText(-5), '');
    });

    test('megabytes keep one decimal below 100 MB and none above', () {
      expect(VideoList.sizeText(5 * 1024 * 1024), '5.0 MB');
      expect(VideoList.sizeText(150 * 1024 * 1024), '150 MB');
    });

    test('gigabytes show two decimals', () {
      expect(VideoList.sizeText(2 * 1024 * 1024 * 1024), '2.00 GB');
    });
  });
}
