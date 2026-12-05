import 'package:flutter/material.dart';

import 'video_enhance_settings.dart';

class VideoEnhancePanel extends StatefulWidget {
  const VideoEnhancePanel({
    super.key,
    required this.initialSettings,
    required this.supported,
    required this.onApply,
    required this.onSave,
  });

  final VideoEnhanceSettings initialSettings;
  final bool supported;
  final ValueChanged<VideoEnhanceSettings> onApply;
  final ValueChanged<VideoEnhanceSettings> onSave;

  @override
  State<VideoEnhancePanel> createState() => _VideoEnhancePanelState();
}

class _VideoEnhancePanelState extends State<VideoEnhancePanel> {
  late VideoEnhanceSettings _s;

  @override
  void initState() {
    super.initState();
    _s = widget.initialSettings;
  }

  void _update(VideoEnhanceSettings v, {bool save = false}) {
    setState(() => _s = v);
    widget.onApply(v);
    if (save) widget.onSave(v);
  }

  static String _presetLabel(VideoEnhancePreset p) => switch (p) {
    VideoEnhancePreset.natural => 'Natural',
    VideoEnhancePreset.cinema => 'Cinema',
    VideoEnhancePreset.vivid => 'Vivid',
    VideoEnhancePreset.warm => 'Warm',
    VideoEnhancePreset.custom => 'Custom',
  };

  Widget _slider(String label, double value, ValueChanged<double> onChanged) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [Text(label), Text('${value.round()}')],
        ),
        Slider(
          min: 0,
          max: 100,
          divisions: 100,
          value: value.clamp(0.0, 100.0).toDouble(),
          onChanged: onChanged,
          onChangeEnd: (_) => widget.onSave(_s),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Video Enhance',
          style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        Text(
          widget.supported
              ? 'Live contrast, brightness, saturation and sharpness for the current video.'
              : 'Not available for this video right now. It turns on automatically when supported.',
          style: theme.textTheme.bodySmall,
        ),
        const SizedBox(height: 12),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Video Enhance'),
          subtitle: Text(_s.enabled ? 'Effect is ON' : 'Effect is OFF'),
          value: _s.enabled,
          onChanged: widget.supported
              ? (v) => _update(_s.copyWith(enabled: v), save: true)
              : null,
        ),
        Opacity(
          opacity: widget.supported && _s.enabled ? 1 : 0.45,
          child: IgnorePointer(
            ignoring: !widget.supported || !_s.enabled,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  children: [
                    for (final p in VideoEnhancePreset.values)
                      ChoiceChip(
                        label: Text(_presetLabel(p)),
                        selected: _s.preset == p,
                        onSelected: (_) {
                          final base = VideoEnhanceSettings.presetSettings(p);
                          _update(
                            base.copyWith(
                              enabled: _s.enabled,
                              quality: _s.quality,
                            ),
                            save: true,
                          );
                        },
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                _slider(
                  'Sharpness',
                  _s.sharpness,
                  (v) => _update(
                    _s.copyWith(
                      sharpness: v,
                      preset: VideoEnhancePreset.custom,
                    ),
                  ),
                ),
                _slider(
                  'Contrast',
                  _s.contrast,
                  (v) => _update(
                    _s.copyWith(contrast: v, preset: VideoEnhancePreset.custom),
                  ),
                ),
                _slider(
                  'Brightness',
                  _s.brightness,
                  (v) => _update(
                    _s.copyWith(
                      brightness: v,
                      preset: VideoEnhancePreset.custom,
                    ),
                  ),
                ),
                _slider(
                  'Saturation',
                  _s.saturation,
                  (v) => _update(
                    _s.copyWith(
                      saturation: v,
                      preset: VideoEnhancePreset.custom,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                const Text('Processing quality'),
                const SizedBox(height: 8),
                SegmentedButton<VideoEnhanceQuality>(
                  segments: const [
                    ButtonSegment(
                      value: VideoEnhanceQuality.low,
                      label: Text('Low'),
                    ),
                    ButtonSegment(
                      value: VideoEnhanceQuality.balanced,
                      label: Text('Balanced'),
                    ),
                    ButtonSegment(
                      value: VideoEnhanceQuality.high,
                      label: Text('High'),
                    ),
                  ],
                  selected: {_s.quality},
                  onSelectionChanged: (v) =>
                      _update(_s.copyWith(quality: v.first), save: true),
                ),
                const SizedBox(height: 8),
                Text(
                  'Quality sets the sharpen kernel: Low 3×3, Balanced 5×5, High 7×7.',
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
