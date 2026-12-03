import 'package:flutter/material.dart';
import 'video_color_settings.dart';

class VideoColorPanel extends StatefulWidget {
  const VideoColorPanel({
    super.key,
    required this.initialSettings,
    required this.initialCompareOriginal,
    required this.supported,
    required this.onApply,
    required this.onSave,
    required this.onCompare,
    required this.onReset,
  });

  final VideoColorSettings initialSettings;
  final bool initialCompareOriginal;
  final bool supported;
  final ValueChanged<VideoColorSettings> onApply;
  final ValueChanged<VideoColorSettings> onSave;
  final ValueChanged<bool> onCompare;
  final VoidCallback onReset;

  @override
  State<VideoColorPanel> createState() => _VideoColorPanelState();
}

class _VideoColorPanelState extends State<VideoColorPanel> {
  late VideoColorSettings settings = widget.initialSettings;
  late bool compareOriginal = widget.initialCompareOriginal;

  void _change(VideoColorSettings value) {
    setState(() => settings = value);
    widget.onApply(value);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Gamma & Color Temperature',
              style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          Text(widget.supported
              ? 'Live picture adjustment for the current video.'
              : 'Not available for this video right now. It turns on automatically when supported.'),
          const SizedBox(height: 10),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Enable color enhancement'),
            subtitle:
                const Text('Applies immediately while the video is playing'),
            value: settings.enabled,
            onChanged: widget.supported
                ? (v) => _change(settings.copyWith(enabled: v))
                : null,
          ),
          Opacity(
              opacity: settings.enabled && widget.supported ? 1 : 0.45,
              child: IgnorePointer(
                ignoring: !settings.enabled || !widget.supported,
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        const Expanded(child: Text('Gamma')),
                        Text(settings.gamma.toStringAsFixed(2))
                      ]),
                      Slider(
                          value: settings.gamma,
                          min: 0.5,
                          max: 2.0,
                          divisions: 60,
                          onChanged: (v) =>
                              _change(settings.copyWith(gamma: v))),
                      const Text(
                          '1.00 = original gamma; lower darkens midtones, higher brightens them.'),
                      const SizedBox(height: 8),
                      Row(children: [
                        const Expanded(child: Text('Color temperature')),
                        Text('${settings.temperature.round()} K')
                      ]),
                      Slider(
                          value: settings.temperature,
                          min: 2500,
                          max: 7500,
                          divisions: 50,
                          onChanged: (v) =>
                              _change(settings.copyWith(temperature: v))),
                      const Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('Warm'),
                            Text('Neutral 6500K'),
                            Text('Cool')
                          ]),
                    ]),
              )),
          const Divider(height: 24),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Before / After comparison'),
            subtitle: Text(compareOriginal
                ? 'Showing original video without ZEB picture filters'
                : 'Showing enhanced video'),
            value: compareOriginal,
            onChanged: widget.supported
                ? (v) {
                    setState(() => compareOriginal = v);
                    widget.onCompare(v);
                  }
                : null,
          ),
          const SizedBox(height: 8),
          Row(children: [
            TextButton.icon(
                onPressed: () {
                  const defaults = VideoColorSettings();
                  _change(defaults);
                  setState(() => compareOriginal = false);
                  widget.onCompare(false);
                  widget.onReset();
                },
                icon: const Icon(Icons.restart_alt),
                label: const Text('Reset')),
            const Spacer(),
            FilledButton.icon(
                onPressed: () => widget.onSave(settings),
                icon: const Icon(Icons.save),
                label: const Text('Save for this video')),
          ]),
          const SizedBox(height: 8),
          const Text(
              'Profiles are stored locally on this device. Temperature is an approximate RGB tint, not display calibration.',
              style: TextStyle(fontSize: 12, color: Colors.grey)),
        ]);
  }
}
