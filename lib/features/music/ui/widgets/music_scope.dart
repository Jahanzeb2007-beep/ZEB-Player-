// =============================================================================
// ZEB Music Module — Scope & Artwork Thumbnail Widget (Plain Flutter)
// =============================================================================

import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:zeb_player/data/services/music_channel.dart';
import '../../controller/music_library_controller.dart';
import '../../controller/music_player_controller.dart';
import '../../domain/models/music_models.dart';
import '../../domain/services/artwork_cache.dart';

class MusicScope extends InheritedWidget {
  final MusicLibraryController library;
  final MusicPlayerController player;

  const MusicScope({
    super.key,
    required this.library,
    required this.player,
    required super.child,
  });

  // Pages opened with Navigator.push (Now Playing, Queues, Equalizer, DJ Deck ...) live ABOVE the
  // Music tab, so the scope is not in their widget tree. They use these two controllers instead.
  static MusicLibraryController? _fallbackLibrary;
  static MusicPlayerController? _fallbackPlayer;

  static void register(
    MusicLibraryController library,
    MusicPlayerController player,
  ) {
    _fallbackLibrary = library;
    _fallbackPlayer = player;
  }

  static void unregister(MusicPlayerController player) {
    if (identical(_fallbackPlayer, player)) {
      _fallbackLibrary = null;
      _fallbackPlayer = null;
    }
  }

  static MusicScope of(BuildContext context) {
    final MusicScope? scope = context
        .dependOnInheritedWidgetOfExactType<MusicScope>();
    if (scope != null) return scope;
    final MusicLibraryController? library = _fallbackLibrary;
    final MusicPlayerController? player = _fallbackPlayer;
    if (library != null && player != null) {
      return MusicScope(
        library: library,
        player: player,
        child: const SizedBox.shrink(),
      );
    }
    throw FlutterError('MusicScope not found in widget tree');
  }

  /// A page opened with Navigator.push lives ABOVE the Music tab, so it cannot see this scope by itself.
  /// This route carries the two controllers INTO the new page, taken from the page that opens it, so
  /// Now Playing, Queues, Equalizer, DJ Deck ... always find them (no global variable involved).
  static MaterialPageRoute<T> route<T>(BuildContext context, Widget page) {
    final MusicScope scope = MusicScope.of(context);
    final MusicLibraryController library = scope.library;
    final MusicPlayerController player = scope.player;
    return MaterialPageRoute<T>(
      builder: (BuildContext _) =>
          MusicScope(library: library, player: player, child: page),
    );
  }

  @override
  bool updateShouldNotify(MusicScope oldWidget) =>
      library != oldWidget.library || player != oldWidget.player;
}

class SongArtworkThumb extends StatefulWidget {
  final SongItem song;
  final ArtworkThumbnailCache cache;
  final double size;
  final double radius;

  const SongArtworkThumb({
    super.key,
    required this.song,
    required this.cache,
    this.size = 48,
    this.radius = 8,
  });

  @override
  State<SongArtworkThumb> createState() => _SongArtworkThumbState();
}

class _SongArtworkThumbState extends State<SongArtworkThumb> {
  Uint8List? _bytes;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  @override
  void didUpdateWidget(SongArtworkThumb oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.song.mediaKey != widget.song.mediaKey) {
      unawaited(_load());
    }
  }

  Future<void> _load() async {
    final Uint8List? cached = widget.cache.get(widget.song.mediaKey);
    if (cached != null) {
      if (mounted) setState(() => _bytes = cached);
      return;
    }
    if (_loading) return;
    _loading = true;
    final Uint8List? fetched = await MusicChannel.getAlbumArtBytes(
      uri: widget.song.uri,
      path: widget.song.path,
      maxSize: (widget.size * 2).round().clamp(96, 512),
    );
    _loading = false;
    if (fetched != null && fetched.isNotEmpty) {
      widget.cache.put(widget.song.mediaKey, fetched);
      if (mounted) setState(() => _bytes = fetched);
    } else if (mounted) {
      setState(() => _bytes = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme cs = Theme.of(context).colorScheme;
    return ClipRRect(
      borderRadius: BorderRadius.circular(widget.radius),
      child: Container(
        width: widget.size,
        height: widget.size,
        color: cs.surfaceContainerHighest,
        child: _bytes != null
            ? Image.memory(
                _bytes!,
                fit: BoxFit.cover,
                gaplessPlayback: true,
                cacheWidth: (widget.size * 2).round(),
              )
            : Icon(
                Icons.music_note_rounded,
                color: cs.onSurfaceVariant,
                size: widget.size * 0.48,
              ),
      ),
    );
  }
}

String formatDurationMs(int ms) {
  if (ms <= 0) return '0:00';
  final int totalSeconds = ms ~/ 1000;
  final int hours = totalSeconds ~/ 3600;
  final int minutes = (totalSeconds % 3600) ~/ 60;
  final int seconds = totalSeconds % 60;
  if (hours > 0) {
    return '$hours:${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }
  return '$minutes:${seconds.toString().padLeft(2, '0')}';
}
