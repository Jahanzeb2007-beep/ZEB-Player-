import 'dart:async';
import '../../core/l10n/ui_strings.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../engines/decode_mode.dart';
import '../../engines/zeb_engine.dart';
import 'battery_guide.dart';
import '../player/gesture_actions.dart';
import '../../engines/auto_loud.dart';
import '../../engines/audio_fx.dart';
import '../audio/audio_studio_panel.dart';
import '../../core/stability/ignored_error.dart';

String _gl(String code) => BatteryGuideText.langs.contains(code) ? code : 'en';

/// The groups of player settings. Each one opens on its own page in Settings.
enum PlayerSection { player, playback }

/// Player settings. There is deliberately no engine picker: the app chooses
/// and remembers the best engine for every video by itself.
class PlayerSettings extends StatefulWidget {
  const PlayerSettings({super.key, this.section = PlayerSection.player});
  final PlayerSection section;
  @override
  State<PlayerSettings> createState() => _PlayerSettingsState();
}

class _PlayerSettingsState extends State<PlayerSettings> {
  SharedPreferences? p;
  bool autoLoud = true;
  DecodeMode decode = DecodeMode.auto;
  int sdk = 21;
  AudioFx fx = const AudioFx();

  @override
  void initState() {
    super.initState();
    unawaited(
      SharedPreferences.getInstance().then((v) async {
        final f = await AutoLoud.isOn();
        final dm = await DecodePref.load();
        final afx = await AudioFx.load();
        int s = 21;
        try {
          s =
              await const MethodChannel(
                'zeb/system',
              ).invokeMethod<int>('sdk') ??
              21;
        } on Object catch (caught) {
          ignoredError('player_settings.initState', caught);
        }
        if (mounted)
          setState(() {
            p = v;
            autoLoud = f;
            decode = dm;
            sdk = s;
            fx = afx;
          });
      }),
    );
  }

  Widget sw(
    String title,
    String key,
    bool def, {
    String? sub,
    Future<void> Function(bool)? after,
  }) => SwitchListTile(
    contentPadding: EdgeInsets.zero,
    title: Text(title),
    subtitle: sub == null ? null : Text(sub),
    value: p!.getBool(key) ?? def,
    onChanged: (v) async {
      await p!.setBool(key, v);
      await after?.call(v);
      if (mounted) setState(() {});
    },
  );

  /// Gesture Studio: for every swipe / double-tap the user picks the action.
  List<Widget> _gestureStudio(String lang) {
    final map = GestureMap.load(p!);
    return [
      const SizedBox(height: 8),
      Text(
        GestureText.title(lang),
        style: Theme.of(context).textTheme.titleSmall,
      ),
      Text(
        GestureText.hint(lang),
        style: Theme.of(context).textTheme.bodySmall,
      ),
      for (final slot in GestureSlot.values)
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(GestureText.slot(slot, lang)),
          // Full-width dropdown under the title: long Urdu / Hindi action names can never
          // overflow the row (the old trailing dropdown did on narrow screens / big fonts).
          subtitle: DropdownButton<GestureAction>(
            isExpanded: true,
            value: map.of(slot),
            underline: const SizedBox(),
            items: [
              for (final a in slot.allowed)
                DropdownMenuItem(
                  value: a,
                  child: Text(
                    GestureText.action(a, lang),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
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
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(GestureText.resetDone(lang))),
            );
          },
        ),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    if (p == null) return const SizedBox();
    final t = UiStrings.of(context);
    final lang = t.locale.languageCode;
    final children = switch (widget.section) {
      PlayerSection.player => <Widget>[
        sw(t.pinch, 'g_zoom', true),
        ..._gestureStudio(lang),
        if (sdk >= 26) sw(t.autoPip, 'auto_pip', false),
        sw(
          'Eye comfort',
          'eye_comfort',
          true,
          sub:
              'A light warm shade that follows the room light while a film plays. Turn off for true colours.',
        ),
        sw(
          t.bgPlay,
          'bg_play',
          false,
          sub:
              'Shows a "playing" notification. Android 13+ asks for notification permission.',
          after: (v) async {
            if (v) {
              try {
                await const MethodChannel(
                  'zeb/system',
                ).invokeMethod('requestNotifications');
              } on Object catch (caught) {
                ignoredError('player_settings.build', caught);
              }
            }
          },
        ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.battery_saver),
          title: Text(BatteryGuideText.title(_gl(lang))),
          subtitle: Text(BatteryGuideText.tileSub(_gl(lang))),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const BatteryGuideScreen()),
          ),
        ),
      ],
      PlayerSection.playback => <Widget>[
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(AutoLoudText.of('title', lang)),
          subtitle: Text(AutoLoudText.of('sub', lang)),
          value: autoLoud,
          onChanged: (b) async {
            setState(() => autoLoud = b);
            await AutoLoud.setOn(b);
          },
        ),
        const SizedBox(height: 8),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.auto_fix_high),
          title: Text(t.playbackAuto),
          subtitle: Text(t.playbackAutoSub),
          trailing: TextButton(
            onPressed: () async {
              await ZebEngine.forgetAll();
              if (context.mounted)
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Learned playback choices cleared.'),
                  ),
                );
            },
            child: Text(t.resetB),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          DecodeText.title(lang),
          style: Theme.of(context).textTheme.titleSmall,
        ),
        const SizedBox(height: 8),
        SizedBox(
          width: double.infinity,
          child: SegmentedButton<DecodeMode>(
            showSelectedIcon: false,
            segments: [
              for (final m in DecodeMode.values)
                ButtonSegment<DecodeMode>(
                  value: m,
                  label: Text(
                    DecodeText.label(m, lang),
                    textAlign: TextAlign.center,
                  ),
                ),
            ],
            selected: {decode},
            onSelectionChanged: (s) async {
              await DecodePref.save(s.first);
              if (mounted) setState(() => decode = s.first);
            },
          ),
        ),
        const SizedBox(height: 6),
        Text(
          DecodeText.sub(decode, lang),
          style: Theme.of(context).textTheme.bodySmall,
        ),
        Text(
          DecodeText.note(lang),
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 16),
        // Audio Studio (boost, limiter, bass, equalizer ...). Saved here, applied by the
        // player the next time a video opens.
        ...audioStudioControls(
          fx: fx,
          lang: lang,
          onChange: (n) => setState(() => fx = n),
          onCommit: () {
            unawaited(fx.save());
          },
        ),
      ],
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: children,
    );
  }
}
