import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../engines/auto_engine.dart' show VideoProfile;
import '../../engines/player_engine.dart' show Video;
import 'cast_compat.dart';
import 'cast_controller.dart';
import 'cast_models.dart';
import 'cast_text.dart';

String _lang(BuildContext c) => Localizations.maybeLocaleOf(c)?.languageCode ?? 'en';

/// The Cast button for a top bar. Shows connection state (grey = off, coloured = connected)
/// and opens the Cast sheet. Give it the video to enable "tap a TV = start playing there".
class CastButton extends StatelessWidget {
  const CastButton({
    super.key,
    this.video,
    this.profile,
    this.position,
    this.subtitlesOn,
    this.onCastStarted,
    this.onCastEnded,
  });

  final Video? video;
  final VideoProfile? profile;

  /// Where the phone player is now (the TV starts from here).
  final Duration Function()? position;
  final bool Function()? subtitlesOn;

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
              ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
              : Icon(on ? Icons.cast_connected : Icons.cast, color: on ? Theme.of(ctx).colorScheme.primary : null),
          onPressed: () => showCastSheet(
            ctx,
            video: video,
            profile: profile,
            position: position,
            subtitlesOn: subtitlesOn,
            onCastStarted: onCastStarted,
            onCastEnded: onCastEnded,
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
  bool Function()? subtitlesOn,
  VoidCallback? onCastStarted,
  void Function(Duration at)? onCastEnded,
}) async {
  final c = CastController.instance;
  var casting = c.connected;
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => _CastSheet(
      video: video,
      profile: profile,
      position: position,
      subtitlesOn: subtitlesOn,
      onStarted: () {
        casting = true;
        onCastStarted?.call();
      },
    ),
  );
  if (casting && !c.connected && !c.connecting) onCastEnded?.call(c.lastPosition);
}

