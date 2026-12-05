import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../engines/auto_engine.dart' show VideoProfile;
import '../../engines/player_engine.dart' show Video;
import 'cast_compat.dart';
import 'cast_controller.dart';
import 'cast_models.dart';
import 'cast_text.dart';
import 'cast_text2.dart';
import 'v2/cast_tv_adapter.dart';
import 'v2/cast_v2_panel.dart';
import 'v2/cast_v2_text.dart';

String _lang(BuildContext c) =>
    Localizations.maybeLocaleOf(c)?.languageCode ?? 'en';

/// The Cast button for a top bar. Shows connection state (grey = off, coloured = connected)
/// and opens the Cast sheet. Give it the video to enable "tap a TV = start playing there".
class CastButton extends StatelessWidget {
  const CastButton({
    super.key,
    this.video,
    this.profile,
    this.position,
    this.onCastStarted,
    this.onCastEnded,
    this.onSheetOpened,
    this.onSheetClosed,
  });

  /// The player keeps its controls on screen while the Cast sheet is open.
  final VoidCallback? onSheetOpened, onSheetClosed;

  final Video? video;
  final VideoProfile? profile;

  /// Where the phone player is now (the TV starts from here).
  final Duration Function()? position;

  /// The TV started playing: pause the phone player.
  final VoidCallback? onCastStarted;

  /// Casting ended; [at] is where the TV was, so the phone player can continue from there.
  final void Function(Duration at)? onCastEnded;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: CastController.instance,
      builder: (ctx, _) {
        final c = CastController.instance;
        final on = c.connected;
        return IconButton(
          tooltip: CastText.title(_lang(ctx)),
          icon: c.connecting
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Icon(
                  on ? Icons.cast_connected : Icons.cast,
                  color: on ? Theme.of(ctx).colorScheme.primary : null,
                ),
          onPressed: () => showCastSheet(
            ctx,
            video: video,
            profile: profile,
            position: position,
            onCastStarted: onCastStarted,
            onCastEnded: onCastEnded,
            onOpened: onSheetOpened,
            onClosed: onSheetClosed,
          ),
        );
      },
    );
  }
}

Future<void> showCastSheet(
  BuildContext context, {
  Video? video,
  VideoProfile? profile,
  Duration Function()? position,
  VoidCallback? onCastStarted,
  void Function(Duration at)? onCastEnded,
  VoidCallback? onOpened,
  VoidCallback? onClosed,
}) async {
  final c = CastController.instance;
  var casting = c.connected;
  onOpened?.call();
  try {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      // The sheet belongs to the app's main navigator, not to the (auto-hiding) player bar.
      useRootNavigator: true,
      builder: (_) => _CastSheet(
        video: video,
        profile: profile,
        position: position,
        onStarted: () {
          casting = true;
          onCastStarted?.call();
        },
      ),
    );
  } finally {
    onClosed?.call();
  }
  if (casting && !c.connected && !c.connecting)
    onCastEnded?.call(c.lastPosition);
}

class _CastSheet extends StatefulWidget {
  const _CastSheet({this.video, this.profile, this.position, this.onStarted});
  final Video? video;
  final VideoProfile? profile;
  final Duration Function()? position;
  final VoidCallback? onStarted;
  @override
  State<_CastSheet> createState() => _CastSheetState();
}

class _CastSheetState extends State<_CastSheet> {
  final c = CastController.instance;
  Timer? _tick;
  double? _dragPos, _dragVol;

