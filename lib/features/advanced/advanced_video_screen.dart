import 'dart:async';
import 'package:flutter/material.dart';

import '../../engines/player_engine.dart';
import '../player/player_screen.dart';
import '../smart/edge_color_sampler.dart';
import '../smart/replay_scenes_screen.dart';
import '../smart/replay_tracker.dart';
import '../smart/smart_permission_gate.dart';
import '../smart/smart_settings.dart';
import '../smart/smart_text.dart';

import '../enhance/video_enhance_settings.dart';
import '../video_debanding/video_debanding_settings.dart';
import '../video_denoise/video_denoise_settings.dart';
import '../video_sharpen/smart_sharpen_settings.dart';
import 'advanced_video_prefs.dart';

/// Entry point used by Settings > Advanced.
class AdvancedVideoEntry {
  AdvancedVideoEntry._();

  static Future<void> open(BuildContext context) async {
    final allowed = await AdvancedVideoPrefs.isAllowed();
    final deviceOk = await AdvancedVideoPrefs.isDeviceSupported();
    if (!context.mounted) return;
    // Old phones skip the Allow screen: the page itself explains that the tools are not available.
    if (!allowed && deviceOk) {
      final ok = await Navigator.of(context).push<bool>(
        MaterialPageRoute<bool>(
          fullscreenDialog: true,
          builder: (_) => const _AllowScreen(),
        ),
      );
      if (ok != true || !context.mounted) return;
    }
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(builder: (_) => const AdvancedVideoScreen()),
    );
  }
}

class _AllowScreen extends StatefulWidget {
  const _AllowScreen();

  @override
  State<_AllowScreen> createState() => _AllowScreenState();
}

class _AllowScreenState extends State<_AllowScreen> {
  bool _busy = false;

