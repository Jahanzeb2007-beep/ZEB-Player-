// Disk side of ZEB Share: where the sender reads bytes from and where the receiver writes them.
// Pure Dart. The Android-specific pieces (content:// files, MediaStore) plug in through the same
// interfaces in share_native.dart.
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

import 'share_models.dart';
import 'zsp_protocol.dart';

// ---------------------------------------------------------------- reading (sender)

abstract class ShareSource {
  /// Opens an independent read handle (every stream worker opens its own, so reads never fight
  /// over one file position).
  Future<ShareReadHandle> open(ShareFile f);
}

abstract class ShareReadHandle {
  /// Reads exactly [len] bytes starting at [offset] into [buf].
  Future<void> readAt(int offset, Uint8List buf, int len);
  Future<void> close();
}

class FileShareSource implements ShareSource {
  const FileShareSource();

  @override
  Future<ShareReadHandle> open(ShareFile f) async {
    final String p = f.path.isNotEmpty ? f.path : f.uri;
    try {
      final RandomAccessFile raf = await File(p).open();
      return _FileRead(raf);
    } on FileSystemException catch (e) {
      throw ShareException(
          'io', 'cannot read ${f.name}: ${e.osError?.message ?? e.message}');
    }
  }
}

class _FileRead implements ShareReadHandle {
  _FileRead(this._raf);
  final RandomAccessFile _raf;

  @override
  Future<void> readAt(int offset, Uint8List buf, int len) async {
    await _raf.setPosition(offset);
    int got = 0;
    while (got < len) {
      final int n = await _raf.readInto(buf, got, len);
      if (n <= 0) {
        throw const ShareException('io', 'file shorter than expected');
      }
      got += n;
    }
  }

  @override
  Future<void> close() async {
    try {
      await _raf.close();
    } on Object {
      // Already closed.
    }
  }
}

// ---------------------------------------------------------------- writing (receiver)

abstract class ShareSink {
  /// Prepares the destination for [f]. [chunkCount] lets the sink validate saved progress.
  Future<ShareSinkFile> begin(ShareFile f,
      {required String senderId, required int chunkCount});

  /// Free space in bytes, or null when unknown.
  Future<int?> freeBytes() async => null;
}

abstract class ShareSinkFile {
  /// Bitmap of chunks already stored by an earlier, interrupted transfer (null = fresh start).
  Uint8List? get resumeBitmap;

  /// Name the file will end up with (after de-duplication).
  String get savedName;

  Future<void> writeAt(int offset, Uint8List data, int len);

  /// Saves the current bitmap so an interrupted transfer can resume later.
  Future<void> saveProgress(Uint8List bitmap);

  /// All bytes are in place: makes the file visible. Returns a path or content uri.
  Future<String> finish();

  /// Gives up. [keepPartial] keeps the half-written data for a later resume.
  Future<void> abort({required bool keepPartial});
}

/// Tiny async mutex: positioned writes on one file must not interleave.
class ShareLock {
  Future<void> _tail = Future<void>.value();

  Future<T> run<T>(Future<T> Function() job) {
    final Completer<T> c = Completer<T>();
    final Future<void> prev = _tail;
    _tail = c.future.then<void>((_) {}, onError: (Object _) {});
    prev.then((_) async {
      try {
        c.complete(await job());
      } on Object catch (e, s) {
        c.completeError(e, s);
      }
    });
    return c.future;
  }
}

/// Stores received files in a normal folder. Interrupted transfers keep a ".part" file plus a
/// small bitmap in a hidden ".zsp" folder, so the next try continues where it stopped.
class FileShareSink implements ShareSink {
  FileShareSink(this.dir, {this.freeSpace});

  final Directory dir;
  final Future<int?> Function()? freeSpace;

  /// Picking a free file name and renaming must be one step, or two files with the same name
  /// that finish together could overwrite each other.
  final ShareLock _names = ShareLock();