class _CastSheet extends StatefulWidget {
  const _CastSheet({this.video, this.profile, this.position, this.subtitlesOn, this.onStarted});
  final Video? video;
  final VideoProfile? profile;
  final Duration Function()? position;
  final bool Function()? subtitlesOn;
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
    if (!c.connected && !c.connecting) c.startScan();
  }

  void _rebuild() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _tick?.cancel();
    c.removeListener(_rebuild);
    if (!c.connected && !c.connecting) c.stopScan();
    super.dispose();
  }

  String get l => _lang(context);

  Future<void> _pick(CastDevice d) async {
    final v = widget.video;
    final ok = await c.connectTo(
      d,
      video: v,
      start: widget.position?.call() ?? Duration.zero,
      subsOn: widget.subtitlesOn?.call() ?? true,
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
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(CastText.cancel(l))),
          FilledButton(onPressed: () => Navigator.pop(ctx, ctl.text), child: Text(CastText.connect(l))),
        ],
      ),
    );
    ctl.dispose();
    if (text == null || text.trim().isEmpty) return;
    final v = widget.video;
    final ok = await c.connectManual(text,
        video: v, start: widget.position?.call() ?? Duration.zero, subsOn: widget.subtitlesOn?.call() ?? true);
    if (ok && v != null) widget.onStarted?.call();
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
    final name = c.device?.name ?? '';
    if (c.reconnecting) return (color: Colors.orange, text: CastText.stReconnecting(l, name));
    return switch (c.phase) {
      CastPhase.connecting => (color: Colors.orange, text: CastText.stConnecting(l, name)),
      CastPhase.connected => (color: Colors.green, text: CastText.stConnected(l, name)),
      CastPhase.error => (color: Theme.of(ctx).colorScheme.error, text: _errorText(c.error)),
      CastPhase.idle => (color: Colors.grey, text: CastText.stIdle(l)),
    };
  }

  @override
  Widget build(BuildContext context) {
    final st = _status(context);
    final compat = (widget.video != null && widget.profile != null) ? CastCompat.check(widget.video!, widget.profile!) : null;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(children: [
              const Icon(Icons.cast),
              const SizedBox(width: 10),
              Expanded(child: Text(CastText.title(l), style: Theme.of(context).textTheme.titleLarge)),
              if (!c.connected && !c.connecting)
                c.scanning
                    ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                    : IconButton(tooltip: CastText.rescan(l), icon: const Icon(Icons.refresh), onPressed: c.startScan),
            ]),
            const SizedBox(height: 6),
            Row(children: [
              Icon(Icons.circle, size: 12, color: st.color),
              const SizedBox(width: 8),
              Expanded(child: Text(st.text)),
            ]),
            if (compat != null && compat.fit != CastFit.good) _warning(context, compat),
            if (c.error != CastError.none && c.phase != CastPhase.error) _errorBox(context),
            const SizedBox(height: 8),
            if (c.connected) ..._connectedPanel(context) else ..._deviceList(context),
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
      decoration: BoxDecoration(border: Border.all(color: color), borderRadius: BorderRadius.circular(8)),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(Icons.warning_amber_rounded, color: color),
        const SizedBox(width: 8),
        Expanded(child: Text('${bad ? CastText.warnBad(l) : CastText.warnRisky(l)} $lines')),
      ]),
    );
  }

  Widget _errorBox(BuildContext ctx) {
    final color = Theme.of(ctx).colorScheme.error;
    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.10), borderRadius: BorderRadius.circular(8)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(_errorText(c.error)),
        if (c.error == CastError.permission)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton(onPressed: c.openAppSettings, child: Text(CastText.openSettings(l))),
          ),
      ]),
    );
  }

  List<Widget> _deviceList(BuildContext ctx) {
    return [
      if (c.scanning && c.devices.isEmpty)
        Padding(padding: const EdgeInsets.symmetric(vertical: 14), child: Text(CastText.scanning(l)))
      else if (c.devices.isEmpty && !c.connecting) ...[
        Padding(padding: const EdgeInsets.only(top: 6), child: Text(CastText.noneFound(l), style: const TextStyle(fontWeight: FontWeight.w600))),
        Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: Text(CastText.tips(l))),
      ],
      for (final d in c.devices)
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: Icon(d.isAudioOnly ? Icons.speaker : Icons.tv),
          title: Text(d.name),
          subtitle: Text([if (d.model.isNotEmpty) d.model else if (d.isAudioOnly) CastText.speaker(l), d.host].join(' · ')),
          enabled: !c.connecting,
          onTap: c.connecting ? null : () => _pick(d),
        ),
      const SizedBox(height: 4),
      Align(
        alignment: AlignmentDirectional.centerStart,
        child: TextButton.icon(onPressed: c.connecting ? null : _enterIp, icon: const Icon(Icons.edit), label: Text(CastText.enterIp(l))),
      ),
    ];
  }

  String _stateText() {
    if (c.reconnecting) return CastText.stReconnecting(l, c.device?.name ?? '');
    return switch (c.status.state) {
      CastPlayerState.loading => CastText.sending(l),
      CastPlayerState.buffering => CastText.buffering(l),
      CastPlayerState.playing => CastText.playing(l),
      CastPlayerState.paused => CastText.paused(l),
      CastPlayerState.idle => c.status.idleReason == 'FINISHED' ? CastText.finished(l) : CastText.ready(l),
    };
  }

  static String _fmt(Duration d) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${d.inHours > 0 ? '${d.inHours}:' : ''}${two(d.inMinutes % 60)}:${two(d.inSeconds % 60)}';
  }

  List<Widget> _connectedPanel(BuildContext ctx) {
    final dur = c.status.durationMs;
    final posMs = math.min(c.position.inMilliseconds, math.max(dur, 1));
    final playing = c.status.state == CastPlayerState.playing || c.status.state == CastPlayerState.buffering;
    return [
      if (c.nowTitle.isNotEmpty) Text(c.nowTitle, maxLines: 2, overflow: TextOverflow.ellipsis, style: Theme.of(ctx).textTheme.titleMedium),
      const SizedBox(height: 2),
      Text(_stateText()),
      Row(children: [
        Text(_fmt(Duration(milliseconds: (_dragPos ?? posMs.toDouble()).round()))),
        Expanded(
          child: Slider(
            max: dur > 0 ? dur.toDouble() : 1,
            value: (_dragPos ?? posMs.toDouble()).clamp(0, dur > 0 ? dur.toDouble() : 1).toDouble(),
            onChanged: dur > 0 ? (v) => setState(() => _dragPos = v) : null,
            onChangeEnd: dur > 0
                ? (v) {
                    c.seekTo(Duration(milliseconds: v.round()));
                    setState(() => _dragPos = null);
                  }
                : null,
          ),
        ),
        Text(_fmt(Duration(milliseconds: dur))),
      ]),
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        IconButton(iconSize: 30, icon: const Icon(Icons.replay_10), onPressed: () => c.seekRel(-10)),
        IconButton(iconSize: 52, icon: Icon(playing ? Icons.pause_circle : Icons.play_circle), onPressed: c.togglePlay),
        IconButton(iconSize: 30, icon: const Icon(Icons.forward_10), onPressed: () => c.seekRel(10)),
      ]),
      Row(children: [
        IconButton(icon: Icon(c.muted ? Icons.volume_off : Icons.volume_up), tooltip: CastText.volume(l), onPressed: c.toggleMute),
        Expanded(
          child: Slider(
            value: _dragVol ?? c.volume,
            onChanged: (v) => setState(() => _dragVol = v),
            onChangeEnd: (v) {
              c.setVolume(v);
              setState(() => _dragVol = null);
            },
          ),
        ),
      ]),
      if (c.subtitleAvailable)
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(CastText.subtitles(l)),
          value: c.subtitlesOn,
          onChanged: c.setSubtitles,
        ),
      const SizedBox(height: 8),
      FilledButton.icon(
        icon: const Icon(Icons.cast_connected),
        label: Text(CastText.stop(l)),
        onPressed: () async {
          await c.disconnect();
          if (mounted) Navigator.pop(ctx);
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
