// =============================================================================
// ZEB Music Module — Virtualized Song List Tile (fixed extent friendly)
// =============================================================================

import 'package:flutter/material.dart';
import 'package:zeb_player/core/music_host.dart';
import '../../domain/models/music_models.dart';
import '../../domain/services/artwork_cache.dart';
import '../../domain/services/music_strings.dart';
import 'music_scope.dart';

class SongListTile extends StatelessWidget {
  final SongItem song;
  final ArtworkThumbnailCache cache;
  final bool isCurrent;
  final bool selectionMode;
  final bool isSelected;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  final VoidCallback onPlayNext;
  final VoidCallback onAddToQueue;
  final VoidCallback onPickPlaylists;
  final VoidCallback onEditTags;
  final VoidCallback onShowInfo;
  final VoidCallback onToggleHidden;
  final VoidCallback onMoveToVault;
  final VoidCallback onDelete;

  const SongListTile({
    super.key,
    required this.song,
    required this.cache,
    required this.isCurrent,
    this.selectionMode = false,
    this.isSelected = false,
    required this.onTap,
    this.onLongPress,
    required this.onPlayNext,
    required this.onAddToQueue,
    required this.onPickPlaylists,
    required this.onEditTags,
    required this.onShowInfo,
    required this.onToggleHidden,
    required this.onMoveToVault,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final ColorScheme cs = Theme.of(context).colorScheme;
    final MusicStrings str = MusicStrings.of(context);
    final bool childLock = MusicHost.childLock;

    return SizedBox(
      height: 68,
      child: ListTile(
        selected: isCurrent || isSelected,
        selectedTileColor: cs.primaryContainer.withValues(alpha: 0.25),
        contentPadding: const EdgeInsetsDirectional.fromSTEB(14, 0, 6, 0),
        onTap: onTap,
        onLongPress: onLongPress,
        leading: selectionMode
            ? Checkbox(value: isSelected, onChanged: (_) => onTap())
            : SongArtworkThumb(song: song, cache: cache, size: 46, radius: 8),
        title: Row(
          children: <Widget>[
            Expanded(
              child: Text(
                song.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontWeight: isCurrent ? FontWeight.w700 : FontWeight.w500,
                  color: !song.isPlayable
                      ? cs.error
                      : isCurrent
                      ? cs.primary
                      : cs.onSurface,
                ),
              ),
            ),
            if (song.isLossless)
              Padding(
                padding: const EdgeInsetsDirectional.only(start: 6),
                child: Text(
                  song.extension.toUpperCase(),
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: cs.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
          ],
        ),
        subtitle: Text(
          !song.isPlayable
              ? '${song.artist} · ${song.playabilityReason}'
              : '${song.artist} · ${formatDurationMs(song.durationMs)}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: !song.isPlayable ? cs.error : cs.onSurfaceVariant,
          ),
        ),
        trailing: PopupMenuButton<String>(
          icon: const Icon(Icons.more_vert_rounded),
          onSelected: (String value) {
            switch (value) {
              case 'next':
                onPlayNext();
                break;
              case 'queue':
                onAddToQueue();
                break;
              case 'playlists':
                onPickPlaylists();
                break;
              case 'tags':
                onEditTags();
                break;
              case 'info':
                onShowInfo();
                break;
              case 'hide':
                onToggleHidden();
                break;
              case 'vault':
                onMoveToVault();
                break;
              case 'delete':
                onDelete();
                break;
            }
          },
          itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
            PopupMenuItem<String>(
              value: 'next',
              child: Text(str.t('playNext')),
            ),
            PopupMenuItem<String>(
              value: 'queue',
              child: Text(str.t('addToQueue')),
            ),
            PopupMenuItem<String>(
              value: 'playlists',
              child: Text(str.t('addToPlaylists')),
            ),
            PopupMenuItem<String>(
              value: 'info',
              child: Text(str.t('songInfo')),
            ),
            if (!childLock) ...<PopupMenuEntry<String>>[
              const PopupMenuDivider(),
              PopupMenuItem<String>(
                value: 'tags',
                child: Text(str.t('tagEditor')),
              ),
              PopupMenuItem<String>(
                value: 'hide',
                child: Text(song.isHidden ? 'Unhide song' : 'Hide song'),
              ),
              const PopupMenuItem<String>(
                value: 'vault',
                child: Text('Move to Encrypted Vault'),
              ),
              PopupMenuItem<String>(
                value: 'delete',
                child: Text('Delete file', style: TextStyle(color: cs.error)),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
