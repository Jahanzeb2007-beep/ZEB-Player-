import 'package:flutter/material.dart';

import 'video_debanding_settings.dart';

class VideoDebandingPanel extends StatefulWidget {
  const VideoDebandingPanel({
    super.key,
    required this.initialSettings,
    required this.supported,
    required this.onApply,
    required this.onSave,
  });

  final VideoDebandingSettings initialSettings;
  final bool supported;
  final ValueChanged<VideoDebandingSettings> onApply;
  final ValueChanged<VideoDebandingSettings> onSave;

  @override
  State<VideoDebandingPanel> createState() => _VideoDebandingPanelState();
}

class _VideoDebandingPanelState extends State<VideoDebandingPanel> {
  late VideoDebandingSettings _settings;

  @override
  void initState() {
    super.initState();
    _settings = widget.initialSettings;
  }

  void _update(VideoDebandingSettings value, {bool save = false}) {
    setState(() => _settings = value);
    widget.onApply(value);
    if (save) widget.onSave(value);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final active = widget.supported && _settings.enabled;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Video Debanding',
          style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        Text(
          widget.supported
              ? 'Reduces visible color bands in skies, shadows and smooth gradients for the current video.'
              : 'Not available for this video right now. It turns on automatically when supported.',
          style: theme.textTheme.bodySmall,
        ),
        const SizedBox(height: 12),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Video Debanding'),
          subtitle: Text(_settings.enabled ? 'Effect is ON' : 'Effect is OFF'),
          value: _settings.enabled,
          onChanged: widget.supported
              ? (value) =>
                    _update(_settings.copyWith(enabled: value), save: true)
              : null,
        ),
        Opacity(
          opacity: active ? 1 : 0.45,
          child: IgnorePointer(
            ignoring: !active,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Debanding strength'),
                    Text('${_settings.strength.round()}%'),
                  ],
                ),
                Slider(
                  min: 0,
                  max: 100,
                  divisions: 20,
                  value: _settings.strength.clamp(0.0, 100.0).toDouble(),
                  onChanged: (value) =>
                      _update(_settings.copyWith(strength: value)),
                  onChangeEnd: (_) => widget.onSave(_settings),
                ),
                const SizedBox(height: 4),
                const Text('Processing profile'),
                const SizedBox(height: 8),
                SegmentedButton<VideoDebandingQuality>(
                  segments: const [
                    ButtonSegment(
                      value: VideoDebandingQuality.performance,
                      label: Text('Low'),
                    ),
                    ButtonSegment(
                      value: VideoDebandingQuality.balanced,
                      label: Text('Balanced'),
                    ),
                    ButtonSegment(
                      value: VideoDebandingQuality.detail,
                      label: Text('High'),
                    ),
                  ],
                  selected: {_settings.quality},
                  onSelectionChanged: (values) => _update(
                    _settings.copyWith(quality: values.first),
                    save: true,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Low uses fewer filter iterations. High can reduce stronger banding but costs more processing and may soften fine texture on older phones.',
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
