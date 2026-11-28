import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../engines/player_engine.dart';

/// One clip cut from the movie. Exported through Media3 Transformer on the
/// phone itself (no internet, no extra permission), always 1080x1920, 9:16.
class Clip {
  Clip(this.start, this.end);
  Duration start, end;
  String state = 'ready'; // ready, working, done, error
  double progress = 0;
  String? job, uri, msg;
  Duration get length => end - start;
}

String fmtDur(Duration d) {
  String two(int n) => n.toString().padLeft(2, '0');
  final h = d.inHours;
  return '${h > 0 ? '$h:' : ''}${two(d.inMinutes % 60)}:${two(d.inSeconds % 60)}';
}

const _ch = MethodChannel('zeb/clips');
const _targets = <(String, String?)>[
  ('YouTube', 'com.google.android.youtube'),
  ('TikTok', 'com.zhiliaoapp.musically'),
  ('Instagram', 'com.instagram.android'),
  ('Facebook', 'com.facebook.katana'),
  ('Snapchat', 'com.snapchat.android'),
  ('More...', null),
];

Future<String?> chooseClipFolder() async {
  final uri = await _ch.invokeMethod<String>('pickFolder');
  if (uri != null) await (await SharedPreferences.getInstance()).setString('clip_tree', uri);
  return uri;
}

class ClipSheet extends StatefulWidget {
  const ClipSheet({super.key, required this.video, required this.clips});
  final Video video;
  final List<Clip> clips;
  @override
  State<ClipSheet> createState() => _ClipSheetState();
}

class _ClipSheetState extends State<ClipSheet> {
  String? tree;
  bool fill = true, busy = false;

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) {
      if (mounted) setState(() { tree = p.getString('clip_tree'); fill = p.getBool('clip_fill') ?? true; });
    });
  }

  Future<void> pickFolder() async {
    final uri = await chooseClipFolder();
    if (mounted && uri != null) setState(() => tree = uri);
  }

  String get baseName {
    final n = widget.video.name;
    final dot = n.lastIndexOf('.');
    return (dot > 0 ? n.substring(0, dot) : n).replaceAll(RegExp(r'[^\w\- ]'), '_');
  }

  Future<void> exportAll() async {
    if (tree == null) await pickFolder();
    if (tree == null) return;
    setState(() => busy = true);
    for (var i = 0; i < widget.clips.length; i++) {
      final c = widget.clips[i];
      if (c.state == 'done') continue;
      try {
        c.state = 'working';
        c.progress = 0;
        c.job = await _ch.invokeMethod<String>('exportStart', {
          'uri': widget.video.uri,
          'startMs': c.start.inMilliseconds,
          'endMs': c.end.inMilliseconds,
          'name': '${baseName}_ZEB_${i + 1}',
          'fill': fill,
          'tree': tree,
        });
        while (mounted) {
          await Future.delayed(const Duration(milliseconds: 500));
          final s = await _ch.invokeMethod<Map>('exportStatus', {'job': c.job}) ?? {};
          c.progress = (s['progress'] as num?)?.toDouble() ?? 0;
          if (s['state'] == 'done') { c.state = 'done'; c.uri = s['uri'] as String?; break; }
          if (s['state'] == 'error') { c.state = 'error'; c.msg = s['msg'] as String?; break; }
          setState(() {});
        }
      } catch (e) {
        c.state = 'error';
        c.msg = '$e';
      }
      if (!mounted) return;
      setState(() {});
    }
    if (mounted) setState(() => busy = false);
  }

  Future<void> share(Clip c, String? pkg) async {
    try {
      await _ch.invokeMethod('share', {'uri': c.uri, 'package': pkg});
    } on PlatformException {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('That app is not installed.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final clips = widget.clips;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: ListView(shrinkWrap: true, children: [
          Text('Clips', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 4),
          const Text('Output: 9:16, 1080x1920, H.264/AAC, 30 or 60 FPS chosen from the movie, audio near -14 LUFS.', style: TextStyle(fontSize: 12)),
          const SizedBox(height: 12),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.folder),
            title: Text(tree == null ? 'Choose where to save' : 'Save folder chosen'),
            subtitle: const Text('Phone storage or SD card. You can change it later.'),
            trailing: TextButton(onPressed: busy ? null : pickFolder, child: Text(tree == null ? 'Choose' : 'Change')),
          ),
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(value: true, label: Text('Fill (crop sides)')),
              ButtonSegment(value: false, label: Text('Fit (black bars)')),
            ],
            selected: {fill},
            onSelectionChanged: busy ? null : (s) async {
              setState(() => fill = s.first);
              (await SharedPreferences.getInstance()).setBool('clip_fill', fill);
            },
          ),
          const SizedBox(height: 8),
          if (clips.isEmpty) const Padding(padding: EdgeInsets.all(16), child: Text('No clips yet. Tap the red record button while watching, then tap it again to stop.')),
          for (var i = 0; i < clips.length; i++) _row(i, clips[i]),
          const SizedBox(height: 8),
          FilledButton.icon(
            onPressed: busy || clips.isEmpty ? null : exportAll,
            icon: const Icon(Icons.movie_creation),
            label: Text(busy ? 'Exporting...' : 'Export all clips'),
          ),
          const SizedBox(height: 6),
          const Text('Low-quality sources are scaled up to 1080x1920 but will not gain real detail. Apps may limit video length; check the app you upload to.', style: TextStyle(fontSize: 11)),
        ]),
      ),
    );
  }

  Widget _row(int i, Clip c) => Card(
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(child: Text('Clip ${i + 1}:  ${fmtDur(c.start)} - ${fmtDur(c.end)}  (${fmtDur(c.length)})')),
              if (c.state != 'working')
                IconButton(
                  icon: const Icon(Icons.delete_outline),
                  onPressed: busy ? null : () => setState(() => widget.clips.removeAt(i)),
                ),
            ]),
            if (c.state == 'working') LinearProgressIndicator(value: c.progress > 0 ? c.progress : null),
            if (c.state == 'error') Text('Failed: ${c.msg ?? 'unknown error'}', style: const TextStyle(color: Colors.redAccent, fontSize: 12)),
            if (c.state == 'done') ...[
              const Text('Saved', style: TextStyle(color: Colors.greenAccent)),
              Wrap(spacing: 6, children: [
                for (final t in _targets) ActionChip(label: Text(t.$1), onPressed: () => share(c, t.$2)),
              ]),
            ],
          ]),
        ),
      );
}
