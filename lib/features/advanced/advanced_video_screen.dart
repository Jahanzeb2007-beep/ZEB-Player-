import 'package:flutter/material.dart';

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
    if (!context.mounted) return;
    if (!allowed) {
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
              Icon(Icons.auto_fix_high, size: 56, color: theme.colorScheme.primary),
              const SizedBox(height: 16),
              Text('Advanced Video Enhancements', style: theme.textTheme.headlineSmall),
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
                  onPressed: _busy ? null : () => Navigator.of(context).pop(false),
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
  bool _sharpen = false, _enhance = false, _denoise = false, _deband = false, _color = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final allowed = await AdvancedVideoPrefs.isAllowed();
    final sharpen = await SmartSharpenSettings.load();
    final enhance = await VideoEnhanceSettings.load();
    final denoise = await VideoDenoiseSettings.load();
    final deband = await VideoDebandingSettings.load();
    final color = await AdvancedVideoPrefs.isColorOn();
    if (!mounted) return;
    setState(() {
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

  Widget _tile(IconData icon, String title, String subtitle, bool value, Future<void> Function(bool) onChanged) {
    return SwitchListTile(
      secondary: Icon(icon),
      title: Text(title),
      subtitle: Text(subtitle),
      value: value,
      onChanged: _allowed ? (v) => onChanged(v) : null,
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
                  subtitle: Text(_allowed ? 'Allowed' : 'Turned off'),
                  value: _allowed,
                  onChanged: (v) async {
                    setState(() => _allowed = v);
                    await AdvancedVideoPrefs.setAllowed(v);
                  },
                ),
                const Divider(),
                _tile(Icons.hd_outlined, 'Smart Sharpen', 'Crisper edges and fine detail', _sharpen, _setSharpen),
                _tile(Icons.tune, 'Video Enhance', 'Contrast, brightness, saturation presets', _enhance, _setEnhance),
                _tile(Icons.blur_off, 'Video Denoise', 'Reduces grain and noise in dark scenes', _denoise, _setDenoise),
                _tile(Icons.gradient, 'Video Debanding', 'Smooths colour bands in skies and gradients', _deband, _setDeband),
                _tile(Icons.thermostat, 'Gamma & Color Temperature', 'Warmer or cooler picture, per video', _color, _setColor),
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
