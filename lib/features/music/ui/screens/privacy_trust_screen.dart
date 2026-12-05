// =============================================================================
// ZEB Music Module — Privacy Proof, 30-Day Tag History, Opt-in Internet Radio,
// and Playback/Routing/Tag-Splitter Settings.
// =============================================================================

import 'package:flutter/material.dart';
import '../../controller/music_library_controller.dart';
import '../../controller/music_player_controller.dart';
import 'package:zeb_player/data/services/music_channel.dart';
import 'package:zeb_player/data/services/music_network_gateway.dart';
import '../../domain/models/music_models.dart';
import '../../domain/services/music_strings.dart';
import '../widgets/music_scope.dart';

class PrivacyTrustScreen extends StatefulWidget {
  const PrivacyTrustScreen({super.key});

  @override
  State<PrivacyTrustScreen> createState() => _PrivacyTrustScreenState();
}

class _PrivacyTrustScreenState extends State<PrivacyTrustScreen> {
  final TextEditingController _streamUrlCtrl = TextEditingController();
  final TextEditingController _streamNameCtrl = TextEditingController(
    text: 'Custom Radio',
  );

  @override
  void dispose() {
    _streamUrlCtrl.dispose();
    _streamNameCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final MusicScope scope = MusicScope.of(context);
    final MusicPlayerController player = scope.player;
    final MusicLibraryController library = scope.library;
    final MusicNetworkGateway gateway = MusicNetworkGateway.instance;
    final MusicStrings str = MusicStrings.of(context);

    return ListenableBuilder(
      listenable: Listenable.merge(<Listenable>[player, library, gateway]),
      builder: (BuildContext context, _) {
        return Scaffold(
          appBar: AppBar(title: Text(str.t('privacyProof'))),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: <Widget>[
              // Real Privacy Proof Counter
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'Network Requests Made by ZEB Music: ${gateway.networkRequestCount}',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'This module never fetches lyrics, album art, ads, or analytics in the background. Every network-capable code path passes through MusicNetworkGateway, which is OFF by default unless you start a stream or local Chromecast.',
                      ),
                      if (gateway.records.isNotEmpty) ...<Widget>[
                        const Divider(height: 16),
                        ...gateway.records
                            .take(5)
                            .map(
                              (NetworkAuditRecord r) => Text(
                                '${r.purpose} → ${r.destinationHost}',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Crossfade & Gapless
              Text(
                str.t('crossfade'),
                style: Theme.of(context).textTheme.titleMedium,
              ),
              SwitchListTile(
                title: const Text('Enable Crossfade'),
                subtitle: const Text(
                  'Automatically degrades to gapless on <=2GB RAM or battery saver',
                ),
                value: player.crossfade.enabled,
                onChanged: (bool v) => player.setCrossfade(
                  CrossfadeConfig(
                    enabled: v,
                    durationSeconds: player.crossfade.durationSeconds,
                    curve: player.crossfade.curve,
                    skipSameAlbumConsecutive:
                        player.crossfade.skipSameAlbumConsecutive,
                  ),
                ),
              ),
              if (player.crossfade.enabled)
                Slider(
                  value: player.crossfade.durationSeconds.toDouble(),
                  min: 1,
                  max: 12,
                  divisions: 11,
                  label: '${player.crossfade.durationSeconds}s',
                  onChanged: (double v) => player.setCrossfade(
                    CrossfadeConfig(
                      enabled: true,
                      durationSeconds: v.round(),
                      curve: player.crossfade.curve,
                      skipSameAlbumConsecutive:
                          player.crossfade.skipSameAlbumConsecutive,
                    ),
                  ),
                ),

              const Divider(height: 24),

              // Album Merge & Decode Pref
              Text(
                'Album Merge Strategy',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              SegmentedButton<AlbumMergeStrategy>(
                segments: const <ButtonSegment<AlbumMergeStrategy>>[
                  ButtonSegment<AlbumMergeStrategy>(
                    value: AlbumMergeStrategy.albumAndArtist,
                    label: Text('Album+Artist'),
                  ),
                  ButtonSegment<AlbumMergeStrategy>(
                    value: AlbumMergeStrategy.albumTitleOnly,
                    label: Text('Title'),
                  ),
                  ButtonSegment<AlbumMergeStrategy>(
                    value: AlbumMergeStrategy.folder,
                    label: Text('Folder'),
                  ),
                ],
                selected: <AlbumMergeStrategy>{library.albumMergeStrategy},
                onSelectionChanged: (Set<AlbumMergeStrategy> s) =>
                    library.setAlbumMergeStrategy(s.first),
              ),

              const SizedBox(height: 16),
              Text(
                'Engine Decoding Preference',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              SegmentedButton<DecodePref>(
                segments: const <ButtonSegment<DecodePref>>[
                  ButtonSegment<DecodePref>(
                    value: DecodePref.auto,
                    label: Text('Auto'),
                  ),
                  ButtonSegment<DecodePref>(
                    value: DecodePref.preferHardware,
                    label: Text('Hardware'),
                  ),
                  ButtonSegment<DecodePref>(
                    value: DecodePref.preferSoftware,
                    label: Text('Software'),
                  ),
                ],
                selected: <DecodePref>{player.decodePref},
                onSelectionChanged: (Set<DecodePref> s) =>
                    player.setDecodePref(s.first),
              ),

              const Divider(height: 24),

              // Simple / Advanced Mode Switches
              SwitchListTile(
                title: const Text('Advanced Repeat Modes'),
                subtitle: const Text(
                  'Adds Queue-Once, Stop-After-Track, A-B Loop',
                ),
                value: player.advancedRepeatUi,
                onChanged: (bool v) =>
                    player.setAdvancedModeSwitches(repeat: v),
              ),
              SwitchListTile(
                title: const Text('Pause on Headset Disconnect'),
                subtitle: const Text(
                  'Auto-pauses when wired or Bluetooth headphones are removed',
                ),
                value: player.pauseOnHeadsetDisconnect,
                onChanged: (bool v) => setState(
                  () => player.setHeadsetPrefs(pauseOnDisconnect: v),
                ),
              ),
              SwitchListTile(
                title: const Text('Auto-resume on Headset Connect'),
                subtitle: const Text(
                  'Resumes only if the app paused because headphones were removed',
                ),
                value: player.autoResumeOnHeadsetConnect,
                onChanged: (bool v) => setState(
                  () => player.setHeadsetPrefs(autoResumeOnConnect: v),
                ),
              ),
              SwitchListTile(
                title: const Text('Compact Notification Style'),
                value: player.compactNotification,
                onChanged: (bool v) =>
                    setState(() => player.setHeadsetPrefs(compactNotif: v)),
              ),

              const Divider(height: 24),

              // 30-Day Tag Change History & Undo
              Text(
                'Tag Change History (30-Day Undo)',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              if (library.tagHistory.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: Text('No tag edits recorded in the last 30 days.'),
                )
              else
                ...library.tagHistory
                    .take(15)
                    .map(
                      (TagHistoryEntry e) => ListTile(
                        dense: true,
                        title: Text('${e.before.title} → ${e.after.title}'),
                        subtitle: Text(e.filePath),
                        trailing: e.reverted
                            ? const Text('Reverted')
                            : TextButton(
                                onPressed: () async {
                                  final ({bool ok, String message}) res =
                                      await library.undoTagEdit(e);
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(content: Text(res.message)),
                                    );
                                  }
                                },
                                child: Text(str.t('undo')),
                              ),
                      ),
                    ),

              const Divider(height: 24),

              // Opt-in Internet Radio / Stream URL (OFF by default)
              Text(
                str.t('internetRadio'),
                style: Theme.of(context).textTheme.titleMedium,
              ),
              SwitchListTile(
                title: const Text('Allow user-started stream URLs'),
                subtitle: Text(str.t('usesInternet')),
                value: gateway.internetRadioOptIn,
                onChanged: gateway.setInternetRadioOptIn,
              ),
              if (gateway.internetRadioOptIn) ...<Widget>[
                TextField(
                  controller: _streamNameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Station Label',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _streamUrlCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Stream URL (http/https/rtsp/hls)',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 8),
                FilledButton.icon(
                  icon: const Icon(Icons.radio_rounded),
                  label: const Text('Play Stream via libVLC Router'),
                  onPressed: () async {
                    try {
                      await player.playStreamUrl(
                        _streamUrlCtrl.text,
                        title: _streamNameCtrl.text.trim().isEmpty
                            ? 'Internet Radio'
                            : _streamNameCtrl.text.trim(),
                      );
                    } on Object catch (e) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(
                          context,
                        ).showSnackBar(SnackBar(content: Text('$e')));
                      }
                    }
                  },
                ),
              ],

              const Divider(height: 24),
              ListTile(
                leading: const Icon(Icons.alarm_rounded),
                title: const Text('Schedule Wake-to-Music Alarm (Test +1 min)'),
                subtitle: const Text(
                  'Uses exact alarm only when enabled by user',
                ),
                onTap: () async {
                  final int target = DateTime.now()
                      .add(const Duration(minutes: 1))
                      .millisecondsSinceEpoch;
                  final bool ok = await MusicChannel.scheduleWakeAlarm(
                    epochMs: target,
                    queueId: player.activeQueue.id,
                    enabled: true,
                  );
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          ok
                              ? 'Wake-to-music alarm scheduled.'
                              : 'Alarm permission not granted on this Android version.',
                        ),
                      ),
                    );
                  }
                },
              ),
            ],
          ),
        );
      },
    );
  }
}
