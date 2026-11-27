import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../engines/player_engine.dart';

typedef Cue = ({Duration start, Duration end, String text});

List<Cue> parseSubtitles(String raw) {
  final time = RegExp(r'(?:(\d+):)?(\d\d):(\d\d)[,.](\d{3})');
  Duration d(RegExpMatch m) => Duration(
      hours: int.parse(m[1] ?? '0'), minutes: int.parse(m[2]!),
      seconds: int.parse(m[3]!), milliseconds: int.parse(m[4]!));
  final cues = <Cue>[];
  for (final block in raw.replaceAll('\r', '').split(RegExp(r'\n\s*\n'))) {
    final lines = block.split('\n');
    final i = lines.indexWhere((l) => l.contains('-->'));
    if (i < 0) continue;
    final t = time.allMatches(lines[i]).toList();
    if (t.length < 2) continue;
    cues.add((start: d(t[0]), end: d(t[1]), text: lines.skip(i + 1).join('\n').replaceAll(RegExp(r'<[^>]+>'), '')));
  }
  return cues;
}

class PlayerScreen extends StatefulWidget {
  const PlayerScreen({super.key, required this.video});
  final Video video;
  @override
  State<PlayerScreen> createState() => _PlayerScreenState();
}

class _PlayerScreenState extends State<PlayerScreen> {
  PlayerEngine? engine;
  EngineKind kind = EngineKind.media3;
  final tried = <EngineKind>{};
  List<Cue> cues = [];
  Timer? timer;
  SharedPreferences? prefs;
  Duration resume = Duration.zero;
  int waited = 0;
  bool switching = false;
  String get key => 'pos:${widget.video.uri}';

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) {
      if (!mounted) return;
      prefs = p;
      resume = Duration(milliseconds: p.getInt(key) ?? 0);
      use(EngineKind.values[p.getInt('engine') ?? 0]);
      timer = Timer.periodic(const Duration(milliseconds: 500), (_) => tick());
    });
  }

  Future<void> use(EngineKind k) async {
    switching = true;
    final old = engine;
    if (old != null && old.ready) resume = old.position;
    setState(() => engine = null);
    await old?.dispose();
    if (!mounted) return;
    tried.add(k);
    waited = 0;
    setState(() { kind = k; engine = PlayerEngine.create(k, widget.video); });
    switching = false;
  }

  void tick() {
    final e = engine;
    if (e == null || switching) return;
    if (e.ready) {
      if (resume > Duration.zero) {
        e.seek(resume);
        resume = Duration.zero;
      } else {
        prefs?.setInt(key, e.position.inMilliseconds);
      }
    } else if (e.failed || ++waited > 30) {
      // Automatic fallback: try each engine once.
      final next = EngineKind.values.where((k) => !tried.contains(k));
      if (next.isNotEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Switching to ${next.first.label}')));
        use(next.first);
        return;
      }
    }
    setState(() {});
  }

  Future<void> loadSubtitle() async {
    final text = await const MethodChannel('zeb/media').invokeMethod<String>('pickSubtitle');
    if (text != null && mounted) setState(() => cues = parseSubtitles(text));
  }

  @override
  void dispose() {
    timer?.cancel();
    engine?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final e = engine;
    final pos = e?.position ?? Duration.zero;
    final max = (e?.duration.inMilliseconds ?? 0).toDouble();
    final sub = cues.where((c) => pos >= c.start && pos <= c.end).map((c) => c.text).join('\n');
    return Theme(
      data: ThemeData.dark(),
      child: Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(title: Text(widget.video.name), actions: [
          IconButton(icon: const Icon(Icons.subtitles), onPressed: loadSubtitle),
          PopupMenuButton<EngineKind>(
            icon: const Icon(Icons.memory),
            initialValue: kind,
            onSelected: (k) { tried.clear(); use(k); },
            itemBuilder: (_) => [for (final k in EngineKind.values) PopupMenuItem(value: k, child: Text(k.label))],
          ),
        ]),
        body: SafeArea(
          child: Column(children: [
            Expanded(
              child: Stack(fit: StackFit.expand, children: [
                if (e != null) e.view,
                if (e == null || !e.ready) Center(child: e?.failed == true ? const Text('Cannot play this video') : const CircularProgressIndicator()),
                if (sub.isNotEmpty)
                  Align(alignment: Alignment.bottomCenter, child: Text(sub, textAlign: TextAlign.center, style: const TextStyle(fontSize: 18, backgroundColor: Colors.black54))),
              ]),
            ),
            Row(children: [
              IconButton(
                icon: Icon(e?.playing == true ? Icons.pause : Icons.play_arrow),
                onPressed: e == null ? null : () => e.setPlaying(!e.playing),
              ),
              Expanded(
                child: Slider(
                  max: max > 0 ? max : 1,
                  value: pos.inMilliseconds.toDouble().clamp(0, max > 0 ? max : 1),
                  onChanged: max > 0 ? (v) => e!.seek(Duration(milliseconds: v.round())) : null,
                ),
              ),
              Text('${pos.toString().split('.').first}  '),
            ]),
          ]),
        ),
      ),
    );
  }
}
