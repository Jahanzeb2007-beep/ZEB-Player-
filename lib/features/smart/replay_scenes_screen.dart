import 'dart:async';
import 'dart:collection';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'replay_store.dart';
import 'replay_tracker.dart';

class ReplayScenesText {
  static const String title = 'My Replayed Scenes';
  static const String clearAll = 'Clear all';
  static const String emptyTitle = 'No replayed scenes yet';
  static const String emptyMessage =
      'Scenes you replay will appear here.';
  static const String rename = 'Rename';
  static const String delete = 'Delete';
  static const String cancel = 'Cancel';
  static const String save = 'Save';
  static const String confirmDeleteTitle = 'Delete scene?';
  static const String confirmDeleteMessage =
      'This scene will be removed from your replay list.';
  static const String confirmClearTitle = 'Clear all scenes?';
  static const String confirmClearMessage =
      'This will permanently remove all saved replay scenes.';
  static const String nameLabel = 'Scene name';
  static const String defaultSceneTitle = 'Replayed scene';
  static const String unknownVideo = 'Unknown video';
  static const String thumbnailUnavailable = 'Thumbnail unavailable';
  static const String clearFailed = 'Could not clear replay scenes.';
  static const String updateFailed = 'Could not update replay scenes.';
  static const String deleteFailed = 'Could not delete replay scene.';
}

class ReplayScenesScreen extends StatefulWidget {
  const ReplayScenesScreen({
    super.key,
    required this.onOpen,
  });

  final ValueChanged<ReplayMoment> onOpen;

  @override
  State<ReplayScenesScreen> createState() => _ReplayScenesScreenState();
}