  @override
  Future<int?> freeBytes() async => freeSpace == null ? null : freeSpace!();

  static String fingerprint(String senderId, ShareFile f) => sha1
      .convert(utf8.encode('$senderId|${f.name}|${f.size}|${f.mtimeMs}'))
      .toString()
      .substring(0, 24);

  @override
  Future<ShareSinkFile> begin(ShareFile f,
      {required String senderId, required int chunkCount}) async {
    final Directory meta =
        Directory('${dir.path}${Platform.pathSeparator}.zsp');
    await meta.create(recursive: true);
    final String fp = fingerprint(senderId, f);
    final File part = File('${meta.path}${Platform.pathSeparator}$fp.part');
    final File map = File('${meta.path}${Platform.pathSeparator}$fp.map');

    Uint8List? resume;
    RandomAccessFile raf;
    try {
      if (await part.exists() &&
          await map.exists() &&
          await part.length() == f.size) {
        final Uint8List raw = await map.readAsBytes();
        if (raw.length == ((chunkCount + 7) >> 3)) resume = raw;
      }
      if (resume != null) {
        // "append" keeps the existing bytes; positioned writes still land where setPosition says.
        raf = await part.open(mode: FileMode.append);
      } else {
        raf = await part.open(mode: FileMode.write);
        if (f.size > 0) await raf.truncate(f.size);
        if (await map.exists()) await map.delete();
      }
    } on FileSystemException catch (e) {
      throw ShareException(
          'io', 'cannot create ${f.name}: ${e.osError?.message ?? e.message}');
    }
    return _FileSink(f, dir, part, map, raf, resume, _names);
  }
}

class _FileSink implements ShareSinkFile {
  _FileSink(this._file, this._dir, this._part, this._map, this._raf,
      this.resumeBitmap, this._names);

  final ShareFile _file;
  final Directory _dir;
  final File _part;
  final File _map;
  final RandomAccessFile _raf;
  final ShareLock _lock = ShareLock();
  final ShareLock _names;
  bool _closed = false;

  @override
  final Uint8List? resumeBitmap;

  String _saved = '';

  @override
  String get savedName => _saved.isEmpty ? _file.name : _saved;

  @override
  Future<void> writeAt(int offset, Uint8List data, int len) =>
      _lock.run<void>(() async {
        if (_closed) throw const ShareException('io', 'file already closed');
        await _raf.setPosition(offset);
        await _raf.writeFrom(data, 0, len);
      });

  @override
  Future<void> saveProgress(Uint8List bitmap) async {
    if (_closed) return;
    await _lock.run<void>(() async {
      await _raf.flush();
      await _map.writeAsBytes(bitmap, flush: true);
    });
  }

  Future<void> _close() => _lock.run<void>(() async {
        if (_closed) return;
        _closed = true;
        try {
          await _raf.flush();
          await _raf.close();
        } on Object {
          // Closing twice is harmless.
        }
      });

  @override
  Future<String> finish() async {
    await _close();
    late String name;
    late String target;
    await _names.run<void>(() async {
      name = _file.name;
      int n = 0;
      while (await File('${_dir.path}${Platform.pathSeparator}$name')
          .exists()) {
        n++;
        name = ZspNames.numbered(_file.name, n);
      }
      target = '${_dir.path}${Platform.pathSeparator}$name';
      await _part.rename(target);
    });
    if (await _map.exists()) await _map.delete();
    if (_file.mtimeMs > 0) {
      try {
        await File(target).setLastModified(
            DateTime.fromMillisecondsSinceEpoch(_file.mtimeMs));
      } on Object {
        // Not every file system allows it.
      }
    }
    _saved = name;
    return target;
  }

  @override
  Future<void> abort({required bool keepPartial}) async {
    await _close();
    if (!keepPartial) {
      try {
        if (await _part.exists()) await _part.delete();
        if (await _map.exists()) await _map.delete();
      } on Object {
        // Nothing more to clean.
      }
    }
  }
}
