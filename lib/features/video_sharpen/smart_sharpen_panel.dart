import 'package:flutter/material.dart';

import 'smart_sharpen_settings.dart';

class SmartSharpenPanel extends StatefulWidget {
  const SmartSharpenPanel({
    super.key,
    required this.initialSettings,
    required this.supported,
    required this.onApply,
    required this.onSave,
  });

  final SmartSharpenSettings initialSettings;
  final bool supported;
  final ValueChanged<SmartSharpenSettings> onApply;
  final ValueChanged<SmartSharpenSettings> onSave;

  @override
  State<SmartSharpenPanel> createState() => _SmartSharpenPanelState();
}

class _SmartSharpenPanelState extends State<SmartSharpenPanel> {
  late SmartSharpenSettings _settings;

  @override
  void initState() {
    super.initState();
    _settings = widget.initialSettings;
  }

  void _update(SmartSharpenSettings value, {bool save = false}) {
    setState(() => _settings = value);
    widget.onApply(value);
    if (save) widget.onSave(value);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Advanced Smart Sharpen',
          style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        Text(
          widget.supported
              ? 'Live sharpening for the current video.'
              : 'Not available for this video right now. It turns on automatically when supported.',
          style: theme.textTheme.bodySmall,
        ),
        const SizedBox(height: 12),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Smart Sharpen'),
          subtitle: Text(_settings.enabled ? 'Effect is ON' : 'Effect is OFF'),
          value: _settings.enabled,
          onChanged: (value) =>
              _update(_settings.copyWith(enabled: value), save: true),
        ),
        Opacity(
          opacity: widget.supported && _settings.enabled ? 1 : 0.45,
          child: IgnorePointer(
            ignoring: !widget.supported || !_settings.enabled,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Sharpen strength'),
                    Text('${(_settings.amount * 100 / 1.5).round()}%'),
                  ],
                ),
                Slider(
                  min: 0,
                  max: 1.5,
                  divisions: 30,
                  value: _settings.amount.clamp(0.0, 1.5).toDouble(),
                  onChanged: (value) =>
                      _update(_settings.copyWith(amount: value)),
                  onChangeEnd: (_) => widget.onSave(_settings),
                ),
                const SizedBox(height: 4),
                const Text('Processing quality'),
                const SizedBox(height: 8),
                SegmentedButton<SmartSharpenQuality>(
                  segments: const [
                    ButtonSegment(
                      value: SmartSharpenQuality.performance,
                      label: Text('Low'),
                    ),
                    ButtonSegment(
                      value: SmartSharpenQuality.balanced,
                      label: Text('Balanced'),
                    ),
                    ButtonSegment(
                      value: SmartSharpenQuality.detail,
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
                  'Low uses a 3×3 kernel, Balanced 5×5, and High 7×7. Higher quality can use more processing power.',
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
