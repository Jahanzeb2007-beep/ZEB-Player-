import 'package:flutter_test/flutter_test.dart';
import 'package:zeb_player/features/vault/vault_item_kind.dart';

void main() {
  test('old rows (type "video") and unknown labels are treated as video', () {
    expect(vaultKindOf('video'), VaultKind.video);
    expect(vaultKindOf(''), VaultKind.video);
    expect(vaultKindOf('something-new'), VaultKind.video);
  });

  test('songs and images are recognised, in any letter case', () {
    expect(vaultKindOf('audio'), VaultKind.audio);
    expect(vaultKindOf('Song'), VaultKind.audio);
    expect(vaultKindOf('IMAGE'), VaultKind.image);
    expect(vaultKindOf('photo'), VaultKind.image);
  });

  test('the saved label round-trips', () {
    for (final k in VaultKind.values) {
      expect(vaultKindOf(vaultTypeLabel(k)), k);
    }
  });

  test('each kind is restored to its own gallery folder', () {
    expect(vaultRestoreFolder(VaultKind.video), 'Movies/ZEB Player');
    expect(vaultRestoreFolder(VaultKind.audio), 'Music/ZEB Player');
    expect(vaultRestoreFolder(VaultKind.image), 'Pictures/ZEB Player');
  });

  test('size text', () {
    expect(vaultSizeText(0), '0 KB');
    expect(vaultSizeText(512), '512 B');
    expect(vaultSizeText(2048), '2 KB');
    expect(vaultSizeText(5 * 1024 * 1024), '5.0 MB');
    expect(vaultSizeText(3 * 1024 * 1024 * 1024), '3.00 GB');
  });
}