  @override
  void initState() {
    super.initState();
    c.addListener(_rebuild);
    _tick = Timer.periodic(const Duration(milliseconds: 500), (_) {
      if (mounted && c.connected) setState(() {});
    });
    // Start the search AFTER this sheet's first frame, never while it is being built.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !c.connected && !c.connecting) unawaited(c.startScan());
    });
  }

  void _rebuild() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _tick?.cancel();
    c.removeListener(_rebuild);
    if (!c.connected && !c.connecting) unawaited(c.stopScan());
    super.dispose();
  }

  String get l => _lang(context);

  /// Name of the TV in the status lines. The "TV browser" entry has no real name, so it
  /// gets the translated Cast v2 label.
  String get _tvName {
    final d = c.device;
    if (d == null) return '';
    if (d.browser) {
      final tag = castV2String('browser_link', language: l);
      return d.host.isEmpty ? tag : '$tag (${d.host})';
    }
    return d.name;
  }

  Future<void> _pick(CastDevice d) async {
    final v = widget.video;
    final ok = await c.connectTo(
      d,
      video: v,
      start: widget.position?.call() ?? Duration.zero,
    );
    if (ok && v != null) widget.onStarted?.call();
  }

  Future<void> _enterIp() async {
    final ctl = TextEditingController();
    final text = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(CastText.enterIp(l)),
        content: TextField(
          controller: ctl,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(hintText: CastText.ipHint(l)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(CastText.cancel(l)),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, ctl.text),
            child: Text(CastText.connect(l)),
          ),
        ],
      ),
    );
    ctl.dispose();
    if (text == null || text.trim().isEmpty) return;
    final v = widget.video;
    final ok = await c.connectManual(
      text,
      video: v,
      start: widget.position?.call() ?? Duration.zero,
    );
    if (ok && v != null) widget.onStarted?.call();
  }

  Future<void> _enterKodi() async {
    final ctl = TextEditingController();
    final text = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(CastText2.kodiTitle(l)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: ctl,
              autofocus: true,
              keyboardType: TextInputType.url,
              decoration: InputDecoration(hintText: CastText2.kodiHint(l)),
            ),
            const SizedBox(height: 8),
            Text(
              CastText2.kodiHelp(l),
              style: Theme.of(ctx).textTheme.bodySmall,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(CastText.cancel(l)),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, ctl.text),
            child: Text(CastText.connect(l)),
          ),
        ],
      ),
    );
    ctl.dispose();
    if (text == null || text.trim().isEmpty) return;
    final v = widget.video;
    final ok = await c.connectKodi(
      text,
      video: v,
      start: widget.position?.call() ?? Duration.zero,
    );
    if (ok && v != null) widget.onStarted?.call();
  }

  Future<void> _useBrowser() async {
    final v = widget.video;
    final ok = await c.connectBrowser(
      video: v,
      start: widget.position?.call() ?? Duration.zero,
    );
    if (ok && v != null) widget.onStarted?.call();
  }

  /// While the TV has not opened the address yet: the address in big letters, and Cancel.
  List<Widget> _browserWaiting(BuildContext ctx) {
    final a = c.browserAddress ?? '';
    return [
      const SizedBox(height: 8),
      Text(CastText2.browserOpen(l)),
      const SizedBox(height: 10),
      Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          border: Border.all(color: Theme.of(ctx).colorScheme.primary),
          borderRadius: BorderRadius.circular(10),
        ),
        child: SelectableText(
          a,
          textAlign: TextAlign.center,
          style: Theme.of(
            ctx,
          ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
        ),
      ),
      const SizedBox(height: 10),
      Row(
        children: [
          const SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
          const SizedBox(width: 10),
          Expanded(child: Text(CastText2.browserWaiting(l))),
        ],
      ),
      const SizedBox(height: 8),
      Text(CastText2.browserHelp(l), style: Theme.of(ctx).textTheme.bodySmall),
      const SizedBox(height: 8),
      OutlinedButton(
        onPressed: c.cancelBrowserWait,
        child: Text(CastText.cancel(l)),
      ),
    ];
  }

  String _errorText(CastError e) => switch (e) {
    CastError.permission => CastText.errPermission(l),
    CastError.noWifi => CastText.errNoWifi(l),
    CastError.timeout => CastText.errTimeout(l),
    CastError.lost => CastText.errLost(l),
    CastError.unsupported => CastText.errUnsupported(l),
    CastError.notFile => CastText.errNotFile(l),
    CastError.generic => CastText.errGeneric(l),
    CastError.none => '',
  };

  ({Color color, String text}) _status(BuildContext ctx) {
    final name = _tvName;
    if (c.reconnecting)
      return (color: Colors.orange, text: CastText.stReconnecting(l, name));
    return switch (c.phase) {
      CastPhase.connecting => (
        color: Colors.orange,
        text: name.isEmpty
            ? castV2String('connecting', language: l)
            : CastText.stConnecting(l, name),
      ),
      CastPhase.connected => (
        color: Colors.green,
        text: CastText.stConnected(l, name),
      ),
      CastPhase.error => (
        color: Theme.of(ctx).colorScheme.error,
        text: _errorText(c.error),
      ),
      CastPhase.idle => (color: Colors.grey, text: CastText.stIdle(l)),
    };
  }

  @override
  Widget build(BuildContext context) {
    final st = _status(context);
    final compat = (widget.video != null && widget.profile != null)
        ? CastCompat.check(widget.video!, widget.profile!)
        : null;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Icon(Icons.cast),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    CastText.title(l),
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                if (!c.connected && !c.connecting)
                  c.scanning
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : IconButton(
                          tooltip: CastText.rescan(l),
                          icon: const Icon(Icons.refresh),
                          onPressed: c.startScan,
                        ),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Icon(Icons.circle, size: 12, color: st.color),
                const SizedBox(width: 8),
                Expanded(child: Text(st.text)),
              ],
            ),
            if (compat != null && compat.fit != CastFit.good)
              _warning(context, compat),
            if (c.error != CastError.none && c.phase != CastPhase.error)
              _errorBox(context),
            const SizedBox(height: 8),
            if (c.connected)
              ..._connectedPanel(context)
            else if (c.connecting && c.browserAddress != null)
              ..._browserWaiting(context)
            else
              ..._deviceList(context),
          ],
        ),
      ),
    );
  }

  Widget _warning(BuildContext ctx, CastCompat compat) {
    final bad = compat.fit == CastFit.bad;
    final color = bad ? Theme.of(ctx).colorScheme.error : Colors.orange;
    final lines = compat.notes.map((n) => CastText.note(l, n.name)).join(', ');
    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        border: Border.all(color: color),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.warning_amber_rounded, color: color),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              '${bad ? CastText.warnBad(l) : CastText.warnRisky(l)} $lines',
            ),
          ),
        ],
      ),
    );
  }

  Widget _errorBox(BuildContext ctx) {
    final color = Theme.of(ctx).colorScheme.error;
    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(_errorText(c.error)),
          if (c.error == CastError.permission)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton(
                onPressed: c.openAppSettings,
                child: Text(CastText.openSettings(l)),
              ),
            ),
        ],
      ),
    );
  }

  List<Widget> _deviceList(BuildContext ctx) {
    return [
      if (c.scanning && c.devices.isEmpty)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 14),
          child: Text(CastText.scanning(l)),
        )
      else if (c.devices.isEmpty && !c.connecting) ...[
        CastV2Panel(
          devices: c.devices.map(castDeviceToTv).toList(),
          language: l,
          showTitle: false,
        ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Text(CastText.tips(l)),
        ),
      ],
      for (final d in c.devices)
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: Icon(d.isAudioOnly ? Icons.speaker : Icons.tv),
          title: Text(d.name),
          subtitle: Text(
            [
              if (d.dlna) CastText2.dlnaTag(l),
              if (d.roku && d.model != 'Roku') 'Roku',
              if (d.kodi && d.model != 'Kodi') 'Kodi',
              if (d.model.isNotEmpty)
                d.model
              else if (d.isAudioOnly)
                CastText.speaker(l),
              d.host,
            ].join(' · '),
          ),
          enabled: !c.connecting,
          onTap: c.connecting ? null : () => _pick(d),
        ),
      const SizedBox(height: 4),
      Align(
        alignment: AlignmentDirectional.centerStart,
        child: TextButton.icon(
          onPressed: c.connecting ? null : _enterIp,
          icon: const Icon(Icons.edit),
          label: Text(CastText.enterIp(l)),
        ),
      ),
      Align(
        alignment: AlignmentDirectional.centerStart,
        child: TextButton.icon(
          onPressed: c.connecting ? null : _enterKodi,
          icon: const Icon(Icons.dns),
          label: Text(CastText2.kodiBtn(l)),
        ),
      ),
      Align(
        alignment: AlignmentDirectional.centerStart,
        child: TextButton.icon(
          onPressed: c.connecting ? null : _useBrowser,
          icon: const Icon(Icons.language),
          label: Text(CastText2.browserBtn(l)),
        ),
      ),
    ];
  }

  String _stateText() {
    if (c.reconnecting) return CastText.stReconnecting(l, _tvName);
    return switch (c.status.state) {
      CastPlayerState.loading =>
        c.convertProgress == null
            ? CastText.sending(l)
            : '${CastText.sending(l)} ${(c.convertProgress! * 100).round()}%',
      CastPlayerState.buffering => CastText.buffering(l),
      CastPlayerState.playing => CastText.playing(l),
      CastPlayerState.paused => CastText.paused(l),
      CastPlayerState.idle =>
        c.status.idleReason == 'FINISHED'
            ? CastText.finished(l)
            : CastText.ready(l),
    };
  }

  static String _fmt(Duration d) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${d.inHours > 0 ? '${d.inHours}:' : ''}${two(d.inMinutes % 60)}:${two(d.inSeconds % 60)}';
  }

  /// Extras only a Chromecast offers: choose the audio track and the playback speed.
  /// A DLNA TV gets a short note instead.
  List<Widget> _advancedPanel(BuildContext ctx) {
    if (!c.canSendSubtitles) {
      return [
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text(c.isRoku ? CastText2.rokuNote(l) : CastText2.dlnaNote(l)),
        ),
      ];
    }
    final chromecast = c.isChromecast;
    final audio = c.status.audioTracks;
    final activeAudio = c.status.activeTrackIds
        .where((id) => audio.any((t) => t.id == id))
        .toList();
    return [
      ExpansionTile(
        tilePadding: EdgeInsets.zero,
        leading: const Icon(Icons.auto_awesome),
        title: Text(CastText2.advanced(l)),
        children: [
          if (!chromecast && !c.canSetSpeed)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: Text(CastText2.kodiNote(l)),
              ),
            ),
          if (c.canSetSpeed) ...[
            const SizedBox(height: 12),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: Text(
                CastText2.speed(l),
                style: Theme.of(ctx).textTheme.titleSmall,
              ),
            ),
            Wrap(
              spacing: 8,
              children: [
                for (final r in const [0.75, 1.0, 1.25, 1.5, 2.0])
                  ChoiceChip(
                    label: Text('${r}x'),
                    selected: c.speed == r,
                    onSelected: (_) => c.setSpeed(r),
                  ),
              ],
            ),
            if (c.speedNote.isNotEmpty)
              Text(
                CastText2.speedNo(l),
                style: TextStyle(color: Theme.of(ctx).colorScheme.error),
              ),
          ],
          if (chromecast) ...[
            if (audio.length > 1) ...[
              const SizedBox(height: 10),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: Text(
                  CastText2.audioTrack(l),
                  style: Theme.of(ctx).textTheme.titleSmall,
                ),
              ),
              Wrap(
                spacing: 8,
                children: [
                  for (final t in audio)
                    ChoiceChip(
                      label: Text(t.label),
                      selected: activeAudio.contains(t.id),
                      onSelected: (_) => c.setAudioTrack(t.id),
                    ),
                ],
              ),
            ],
          ],
          const SizedBox(height: 8),
        ],
      ),
    ];
  }

  List<Widget> _connectedPanel(BuildContext ctx) {
    final dur = c.status.durationMs;
    final posMs = math.min(c.position.inMilliseconds, math.max(dur, 1));
    final playing =
        c.status.state == CastPlayerState.playing ||
        c.status.state == CastPlayerState.buffering;
    return [
      if (c.nowTitle.isNotEmpty)
        Text(
          c.nowTitle,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(ctx).textTheme.titleMedium,
        ),
      const SizedBox(height: 2),
      Text(_stateText()),
      Row(
        children: [
          Text(
            _fmt(
              Duration(milliseconds: (_dragPos ?? posMs.toDouble()).round()),
            ),
          ),
          Expanded(
            child: Slider(
              max: dur > 0 ? dur.toDouble() : 1,
              value: (_dragPos ?? posMs.toDouble())
                  .clamp(0, dur > 0 ? dur.toDouble() : 1)
                  .toDouble(),
              onChanged: dur > 0 ? (v) => setState(() => _dragPos = v) : null,
              onChangeEnd: dur > 0
                  ? (v) {
                      unawaited(c.seekTo(Duration(milliseconds: v.round())));
                      setState(() => _dragPos = null);
                    }
                  : null,
            ),
          ),
          Text(_fmt(Duration(milliseconds: dur))),
        ],
      ),
      Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          IconButton(
            iconSize: 30,
            icon: const Icon(Icons.replay_10),
            onPressed: () => c.seekRel(-10),
          ),
          IconButton(
            iconSize: 52,
            icon: Icon(playing ? Icons.pause_circle : Icons.play_circle),
            onPressed: c.togglePlay,
          ),
          IconButton(
            iconSize: 30,
            icon: const Icon(Icons.forward_10),
            onPressed: () => c.seekRel(10),
          ),
        ],
      ),
      Row(
        children: [
          IconButton(
            icon: Icon(c.muted ? Icons.volume_off : Icons.volume_up),
            tooltip: CastText.volume(l),
            onPressed: c.toggleMute,
          ),
          Expanded(
            child: Slider(
              value: _dragVol ?? c.volume,
              onChanged: (v) => setState(() => _dragVol = v),
              onChangeEnd: (v) {
                unawaited(c.setVolume(v));
                setState(() => _dragVol = null);
              },
            ),
          ),
        ],
      ),
      ..._advancedPanel(ctx),
      const SizedBox(height: 8),
      FilledButton.icon(
        icon: const Icon(Icons.cast_connected),
        label: Text(CastText.stop(l)),
        onPressed: () async {
          await c.disconnect();
          if (ctx.mounted) Navigator.pop(ctx);
        },
      ),
      TextButton(
        onPressed: () async {
          await c.disconnect(stopApp: false);
          await c.startScan();
        },
        child: Text(CastText.changeTv(l)),
      ),
    ];
  }
}
