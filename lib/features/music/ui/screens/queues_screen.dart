// =============================================================================
// ZEB Music Module — Multi-Queue Manager Screen (Up to 20 independent queues)
// Resume any queue, edit an inactive queue while another plays, multi-select
// drag reorder, and "Stop after this song".
// =============================================================================

import 'dart:async';
import 'package:flutter/material.dart';
import '../../controller/music_library_controller.dart';
import '../../controller/music_player_controller.dart';
import '../../domain/models/music_models.dart';
import '../../domain/services/music_strings.dart';
import '../../domain/services/queue_manager.dart';
import '../widgets/music_scope.dart';

class QueuesScreen extends StatefulWidget {
  const QueuesScreen({super.key});

  @override
  State<QueuesScreen> createState() => _QueuesScreenState();
}

class _QueuesScreenState extends State<QueuesScreen> {
  String? _editingQueueId;
  final Set<int> _selectedIndices = <int>{};

  @override
  Widget build(BuildContext context) {
    final MusicScope scope = MusicScope.of(context);
    final MusicPlayerController player = scope.player;
    final MusicLibraryController library = scope.library;
    final MusicStrings str = MusicStrings.of(context);

    return ListenableBuilder(
      listenable: player,
      builder: (BuildContext context, _) {
        final List<NamedQueue> allQueues = player.queueManager.queues;
        final String inspectedId =
            _editingQueueId ?? player.queueManager.activeQueueId;
        final NamedQueue inspected =
            player.queueManager.queueById(inspectedId) ?? player.activeQueue;
        final bool isActiveQueue =
            inspected.id == player.queueManager.activeQueueId;

        return Scaffold(
          appBar: AppBar(
            title: Text('${str.t('queues')} (${allQueues.length}/20)'),
            actions: <Widget>[
              if (_selectedIndices.isNotEmpty)
                IconButton(
                  tooltip: 'Move selected to top',
                  icon: const Icon(Icons.vertical_align_top_rounded),
                  onPressed: () {
                    player.queueManager.reorderMulti(
                      queueId: inspected.id,
                      selectedIndices: _selectedIndices.toList(),
                      targetIndex: 0,
                    );
                    setState(() => _selectedIndices.clear());
                  },
                ),
              IconButton(
                tooltip: 'New queue',
                icon: const Icon(Icons.add_rounded),
                onPressed: () => _createQueueDialog(context, player),
              ),
            ],
          ),
          body: Column(
            children: <Widget>[
              // Horizontal selector for up to 20 independent queues
              SizedBox(
                height: 54,
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  scrollDirection: Axis.horizontal,
                  itemCount: allQueues.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (BuildContext context, int i) {
                    final NamedQueue q = allQueues[i];
                    final bool playingHere =
                        q.id == player.queueManager.activeQueueId;
                    final bool viewing = q.id == inspected.id;
                    return ChoiceChip(
                      selected: viewing,
                      avatar: playingHere
                          ? const Icon(Icons.play_arrow_rounded, size: 16)
                          : null,
                      label: Text('${q.name} (${q.mediaKeys.length})'),
                      onSelected: (_) {
                        setState(() {
                          _editingQueueId = q.id;
                          _selectedIndices.clear();
                        });
                      },
                    );
                  },
                ),
              ),

              // Queue action bar
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 4,
                ),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: SwitchListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        title: Text(str.t('stopAfterCurrent')),
                        value: inspected.stopAfterCurrent,
                        onChanged: (bool v) {
                          player.queueManager.updateQueue(
                            inspected.copyWith(stopAfterCurrent: v),
                          );
                          setState(() {});
                        },
                      ),
                    ),
                    if (!isActiveQueue)
                      FilledButton.tonal(
                        onPressed: () =>
                            player.switchQueueAndResume(inspected.id),
                        child: const Text('Resume queue'),
                      ),
                  ],
                ),
              ),

              const Divider(height: 1),

              Expanded(
                child: inspected.mediaKeys.isEmpty
                    ? const Center(child: Text('This queue has no songs yet.'))
                    : ReorderableListView.builder(
                        itemCount: inspected.mediaKeys.length,
                        onReorder: (int oldIdx, int newIdx) {
                          if (_selectedIndices.contains(oldIdx) &&
                              _selectedIndices.length > 1) {
                            player.queueManager.reorderMulti(
                              queueId: inspected.id,
                              selectedIndices: _selectedIndices.toList(),
                              targetIndex: newIdx,
                            );
                            setState(() => _selectedIndices.clear());
                          } else {
                            player.queueManager.reorderMulti(
                              queueId: inspected.id,
                              selectedIndices: <int>[oldIdx],
                              targetIndex: newIdx,
                            );
                          }
                          setState(() {});
                        },
                        itemBuilder: (BuildContext context, int i) {
                          final String key = inspected.mediaKeys[i];
                          final SongItem? song = library.songMap[key];
                          final bool isCurrent =
                              isActiveQueue && i == inspected.currentIndex;
                          final bool selected = _selectedIndices.contains(i);
                          return ListTile(
                            key: ValueKey<String>('${inspected.id}_${i}_$key'),
                            selected: isCurrent || selected,
                            leading: Checkbox(
                              value: selected,
                              onChanged: (bool? v) {
                                setState(() {
                                  if (v == true) {
                                    _selectedIndices.add(i);
                                  } else {
                                    _selectedIndices.remove(i);
                                  }
                                });
                              },
                            ),
                            title: Text(
                              song?.title ?? key,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            subtitle: Text(
                              song?.artist ?? 'Missing track',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            trailing: const Icon(Icons.drag_handle_rounded),
                            onTap: () {
                              if (song == null) return;
                              player.queueManager.switchActiveQueue(
                                inspected.id,
                              );
                              player.queueManager.updateQueue(
                                inspected.copyWith(currentIndex: i),
                              );
                              unawaited(
                                player.playSong(song, resetPosition: true),
                              );
                            },
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _createQueueDialog(BuildContext context, MusicPlayerController player) {
    unawaited(
      showDialog<void>(
        context: context,
        builder: (_) => _NewQueueDialog(
          onCreate: (String name) {
            final NamedQueue created = player.queueManager.createOrReplaceQueue(
              id: 'q_${DateTime.now().millisecondsSinceEpoch}',
              name: name,
              mediaKeys: <String>[],
              makeActive: false,
            );
            if (mounted) setState(() => _editingQueueId = created.id);
          },
        ),
      ),
    );
  }
}

/// Owns the text controller, so it is released only after the dialog is gone.
class _NewQueueDialog extends StatefulWidget {
  const _NewQueueDialog({required this.onCreate});

  final void Function(String name) onCreate;

  @override
  State<_NewQueueDialog> createState() => _NewQueueDialogState();
}

class _NewQueueDialogState extends State<_NewQueueDialog> {
  final TextEditingController _ctrl = TextEditingController();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('New Independent Queue'),
      content: TextField(
        controller: _ctrl,
        decoration: const InputDecoration(
          hintText: 'Queue name (e.g. Workout)',
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            final String name = _ctrl.text.trim();
            if (name.isEmpty) return;
            widget.onCreate(name);
            Navigator.pop(context);
          },
          child: const Text('Create'),
        ),
      ],
    );
  }
}
