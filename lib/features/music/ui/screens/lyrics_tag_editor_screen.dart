// =============================================================================
// ZEB Music Module — Tag Editor + (Single & Batch), Mojibake Fixer, and
// Tap-to-Time Synced Lyrics (.lrc) Creator.
// Preview before writing + automatic 30-day undo history.
// =============================================================================

import 'package:flutter/material.dart';
import '../../controller/music_library_controller.dart';
import '../../controller/music_player_controller.dart';
import '../../domain/models/music_models.dart';
import '../../domain/services/lrc_parser.dart';
import '../../domain/services/mojibake_detector.dart';
import '../../domain/services/music_strings.dart';
import '../widgets/music_scope.dart';

class LyricsTagEditorScreen extends StatefulWidget {
  final List<SongItem> songs;
  final bool openLyricsTab;

  const LyricsTagEditorScreen({
    super.key,
    required this.songs,
    this.openLyricsTab = false,
  });

  @override
  State<LyricsTagEditorScreen> createState() => _LyricsTagEditorScreenState();
}

class _LyricsTagEditorScreenState extends State<LyricsTagEditorScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;
  late final TextEditingController _titleCtrl;
  late final TextEditingController _artistCtrl;
  late final TextEditingController _albumCtrl;
  late final TextEditingController _albumArtistCtrl;
  late final TextEditingController _genreCtrl;
  late final TextEditingController _composerCtrl;
  late final TextEditingController _yearCtrl;
  late final TextEditingController _trackCtrl;
  late final TextEditingController _discCtrl;
  late final TextEditingController _commentCtrl;
  late final TextEditingController _lyricsCtrl;

  // Tap-to-time sync state
  List<LyricLine> _syncLines = <LyricLine>[];
  int _syncCursor = 0;
  bool _saving = false;

  bool get _isBatch => widget.songs.length > 1;
  SongItem get _first => widget.songs.first;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(
      length: 2,
      vsync: this,
      initialIndex: widget.openLyricsTab ? 1 : 0,
    );
    _titleCtrl = TextEditingController(text: _isBatch ? '' : _first.title);
    _artistCtrl = TextEditingController(text: _isBatch ? '' : _first.artist);
    _albumCtrl = TextEditingController(text: _isBatch ? '' : _first.album);
    _albumArtistCtrl = TextEditingController(
      text: _isBatch ? '' : _first.albumArtist,
    );
    _genreCtrl = TextEditingController(text: _isBatch ? '' : _first.genre);
    _composerCtrl = TextEditingController(
      text: _isBatch ? '' : _first.composer,
    );
    _yearCtrl = TextEditingController(
      text: _isBatch || _first.year == 0 ? '' : _first.year.toString(),
    );
    _trackCtrl = TextEditingController(
      text: _isBatch || _first.trackNo == 0 ? '' : _first.trackNo.toString(),
    );
    _discCtrl = TextEditingController(
      text: _isBatch ? '' : _first.discNo.toString(),
    );
    _commentCtrl = TextEditingController(text: _isBatch ? '' : _first.comment);
    _lyricsCtrl = TextEditingController(
      text: _isBatch ? '' : _first.embeddedLyrics,
    );
    _rebuildSyncLines();
  }

  void _rebuildSyncLines() {
    final LyricsDocument doc = LrcParser.parse(_lyricsCtrl.text);
    _syncLines = List<LyricLine>.from(doc.lines);
    _syncCursor = 0;
  }

  @override
  void dispose() {
    _tabs.dispose();
    _titleCtrl.dispose();
    _artistCtrl.dispose();
    _albumCtrl.dispose();
    _albumArtistCtrl.dispose();
    _genreCtrl.dispose();
    _composerCtrl.dispose();
    _yearCtrl.dispose();
    _trackCtrl.dispose();
    _discCtrl.dispose();
    _commentCtrl.dispose();
    _lyricsCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final MusicScope scope = MusicScope.of(context);
    final MusicLibraryController library = scope.library;
    final MusicPlayerController player = scope.player;
    final MusicStrings str = MusicStrings.of(context);

    final List<MojibakeCandidate> mojibakeFix = !_isBatch
        ? MojibakeDetector.suggestRecoveries(_titleCtrl.text)
        : const <MojibakeCandidate>[];

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _isBatch
              ? 'Batch Tag Editor (${widget.songs.length} songs)'
              : str.t('tagEditor'),
        ),
        bottom: TabBar(
          controller: _tabs,
          tabs: <Tab>[
            const Tab(text: 'Tags'),
            Tab(text: '${str.t('lyrics')} & Sync'),
          ],
        ),
        actions: <Widget>[
          FilledButton(
            onPressed: _saving ? null : () => _previewAndSave(context, library),
            child: Text(str.t('save')),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: TabBarView(
        controller: _tabs,
        children: <Widget>[
          ListView(
            padding: const EdgeInsets.all(16),
            children: <Widget>[
              if (mojibakeFix.isNotEmpty)
                Card(
                  color: Theme.of(context).colorScheme.tertiaryContainer,
                  child: ListTile(
                    title: const Text('Encoding fix suggestion (Mojibake)'),
                    subtitle: Text(
                      '${mojibakeFix.first.encodingLabel}: "${mojibakeFix.first.decodedText}"',
                    ),
                    trailing: FilledButton.tonal(
                      onPressed: () {
                        setState(() {
                          _titleCtrl.text = mojibakeFix.first.decodedText;
                          final List<MojibakeCandidate> artistFix =
                              MojibakeDetector.suggestRecoveries(
                                _artistCtrl.text,
                              );
                          if (artistFix.isNotEmpty) {
                            _artistCtrl.text = artistFix.first.decodedText;
                          }
                          final List<MojibakeCandidate> albumFix =
                              MojibakeDetector.suggestRecoveries(
                                _albumCtrl.text,
                              );
                          if (albumFix.isNotEmpty) {
                            _albumCtrl.text = albumFix.first.decodedText;
                          }
                        });
                      },
                      child: const Text('Apply'),
                    ),
                  ),
                ),
              if (_isBatch)
                const Padding(
                  padding: EdgeInsets.only(bottom: 12),
                  child: Text(
                    'Leave a field blank to keep each song\'s existing value.',
                  ),
                ),
              if (!_isBatch) _field('Title', _titleCtrl),
              _field('Artist', _artistCtrl),
              _field('Album', _albumCtrl),
              _field('Album Artist', _albumArtistCtrl),
              _field('Genre', _genreCtrl),
              _field('Composer', _composerCtrl),
              Row(
                children: <Widget>[
                  Expanded(child: _field('Year', _yearCtrl, number: true)),
                  const SizedBox(width: 12),
                  if (!_isBatch)
                    Expanded(
                      child: _field('Track #', _trackCtrl, number: true),
                    ),
                  if (!_isBatch) const SizedBox(width: 12),
                  Expanded(child: _field('Disc #', _discCtrl, number: true)),
                ],
              ),
              _field('Comment', _commentCtrl),
            ],
          ),

          // Lyrics & Tap-to-Time Sync Editor
          ListView(
            padding: const EdgeInsets.all(16),
            children: <Widget>[
              TextField(
                controller: _lyricsCtrl,
                maxLines: 8,
                decoration: const InputDecoration(
                  labelText: 'Paste plain text or .lrc lyrics',
                  border: OutlineInputBorder(),
                ),
                onChanged: (_) => setState(_rebuildSyncLines),
              ),
              const SizedBox(height: 12),
              Row(
                children: <Widget>[
                  Expanded(
                    child: FilledButton.icon(
                      icon: const Icon(Icons.timer_rounded),
                      label: Text(
                        _syncCursor < _syncLines.length
                            ? 'Stamp line ${_syncCursor + 1} at ${formatDurationMs(player.position.inMilliseconds)}'
                            : 'All lines synced',
                      ),
                      onPressed: _syncCursor < _syncLines.length
                          ? () {
                              setState(() {
                                _syncLines[_syncCursor] =
                                    _syncLines[_syncCursor].copyWith(
                                      timestamp: player.position,
                                    );
                                _syncCursor++;
                                _lyricsCtrl.text = LyricsDocument(
                                  title: _titleCtrl.text,
                                  artist: _artistCtrl.text,
                                  album: _albumCtrl.text,
                                  lines: _syncLines,
                                  isSynced: true,
                                ).toLrcString();
                              });
                            }
                          : null,
                    ),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton(
                    onPressed: () => setState(() => _syncCursor = 0),
                    child: const Text('Reset'),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ...List<Widget>.generate(_syncLines.length, (int i) {
                final LyricLine l = _syncLines[i];
                final bool active = i == _syncCursor;
                return ListTile(
                  dense: true,
                  selected: active,
                  leading: Text(
                    l.timestamp != null
                        ? formatDurationMs(l.timestamp!.inMilliseconds)
                        : '--:--',
                  ),
                  title: Text(l.text),
                  onTap: () => setState(() => _syncCursor = i),
                );
              }),
            ],
          ),
        ],
      ),
    );
  }

  Widget _field(
    String label,
    TextEditingController ctrl, {
    bool number = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: ctrl,
        keyboardType: number ? TextInputType.number : TextInputType.text,
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
        ),
      ),
    );
  }

  Future<void> _previewAndSave(
    BuildContext context,
    MusicLibraryController library,
  ) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Confirm Tag Write'),
        content: Text(
          'This will update ${widget.songs.length} file(s) using atomic temp-copy replacement and save a 30-day reversible backup in Tag Change History.',
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Write Tags'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    setState(() => _saving = true);
    int successCount = 0;
    String lastMsg = '';

    for (final SongItem s in widget.songs) {
      final TagSnapshot next = TagSnapshot(
        mediaKey: s.mediaKey,
        title: !_isBatch && _titleCtrl.text.trim().isNotEmpty
            ? _titleCtrl.text.trim()
            : s.title,
        artist: _artistCtrl.text.trim().isNotEmpty
            ? _artistCtrl.text.trim()
            : s.artist,
        album: _albumCtrl.text.trim().isNotEmpty
            ? _albumCtrl.text.trim()
            : s.album,
        albumArtist: _albumArtistCtrl.text.trim().isNotEmpty
            ? _albumArtistCtrl.text.trim()
            : s.albumArtist,
        genre: _genreCtrl.text.trim().isNotEmpty
            ? _genreCtrl.text.trim()
            : s.genre,
        composer: _composerCtrl.text.trim().isNotEmpty
            ? _composerCtrl.text.trim()
            : s.composer,
        comment: _commentCtrl.text.trim().isNotEmpty
            ? _commentCtrl.text.trim()
            : s.comment,
        trackNo: !_isBatch && int.tryParse(_trackCtrl.text.trim()) != null
            ? int.parse(_trackCtrl.text.trim())
            : s.trackNo,
        discNo: int.tryParse(_discCtrl.text.trim()) ?? s.discNo,
        year: int.tryParse(_yearCtrl.text.trim()) ?? s.year,
        lyrics: !_isBatch ? _lyricsCtrl.text : s.embeddedLyrics,
      );
      final ({bool ok, String message}) res = await library.applyTagEdit(
        s,
        next,
      );
      if (res.ok) successCount++;
      lastMsg = res.message;
    }

    if (mounted && context.mounted) {
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Updated $successCount/${widget.songs.length}: $lastMsg',
          ),
        ),
      );
      if (successCount > 0) Navigator.pop(context);
    }
  }
}