class _ReplayScenesScreenState extends State<ReplayScenesScreen> {
  List<ReplayMoment> _moments = <ReplayMoment>[];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    unawaited(_loadMoments());
  }

  Future<void> _loadMoments() async {
    final List<ReplayMoment> loaded = await ReplayStore.list();
    loaded.sort(
      (ReplayMoment a, ReplayMoment b) =>
          b.createdMs.compareTo(a.createdMs),
    );

    if (!mounted) return;

    setState(() {
      _moments = loaded;
      _loading = false;
    });
  }

  Map<String, List<ReplayMoment>> _groupMoments() {
    final Map<String, List<ReplayMoment>> groups =
        <String, List<ReplayMoment>>{};

    for (final ReplayMoment moment in _moments) {
      final String name = moment.videoName.trim().isEmpty
          ? ReplayScenesText.unknownVideo
          : moment.videoName.trim();

      groups.putIfAbsent(name, () => <ReplayMoment>[]).add(moment);
    }

    return groups;
  }

  Future<void> _renameMoment(ReplayMoment moment) async {
    final TextEditingController controller =
        TextEditingController(text: moment.title);

    final String? result = await showDialog<String>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: const Text(ReplayScenesText.rename),
          content: TextField(
            controller: controller,
            autofocus: true,
            maxLength: 80,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: ReplayScenesText.nameLabel,
            ),
            onSubmitted: (String value) {
              Navigator.of(dialogContext).pop(value.trim());
            },
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text(ReplayScenesText.cancel),
            ),
            FilledButton(
              onPressed: () =>
                  Navigator.of(dialogContext).pop(controller.text.trim()),
              child: const Text(ReplayScenesText.save),
            ),
          ],
        );
      },
    );

    controller.dispose();

    if (result == null || result.trim().isEmpty) return;

    try {
      await ReplayStore.rename(moment.id, result.trim());
      await _loadMoments();
    } on Object catch (_) {
      _showMessage(ReplayScenesText.updateFailed);
    }
  }

  Future<void> _deleteMoment(ReplayMoment moment) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: const Text(ReplayScenesText.confirmDeleteTitle),
          content: const Text(ReplayScenesText.confirmDeleteMessage),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text(ReplayScenesText.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text(ReplayScenesText.delete),
            ),
          ],
        );
      },
    );

    if (confirmed != true) return;

    try {
      await ReplayStore.delete(moment.id);
      await _loadMoments();
    } on Object catch (_) {
      _showMessage(ReplayScenesText.deleteFailed);
    }
  }

  Future<void> _clearAll() async {
    if (_moments.isEmpty) return;

    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: const Text(ReplayScenesText.confirmClearTitle),
          content: const Text(ReplayScenesText.confirmClearMessage),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text(ReplayScenesText.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text(ReplayScenesText.clearAll),
            ),
          ],
        );
      },
    );

    if (confirmed != true) return;

    try {
      await ReplayStore.clearAll();
      await _loadMoments();
    } on Object catch (_) {
      _showMessage(ReplayScenesText.clearFailed);
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  String _formatTime(int milliseconds) {
    final int totalSeconds = milliseconds < 0 ? 0 : milliseconds ~/ 1000;
    final int minutes = totalSeconds ~/ 60;
    final int seconds = totalSeconds % 60;

    return '${minutes.toString().padLeft(2, '0')}:'
        '${seconds.toString().padLeft(2, '0')}';
  }

  String _formatRange(ReplayMoment moment) {
    return '${_formatTime(moment.startMs)} - '
        '${_formatTime(moment.endMs)}';
  }

  String _formatDate(int milliseconds) {
    if (milliseconds <= 0) return '';

    final DateTime date =
        DateTime.fromMillisecondsSinceEpoch(milliseconds);
    final String day = date.day.toString().padLeft(2, '0');
    final String month = date.month.toString().padLeft(2, '0');
    return '$day/$month/${date.year}';
  }

  void _showMomentMenu(ReplayMoment moment) {
    unawaited(showModalBottomSheet<void>(
      context: context,
      builder: (BuildContext sheetContext) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              ListTile(
                leading: const Icon(Icons.edit_outlined),
                title: const Text(ReplayScenesText.rename),
                minVerticalPadding: 14,
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  unawaited(_renameMoment(moment));
                },
              ),
              ListTile(
                leading: const Icon(Icons.delete_outline),
                title: const Text(ReplayScenesText.delete),
                minVerticalPadding: 14,
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  unawaited(_deleteMoment(moment));
                },
              ),
            ],
          ),
        );
      },
    ));
  }

  @override
  Widget build(BuildContext context) {
    final Map<String, List<ReplayMoment>> groups = _groupMoments();
    final List<Widget> children = <Widget>[];

    for (final MapEntry<String, List<ReplayMoment>> group
        in groups.entries) {
      children.add(
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
          child: Text(
            group.key,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
          ),
        ),
      );

      for (final ReplayMoment moment in group.value) {
        children.add(
          _ReplayMomentTile(
            key: ValueKey<String>(moment.id),
            moment: moment,
            timeRange: _formatRange(moment),
            createdDate: _formatDate(moment.createdMs),
            onTap: () => widget.onOpen(moment),
            onLongPress: () => _showMomentMenu(moment),
            onMenuTap: () => _showMomentMenu(moment),
          ),
        );
      }
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text(ReplayScenesText.title),
        actions: <Widget>[
          IconButton(
            tooltip: ReplayScenesText.clearAll,
            onPressed: _moments.isEmpty ? null : _clearAll,
            icon: const Icon(Icons.delete_sweep_outlined),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _moments.isEmpty
              ? _buildEmptyState(context)
              : ListView(
                  padding: const EdgeInsets.only(bottom: 24),
                  children: children,
                ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(
              Icons.video_library_outlined,
              size: 56,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
            const SizedBox(height: 16),
            Text(
              ReplayScenesText.emptyTitle,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Text(
              ReplayScenesText.emptyMessage,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ],
        ),
      ),
    );
  }
}

class _ReplayMomentTile extends StatelessWidget {
  const _ReplayMomentTile({
    super.key,
    required this.moment,
    required this.timeRange,
    required this.createdDate,
    required this.onTap,
    required this.onLongPress,
    required this.onMenuTap,
  });

  final ReplayMoment moment;
  final String timeRange;
  final String createdDate;
  final VoidCallback onTap;
  final VoidCallback onLongPress;
  final VoidCallback onMenuTap;

  @override
  Widget build(BuildContext context) {
    final String title = moment.title.trim().isEmpty
        ? ReplayScenesText.defaultSceneTitle
        : moment.title.trim();

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(
            children: <Widget>[
              _ReplayThumbnail(
                uri: moment.videoUri,
                timeMs: moment.startMs,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      timeRange,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    if (createdDate.isNotEmpty) ...<Widget>[
                      const SizedBox(height: 4),
                      Text(
                        createdDate,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant,
                            ),
                      ),
                    ],
                  ],
                ),
              ),
              IconButton(
                tooltip: ReplayScenesText.rename,
                onPressed: onMenuTap,
                icon: const Icon(Icons.more_vert),
                constraints: const BoxConstraints(
                  minWidth: 48,
                  minHeight: 48,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ReplayThumbnail extends StatefulWidget {
  const _ReplayThumbnail({
    required this.uri,
    required this.timeMs,
  });

  final String uri;
  final int timeMs;

  @override
  State<_ReplayThumbnail> createState() => _ReplayThumbnailState();
}

class _ReplayThumbnailState extends State<_ReplayThumbnail> {
  _ThumbnailRequest? _request;
  Uint8List? _bytes;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant _ReplayThumbnail oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.uri != widget.uri || oldWidget.timeMs != widget.timeMs) {
      _request?.cancel();
      _bytes = null;
      _load();
    }
  }

  void _load() {
    if (widget.uri.isEmpty) return;

    final _ThumbnailRequest request =
        _ThumbnailLoader.request(widget.uri, widget.timeMs);
    _request = request;

    unawaited(request.future.then((Uint8List? bytes) {
      if (!mounted || request.isCancelled || _request != request) return;

      setState(() {
        _bytes = bytes;
      });
    }));
  }

  @override
  void dispose() {
    _request?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final Widget child = _bytes == null
        ? Icon(
            Icons.movie_outlined,
            size: 30,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          )
        : Image.memory(
            _bytes!,
            fit: BoxFit.cover,
            gaplessPlayback: true,
            errorBuilder: (_, __, ___) => Icon(
              Icons.movie_outlined,
              size: 30,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          );

    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: SizedBox(
        width: 112,
        child: AspectRatio(
          aspectRatio: 16 / 9,
          child: ColoredBox(
            color: Theme.of(context).colorScheme.surfaceContainerHighest,
            child: child,
          ),
        ),
      ),
    );
  }
}

class _ThumbnailRequest {
  _ThumbnailRequest(this.uri, this.timeMs);

  final String uri;
  final int timeMs;
  final Completer<Uint8List?> _completer = Completer<Uint8List?>();

  bool isCancelled = false;
  bool isRunning = false;

  Future<Uint8List?> get future => _completer.future;

  void cancel() {
    if (isCancelled) return;
    isCancelled = true;

    if (!_completer.isCompleted) {
      _completer.complete(null);
    }

    _ThumbnailLoader.cancel(this);
  }

  void complete(Uint8List? bytes) {
    if (!_completer.isCompleted) {
      _completer.complete(bytes);
    }
  }
}

class _ThumbnailLoader {
  static const MethodChannel _channel = MethodChannel('zeb/media');
  static const int _maxActive = 3;
  static const int _maxCacheItems = 60;

  static int _activeCount = 0;
  static final List<_ThumbnailRequest> _queue =
      <_ThumbnailRequest>[];
  static final LinkedHashMap<String, Uint8List> _cache =
      LinkedHashMap<String, Uint8List>();

  static _ThumbnailRequest request(String uri, int timeMs) {
    final _ThumbnailRequest request = _ThumbnailRequest(uri, timeMs);
    final String key = _cacheKey(uri, timeMs);
    final Uint8List? cached = _cache.remove(key);

    if (cached != null) {
      _cache[key] = cached;
      request.complete(cached);
      return request;
    }

    _queue.add(request);
    _pump();
    return request;
  }

  static void cancel(_ThumbnailRequest request) {
    _queue.remove(request);
    _pump();
  }

  static String _cacheKey(String uri, int timeMs) => '$uri|$timeMs';

  static void _pump() {
    while (_activeCount < _maxActive && _queue.isNotEmpty) {
      final _ThumbnailRequest request = _queue.removeAt(0);

      if (request.isCancelled) continue;

      request.isRunning = true;
      _activeCount++;
      unawaited(_loadOne(request));
    }
  }

  static Future<void> _loadOne(_ThumbnailRequest request) async {
    Uint8List? bytes;

    try {
      final Uint8List? result = await _channel.invokeMethod<Uint8List>(
        'thumb',
        <String, Object>{
          'uri': request.uri,
          'w': 320,
          'h': 180,
          'timeMs': request.timeMs,
        },
      );

      if (result != null && result.isNotEmpty && !request.isCancelled) {
        bytes = result;
        _addToCache(_cacheKey(request.uri, request.timeMs), result);
      }
    } on PlatformException {
      bytes = null;
    } on MissingPluginException {
      bytes = null;
    } on Object catch (_) {
      bytes = null;
    } finally {
      request.isRunning = false;
      _activeCount = (_activeCount - 1).clamp(0, _maxActive);

      if (!request.isCancelled) {
        request.complete(bytes);
      }

      _pump();
    }
  }

  static void _addToCache(String key, Uint8List bytes) {
    _cache.remove(key);
    _cache[key] = bytes;

    while (_cache.length > _maxCacheItems) {
      _cache.remove(_cache.keys.first);
    }
  }
}
