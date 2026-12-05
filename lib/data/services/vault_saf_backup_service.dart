import 'dart:io';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;

/// Android Storage Access Framework bridge. The user chooses a folder; no broad
/// storage permission is requested and the persisted tree URI is used only for
/// the current explicit import/export operation.
class VaultSafBackupService {
  static const _channel = MethodChannel('zeb/media');

  Future<String> pickFolder() async {
    final uri = await _channel.invokeMethod<String>('pickSafFolder', {
      'mode': 'export',
    });
    if (uri == null || uri.isEmpty) throw StateError('No folder was selected.');
    return uri;
  }

  Future<void> exportDirectory(Directory source, String treeUri) async {
    final ok = await _channel.invokeMethod<bool>('exportFolderToSaf', {
      'localPath': source.path,
      'treeUri': treeUri,
    });
    if (ok != true)
      throw StateError('Android could not export the selected backup folder.');
  }

  Future<Directory> importDirectory(String treeUri) async {
    final temp = await getTemporaryDirectory();
    final destination = Directory(
      p.join(
        temp.path,
        'zeb_saf_import_${DateTime.now().microsecondsSinceEpoch}',
      ),
    );
    final path = await _channel.invokeMethod<String>('importSafFolder', {
      'treeUri': treeUri,
      'localPath': destination.path,
    });
    if (path == null) throw StateError('Could not import the selected folder.');
    return Directory(path);
  }
}