  Future<void> _allow() async {
    if (_busy) return;
    setState(() => _busy = true);
    await AdvancedVideoPrefs.setAllowed(true);
    if (!mounted) return;
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Advanced')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.auto_fix_high,
                size: 56,
                color: theme.colorScheme.primary,
              ),
              const SizedBox(height: 16),
              Text(
                'Advanced Video Enhancements',
                style: theme.textTheme.headlineSmall,
              ),
              const SizedBox(height: 12),
              const Text(
                'Turn on extra picture tools that improve the video while it plays: '
                'sharpening, brightness / contrast / colour, noise reduction, banding '
                'removal, and gamma / colour temperature.',
              ),
              const SizedBox(height: 12),
              const Text(
                'Everything is OFF until you switch a tool on, and a tool only uses '
                'extra battery and processing while it is ON. ZEB picks the best way '
                'to run each tool for your video automatically.',
              ),
              const SizedBox(height: 12),
              const Text(
                'No extra Android permission is needed. Allow only unlocks the tools.',
              ),
              const Spacer(),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _busy ? null : _allow,
                  child: const Text('Allow'),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: TextButton(
                  onPressed: _busy
                      ? null
                      : () => Navigator.of(context).pop(false),
                  child: const Text('Not now'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class AdvancedVideoScreen extends StatefulWidget {
  const AdvancedVideoScreen({super.key});

  @override
  State<AdvancedVideoScreen> createState() => _AdvancedVideoScreenState();
}

class _AdvancedVideoScreenState extends State<AdvancedVideoScreen> {
  bool _loaded = false;
  bool _allowed = true;
  bool _deviceOk = true; // picture tools: Android 10 or newer
  bool _sharpen = false,
      _enhance = false,
      _denoise = false,
      _deband = false,
      _color = false;
  // Smart features (Replay-Loop Learning, Sleep-Smart Playback, Noise-Adaptive Audio, Mood-Sync Edge Glow).
  final SmartSettings _smart = SmartSettings.instance;
  bool _glowSupported = true; // Mood-Sync Edge Glow: Android 10 or newer only

  @override
  void initState() {
    super.initState();
    _smart.addListener(_onSmartChanged);
    unawaited(_load());
  }

  void _onSmartChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _smart.removeListener(_onSmartChanged);
    super.dispose();
  }

  Future<void> _load() async {
    final allowed = await AdvancedVideoPrefs.isAllowed();
    final sharpen = await SmartSharpenSettings.load();
    final enhance = await VideoEnhanceSettings.load();
    final denoise = await VideoDenoiseSettings.load();
    final deband = await VideoDebandingSettings.load();
    final color = await AdvancedVideoPrefs.isColorOn();
    await _smart.load();
    final glowSupported = await EdgeColorSampler.isSupported();
    final deviceOk = await AdvancedVideoPrefs.isDeviceSupported();
    if (!mounted) return;
    setState(() {
      _glowSupported = glowSupported;
      _deviceOk = deviceOk;
      _allowed = allowed;
      _sharpen = sharpen.enabled;
      _enhance = enhance.enabled;
      _denoise = denoise.enabled;
      _deband = deband.enabled;
      _color = color;
      _loaded = true;
    });
  }

  Future<void> _setSharpen(bool v) async {
    setState(() => _sharpen = v);
    await (await SmartSharpenSettings.load()).copyWith(enabled: v).save();
  }

  Future<void> _setEnhance(bool v) async {
    setState(() => _enhance = v);
    await (await VideoEnhanceSettings.load()).copyWith(enabled: v).save();
  }

  Future<void> _setDenoise(bool v) async {
    setState(() => _denoise = v);
    await (await VideoDenoiseSettings.load()).copyWith(enabled: v).save();
  }

  Future<void> _setDeband(bool v) async {
    setState(() => _deband = v);
    await (await VideoDebandingSettings.load()).copyWith(enabled: v).save();
  }

  Future<void> _setColor(bool v) async {
    setState(() => _color = v);
    await AdvancedVideoPrefs.setColorOn(v);
  }

  // ---------- Smart features ----------
  Future<void> _setReplay(bool v) async {
    await _smart.setValue(SmartKeys.replayOn, v);
    if (mounted) setState(() {});
  }

  /// Sleep-Smart works with motion + touch only (no permission needed).
  Future<void> _setSleep(bool v) async {
    await _smart.setValue(SmartKeys.sleepOn, v);
    if (mounted) setState(() {});
  }

  /// The microphone is optional. It is switched ON only if the user allows
  /// the permission; if not, the rest of Sleep-Smart keeps working.
  Future<void> _setSleepMic(bool v) async {
    if (v) {
      final bool granted = await SmartPermissionGate.ensure(
        context,
        SmartFeature.sleepMic,
      );
      if (!mounted) return;
      if (!granted) {
        await _smart.setValue(SmartKeys.sleepUseMic, false);
        if (mounted) setState(() {});
        return;
      }
    }
    await _smart.setValue(SmartKeys.sleepUseMic, v);
    if (mounted) setState(() {});
  }

  /// Noise-Adaptive Audio. Needs the microphone (loudness only) unless the manual
  /// level is used. The switch turns ON only after the user allows the permission.
  Future<void> _setNoise(bool v) async {
    if (v && !_smart.noiseManual) {
      final bool granted = await SmartPermissionGate.ensure(
        context,
        SmartFeature.noiseMic,
      );
      if (!mounted) return;
      if (!granted) {
        await _smart.setValue(SmartKeys.noiseOn, false);
        if (mounted) setState(() {});
        return;
      }
    }
    await _smart.setValue(SmartKeys.noiseOn, v);
    if (mounted) setState(() {});
  }

  Future<void> _setNoiseManual(bool manual) async {
    if (!manual && _smart.noiseOn) {
      // Going back to the microphone: ask the permission again if needed.
      final bool granted = await SmartPermissionGate.ensure(
        context,
        SmartFeature.noiseMic,
      );
      if (!mounted) return;
      if (!granted) return;
    }
    await _smart.setValue(SmartKeys.noiseManual, manual);
    if (mounted) setState(() {});
  }

  /// Mood-Sync Edge Glow: Android 10 or newer only. On older phones the switch stays
  /// OFF and a clear message is shown, so nothing runs and the phone is never slowed.
  Future<void> _setGlow(bool v) async {
    if (v) {
      final bool supported = await EdgeColorSampler.isSupported();
      if (!mounted) return;
      if (!supported) {
        await _smart.setValue(SmartKeys.glowOn, false);
        if (!mounted) return;
        setState(() => _glowSupported = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Not supported: Mood-Sync Edge Glow works only on Android 10 or newer, '
              'not on lower versions.',
            ),
            duration: Duration(seconds: 6),
          ),
        );
        return;
      }
    }
    await _smart.setValue(SmartKeys.glowOn, v);
    if (mounted) setState(() {});
  }

