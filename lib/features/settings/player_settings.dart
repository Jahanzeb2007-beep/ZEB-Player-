import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../engines/audio_fx.dart';
import '../../engines/auto_engine.dart';
import '../clips/clip_sheet.dart';

/// Player settings. There is deliberately no engine picker: the app chooses
/// and remembers the best engine for every video by itself.
class PlayerSettings extends StatefulWidget {
  const PlayerSettings({super.key});
  @override
  State<PlayerSettings> createState() => _PlayerSettingsState();
}

class _PlayerSettingsState extends State<PlayerSettings> {
  SharedPreferences? p;
  AudioFx fx = const AudioFx();
  int sdk = 21;

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((v) async {
      final f = await AudioFx.load();
      int s = 21;
      try { s = await const MethodChannel('zeb/system').invokeMethod<int>('sdk') ?? 21; } catch (_) {}
      if (mounted) setState(() { p = v; fx = f; sdk = s; });
    });
  }

  Widget sw(String title, String key, bool def, {String? sub, Future<void> Function(bool)? after}) => SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(title),
        subtitle: sub == null ? null : Text(sub),
        value: p!.getBool(key) ?? def,
        onChanged: (v) async {
          await p!.setBool(key, v);
          await after?.call(v);
          setState(() {});
        },
      );

  @override
  Widget build(BuildContext context) {
    if (p == null) return const SizedBox();
    final h = Theme.of(context).textTheme.titleMedium;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Player', style: h),
      sw('Swipe to seek', 'g_seek', true),
      sw('Swipe left side for brightness', 'g_bright', true),
      sw('Swipe right side for volume', 'g_vol', true),
      sw('Double tap: 10 seconds back / forward', 'g_dtap', true),
      sw('Pinch to zoom', 'g_zoom', true),
      if (sdk >= 26) sw('Picture-in-picture when leaving the app', 'auto_pip', false),
      sw('Keep playing in background', 'bg_play', false,
          sub: 'Shows a "playing" notification. Android 13+ asks for notification permission.',
          after: (v) async {
            if (v) { try { await const MethodChannel('zeb/system').invokeMethod('requestNotifications'); } catch (_) {} }
          }),
      const SizedBox(height: 16),
      Text('Subtitles (local files only)', style: h),
      sw('Show subtitles when available', 'subs_on', true),
      sw('Dark background behind text', 'sub_bg', true),
      ListTile(
        contentPadding: EdgeInsets.zero,
        title: const Text('Text size'),
        subtitle: Slider(
          min: 12, max: 44, value: p!.getDouble('sub_size') ?? 20,
          onChanged: (v) async { await p!.setDouble('sub_size', v); setState(() {}); },
        ),
      ),
      const SizedBox(height: 16),
      Text('Audio Studio', style: h),
      Wrap(spacing: 8, children: [
        for (final pr in AudioFx.profiles)
          ChoiceChip(
            label: Text(pr == 'off' ? 'Off' : pr[0].toUpperCase() + pr.substring(1)),
            selected: fx.profile == pr,
            onSelected: (_) async { fx = fx.copyWith(profile: pr); await fx.save(); setState(() {}); },
          ),
      ]),
      Text('Volume boost ${fx.boost}%'),
      Slider(
        min: 100, max: 200, divisions: 20, value: fx.boost.toDouble(),
        onChanged: (v) => setState(() => fx = fx.copyWith(boost: v.round())),
        onChangeEnd: (_) => fx.save(),
      ),
      const SizedBox(height: 16),
      Text('Recording', style: h),
      ListTile(
        contentPadding: EdgeInsets.zero,
        leading: const Icon(Icons.folder),
        title: const Text('Clip save folder'),
        subtitle: Text(p!.getString('clip_tree') == null ? 'Not chosen yet' : 'Chosen'),
        trailing: TextButton(
          onPressed: () async { await chooseClipFolder(); p = await SharedPreferences.getInstance(); if (mounted) setState(() {}); },
          child: const Text('Change'),
        ),
      ),
      const SizedBox(height: 16),
      Text('Playback', style: h),
      ListTile(
        contentPadding: EdgeInsets.zero,
        leading: const Icon(Icons.auto_fix_high),
        title: const Text('Playback is automatic'),
        subtitle: const Text('ZEB picks and remembers the best way to play each video.'),
        trailing: TextButton(
          onPressed: () async {
            await AutoEngine.forgetAll();
            if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Learned playback choices cleared.')));
          },
          child: const Text('Reset'),
        ),
      ),
      const ListTile(contentPadding: EdgeInsets.zero, title: Text('YouTube'), subtitle: SelectableText('https://youtube.com/@movexcinema')),
      const SizedBox(height: 16),
    ]);
  }
}
