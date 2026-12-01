import '../../core/l10n/ui_strings.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../engines/decode_mode.dart';
import '../../engines/zeb_engine.dart';
import 'battery_guide.dart';
import '../player/gesture_actions.dart';
import '../../engines/auto_loud.dart';

String _gl(String code) => BatteryGuideText.langs.contains(code) ? code : 'en';

/// Player settings. There is deliberately no engine picker: the app chooses
/// and remembers the best engine for every video by itself.
class PlayerSettings extends StatefulWidget {
  const PlayerSettings({super.key});
  @override
  State<PlayerSettings> createState() => _PlayerSettingsState();
}

class _PlayerSettingsState extends State<PlayerSettings> {
  SharedPreferences? p;
  bool autoLoud = true;
  DecodeMode decode = DecodeMode.auto;
  int sdk = 21;

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((v) async {
      final f = await AutoLoud.isOn();
      final dm = await DecodePref.load();
      int s = 21;
      try { s = await const MethodChannel('zeb/system').invokeMethod<int>('sdk') ?? 21; } catch (_) {}
      if (mounted) setState(() { p = v; autoLoud = f; decode = dm; sdk = s; });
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

  /// Gesture Studio: for every swipe / double-tap the user picks the action.
  List<Widget> _gestureStudio(String lang) {
    final map = GestureMap.load(p!);
    return [
      const SizedBox(height: 8),
      Text(GestureText.title(lang), style: Theme.of(context).textTheme.titleSmall),
      Text(GestureText.hint(lang), style: Theme.of(context).textTheme.bodySmall),
      for (final slot in GestureSlot.values)
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(GestureText.slot(slot, lang)),
          trailing: DropdownButton<GestureAction>(
            value: map.of(slot),
            underline: const SizedBox(),
            items: [
              for (final a in slot.allowed)
                DropdownMenuItem(value: a, child: Text(GestureText.action(a, lang))),
            ],
            onChanged: (a) async {
              if (a == null) return;
              await p!.setString(slot.prefKey, a.name);
              if (mounted) setState(() {});
            },
          ),
        ),
      Align(
        alignment: AlignmentDirectional.centerStart,
        child: TextButton.icon(
          icon: const Icon(Icons.restart_alt),
          label: Text(GestureText.reset(lang)),
          onPressed: () async {
            await GestureMap.resetAll(p!);
            if (!mounted) return;
            setState(() {});
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(GestureText.resetDone(lang))));
          },
        ),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    if (p == null) return const SizedBox();
    final h = Theme.of(context).textTheme.titleMedium;
    final t = UiStrings.of(context);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(t.playerH, style: h),
      sw(t.pinch, 'g_zoom', true),
      ..._gestureStudio(t.locale.languageCode),
      if (sdk >= 26) sw(t.autoPip, 'auto_pip', false),
      sw(t.bgPlay, 'bg_play', false,
          sub: 'Shows a "playing" notification. Android 13+ asks for notification permission.',
          after: (v) async {
            if (v) { try { await const MethodChannel('zeb/system').invokeMethod('requestNotifications'); } catch (_) {} }
          }),
      ListTile(
        contentPadding: EdgeInsets.zero,
        leading: const Icon(Icons.battery_saver),
        title: Text(BatteryGuideText.title(_gl(t.locale.languageCode))),
        subtitle: Text(BatteryGuideText.tileSub(_gl(t.locale.languageCode))),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const BatteryGuideScreen())),
      ),
      const SizedBox(height: 16),
      Text(t.subsH, style: h),
      sw(t.showSubs, 'subs_on', true),
      sw(t.subBg, 'sub_bg', true),
      ListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(t.textSize),
        subtitle: Slider(
          min: 12, max: 44, value: p!.getDouble('sub_size') ?? 20,
          onChanged: (v) async { await p!.setDouble('sub_size', v); setState(() {}); },
        ),
      ),
      const SizedBox(height: 16),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(AutoLoudText.of('title', t.locale.languageCode)),
        subtitle: Text(AutoLoudText.of('sub', t.locale.languageCode)),
        value: autoLoud,
        onChanged: (b) async {
          setState(() => autoLoud = b);
          await AutoLoud.setOn(b);
        },
      ),
      const SizedBox(height: 16),
      Text(t.playbackH, style: h),
      ListTile(
        contentPadding: EdgeInsets.zero,
        leading: const Icon(Icons.auto_fix_high),
        title: Text(t.playbackAuto),
        subtitle: Text(t.playbackAutoSub),
        trailing: TextButton(
          onPressed: () async {
            await ZebEngine.forgetAll();
            if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Learned playback choices cleared.')));
          },
          child: Text(t.resetB),
        ),
      ),
      const SizedBox(height: 8),
      Text(DecodeText.title(t.locale.languageCode), style: Theme.of(context).textTheme.titleSmall),
      const SizedBox(height: 8),
      SizedBox(
        width: double.infinity,
        child: SegmentedButton<DecodeMode>(
          showSelectedIcon: false,
          segments: [
            for (final m in DecodeMode.values)
              ButtonSegment<DecodeMode>(value: m, label: Text(DecodeText.label(m, t.locale.languageCode), textAlign: TextAlign.center)),
          ],
          selected: {decode},
          onSelectionChanged: (s) async {
            await DecodePref.save(s.first);
            if (mounted) setState(() => decode = s.first);
          },
        ),
      ),
      const SizedBox(height: 6),
      Text(DecodeText.sub(decode, t.locale.languageCode), style: Theme.of(context).textTheme.bodySmall),
      Text(DecodeText.note(t.locale.languageCode), style: Theme.of(context).textTheme.bodySmall),
      const ListTile(contentPadding: EdgeInsets.zero, title: Text('YouTube'), subtitle: SelectableText('https://youtube.com/@movexcinema')),
      const SizedBox(height: 16),
    ]);
  }
}
