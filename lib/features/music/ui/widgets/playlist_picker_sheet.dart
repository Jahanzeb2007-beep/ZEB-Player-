// =============================================================================
// ZEB Music Module — Multi-Playlist Picker Sheet
// Add/remove a song to MORE THAN ONE playlist at once and inspect membership.
// =============================================================================

import 'package:flutter/material.dart';
import '../../controller/music_library_controller.dart';
import '../../domain/models/music_models.dart';
import '../../domain/services/music_strings.dart';

class PlaylistPickerSheet extends StatefulWidget {
  final MusicLibraryController library;
  final SongItem song;

  const PlaylistPickerSheet({
    super.key,
    required this.library,
    required this.song,
  });

  static Future<void> show(
    BuildContext context,
    MusicLibraryController library,
    SongItem song,
  ) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => PlaylistPickerSheet(library: library, song: song),
    );
  }

  @override
  State<PlaylistPickerSheet> createState() => _PlaylistPickerSheetState();
}

class _PlaylistPickerSheetState extends State<PlaylistPickerSheet> {
  late Set<String> _selectedIds;
  final TextEditingController _newController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _selectedIds = widget.library.playlists
        .where((MusicPlaylist p) => p.mediaKeys.contains(widget.song.mediaKey))
        .map((MusicPlaylist p) => p.id)
        .toSet();
  }

  @override
  void dispose() {
    _newController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final MusicStrings str = MusicStrings.of(context);
    final List<MusicPlaylist> playlists = widget.library.playlists;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
          left: 16,
          right: 16,
          top: 16,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(
              str.t('addToPlaylists'),
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 4),
            Text(
              widget.song.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
            Row(
              children: <Widget>[
                Expanded(
                  child: TextField(
                    controller: _newController,
                    decoration: const InputDecoration(
                      hintText: 'New playlist name',
                      isDense: true,
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton.tonal(
                  onPressed: () async {
                    final String name = _newController.text.trim();
                    if (name.isEmpty) return;
                    final MusicPlaylist created = await widget.library
                        .createPlaylist(name);
                    if (!mounted) return;
                    setState(() {
                      _selectedIds.add(created.id);
                      _newController.clear();
                    });
                  },
                  child: const Text('Create'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (playlists.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 20),
                child: Text('No playlists yet. Create one above.'),
              )
            else
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 280),
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: playlists.length,
                  itemBuilder: (BuildContext context, int index) {
                    final MusicPlaylist pl = playlists[index];
                    final bool checked = _selectedIds.contains(pl.id);
                    return CheckboxListTile(
                      value: checked,
                      title: Text(pl.name),
                      subtitle: Text('${pl.mediaKeys.length} songs'),
                      onChanged: (bool? v) {
                        setState(() {
                          if (v == true) {
                            _selectedIds.add(pl.id);
                          } else {
                            _selectedIds.remove(pl.id);
                          }
                        });
                      },
                    );
                  },
                ),
              ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: <Widget>[
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(str.t('cancel')),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  onPressed: () async {
                    await widget.library.setSongPlaylists(
                      widget.song.mediaKey,
                      _selectedIds,
                    );
                    if (context.mounted) Navigator.pop(context);
                  },
                  child: Text(str.t('save')),
                ),
              ],
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }
}