  Widget _slider(String label, int value, String key) {
    return Padding(
      padding: const EdgeInsets.only(left: 72, right: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('$label: $value%'),
          Slider(
            min: 0,
            max: 100,
            divisions: 20,
            value: value.toDouble(),
            onChanged: (double x) async {
              await _smart.setValue(key, x.round());
              if (mounted) setState(() {});
            },
          ),
        ],
      ),
    );
  }

  void _openReplayScenes() {
    unawaited(
      Navigator.of(context).push<void>(
        MaterialPageRoute<void>(
          builder: (_) => ReplayScenesScreen(
            onOpen: (ReplayMoment m) {
              if (m.videoUri.isEmpty) return;
              unawaited(
                Navigator.of(context).push<void>(
                  MaterialPageRoute<void>(
                    builder: (_) => PlayerScreen(
                      video: Video(<String, Object?>{
                        'name': m.videoName,
                        'uri': m.videoUri,
                        'path': '',
                      }),
                      startAtMs: m.startMs,
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  List<Widget> _smartSection(ThemeData theme) {
    return [
      const Divider(),
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
        child: Text('Smart Features', style: theme.textTheme.titleMedium),
      ),
      SwitchListTile(
        secondary: const Icon(Icons.replay_circle_filled_outlined),
        title: Text(SmartText.en['replayName']!),
        subtitle: Text(SmartText.en['replayDescription']!),
        value: _smart.replayOn,
        onChanged: _setReplay,
      ),
      if (_smart.replayOn) ...[
        ListTile(
          contentPadding: const EdgeInsets.only(left: 72, right: 16),
          leading: null,
          title: const Text('My Replayed Scenes'),
          trailing: const Icon(Icons.chevron_right),
          onTap: _openReplayScenes,
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(72, 0, 16, 8),
          child: Text(
            SmartText.en['replayLimit']!,
            style: theme.textTheme.bodySmall,
          ),
        ),
      ],
      SwitchListTile(
        secondary: const Icon(Icons.bedtime_outlined),
        title: Text(SmartText.en['sleepName']!),
        subtitle: const Text(
          'Notices when you may have fallen asleep (no touch + phone lying still) '
          'and asks before pausing.',
        ),
        value: _smart.sleepOn,
        onChanged: _setSleep,
      ),
      if (_smart.sleepOn) ...[
        SwitchListTile(
          contentPadding: const EdgeInsets.only(left: 72, right: 16),
          title: const Text('Also listen with the microphone (optional)'),
          subtitle: const Text(
            'Asks for microphone permission. Nothing is recorded.',
          ),
          value: _smart.sleepUseMic,
          onChanged: _setSleepMic,
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(72, 0, 16, 8),
          child: Text(
            SmartText.en['sleepLimit']!,
            style: theme.textTheme.bodySmall,
          ),
        ),
      ],
      SwitchListTile(
        secondary: const Icon(Icons.graphic_eq),
        title: Text(SmartText.en['noiseName']!),
        subtitle: const Text(
          'Raises the voices a little when the room around you is noisy, and lowers them again '
          'when it is quiet. Works with every video.',
        ),
        value: _smart.noiseOn,
        onChanged: _setNoise,
      ),
      if (_smart.noiseOn) ...[
        _slider(
          'Adaptation strength',
          _smart.noiseStrength,
          SmartKeys.noiseStrength,
        ),
        SwitchListTile(
          contentPadding: const EdgeInsets.only(left: 72, right: 16),
          title: const Text('Manual level (no microphone)'),
          subtitle: const Text(
            'Uses the level you choose below and does not listen to the room.',
          ),
          value: _smart.noiseManual,
          onChanged: _setNoiseManual,
        ),
        if (_smart.noiseManual)
          _slider(
            'Manual noise level',
            _smart.noiseManualLevel,
            SmartKeys.noiseManualLevel,
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(72, 0, 16, 8),
          child: Text(
            'The microphone is used only inside the app, only while a video plays, and only to measure '
            'how loud the room is. Nothing is recorded, saved or sent anywhere. While this is ON, ZEB Player '
            'picks the sound-effects engine automatically, like Audio Studio does. On the phone speaker the '
            'loudness is limited by the speaker itself.',
            style: theme.textTheme.bodySmall,
          ),
        ),
      ],
      SwitchListTile(
        secondary: const Icon(Icons.blur_circular),
        title: Text(SmartText.en['glowName']!),
        subtitle: Text(
          _glowSupported
              ? 'Soft colour glow around the video that follows the picture. No permission needed.'
              : 'Not supported on this phone: needs Android 10 or newer.',
        ),
        value: _smart.glowOn && _glowSupported,
        onChanged: _setGlow,
      ),
      if (_smart.glowOn && _glowSupported) ...[
        _slider('Glow strength', _smart.glowIntensity, SmartKeys.glowIntensity),
        _slider('Glow size', _smart.glowThickness, SmartKeys.glowThickness),
        SwitchListTile(
          contentPadding: const EdgeInsets.only(left: 72, right: 16),
          title: const Text('Turn off in Battery Saver'),
          value: _smart.glowOffInBatterySaver,
          onChanged: (bool v) async {
            await _smart.setValue(SmartKeys.glowOffInBatterySaver, v);
            if (mounted) setState(() {});
          },
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(72, 0, 16, 8),
          child: Text(
            'Works only on Android 10 or newer. The glow is drawn in the empty space around the video, so '
            'you see it when the picture does not fill the whole screen. Protected videos show no glow.',
            style: theme.textTheme.bodySmall,
          ),
        ),
      ],
    ];
  }

  Widget _tile(
    IconData icon,
    String title,
    String subtitle,
    bool value,
    Future<void> Function(bool) onChanged,
  ) {
    return SwitchListTile(
      secondary: Icon(icon),
      title: Text(title),
      subtitle: Text(_deviceOk ? subtitle : AdvancedVideoPrefs.unsupportedText),
      value: value && _deviceOk,
      onChanged: _allowed && _deviceOk ? (v) => onChanged(v) : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Advanced')),
      body: !_loaded
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(8, 8, 8, 24),
              children: [
                SwitchListTile(
                  secondary: const Icon(Icons.auto_fix_high),
                  title: const Text('Advanced Video Enhancements'),
                  subtitle: Text(
                    !_deviceOk
                        ? AdvancedVideoPrefs.unsupportedText
                        : (_allowed ? 'Allowed' : 'Turned off'),
                  ),
                  value: _allowed && _deviceOk,
                  onChanged: !_deviceOk
                      ? null
                      : (v) async {
                          setState(() => _allowed = v);
                          await AdvancedVideoPrefs.setAllowed(v);
                        },
                ),
                const Divider(),
                _tile(
                  Icons.hd_outlined,
                  'Smart Sharpen',
                  'Crisper edges and fine detail',
                  _sharpen,
                  _setSharpen,
                ),
                _tile(
                  Icons.tune,
                  'Video Enhance',
                  'Contrast, brightness, saturation presets',
                  _enhance,
                  _setEnhance,
                ),
                _tile(
                  Icons.blur_off,
                  'Video Denoise',
                  'Reduces grain and noise in dark scenes',
                  _denoise,
                  _setDenoise,
                ),
                _tile(
                  Icons.gradient,
                  'Video Debanding',
                  'Smooths colour bands in skies and gradients',
                  _deband,
                  _setDeband,
                ),
                _tile(
                  Icons.thermostat,
                  'Gamma & Color Temperature',
                  'Warmer or cooler picture, per video',
                  _color,
                  _setColor,
                ),
                ..._smartSection(theme),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                  child: Text(
                    'Switch a tool ON and it works automatically when you play a video. '
                    'Open the player menu > Advanced Video to fine-tune the strength or '
                    'compare Before / After. Tools you leave OFF use no extra power.',
                    style: theme.textTheme.bodySmall,
                  ),
                ),
              ],
            ),
    );
  }
}
