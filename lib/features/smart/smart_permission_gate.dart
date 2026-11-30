import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'smart_text.dart';

enum SmartFeature {
  sleepMic,
  sleepCamera,
  noiseMic,
}

class SmartPermissionGate {
  SmartPermissionGate._();

  static const MethodChannel _channel = MethodChannel('zeb/smart');

  /// Shows the English explanation screen, then asks the system permission.
  /// Returns true only if the permission is granted.
  static Future<bool> ensure(
    BuildContext context,
    SmartFeature feature,
  ) async {
    final String kind =
        feature == SmartFeature.sleepCamera ? 'camera' : 'mic';

    try {
      // Do not show the explanation again when permission is already granted.
      final bool alreadyGranted = await _channel.invokeMethod<bool>(
            'permissionStatus',
            {'kind': kind},
          ) ??
          false;

      if (alreadyGranted) return true;

      if (!context.mounted) return false;

      final bool? result = await Navigator.of(context).push<bool>(
        MaterialPageRoute<bool>(
          fullscreenDialog: true,
          builder: (_) => _PermissionExplanationPage(kind: kind),
        ),
      );

      return result ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }
}

class _PermissionExplanationPage extends StatefulWidget {
  const _PermissionExplanationPage({required this.kind});

  final String kind;

  @override
  State<_PermissionExplanationPage> createState() =>
      _PermissionExplanationPageState();
}

class _PermissionExplanationPageState
    extends State<_PermissionExplanationPage> {
  static const MethodChannel _channel = MethodChannel('zeb/smart');

  bool _requesting = false;
  bool _denied = false;

  bool get _isCamera => widget.kind == 'camera';

  /// Text key prefix: 'cam' or 'mic' (see smart_text.dart).
  String get _prefix => _isCamera ? 'cam' : 'mic';

  String _t(String suffix) => SmartText.en['$_prefix$suffix']!;

  Future<void> _continue() async {
    if (_requesting || _denied) return;

    setState(() {
      _requesting = true;
    });

    bool granted = false;

    try {
      granted = await _channel.invokeMethod<bool>(
            'requestPermission',
            {'kind': widget.kind},
          ) ??
          false;
    } on PlatformException {
      granted = false;
    } on MissingPluginException {
      granted = false;
    }

    if (!mounted) return;

    if (granted) {
      Navigator.of(context).pop(true);
      return;
    }

    setState(() {
      _requesting = false;
      _denied = true;
    });
  }

  void _close() {
    Navigator.of(context).pop(false);
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;

    return PopScope(
      canPop: !_requesting,
      child: Scaffold(
        appBar: AppBar(
          automaticallyImplyLeading: false,
          title: Text(SmartText.en['permissionTitle']!),
          actions: [
            IconButton(
              tooltip: SmartText.en['close']!,
              onPressed: _requesting ? null : _close,
              icon: const Icon(Icons.close),
            ),
          ],
        ),
        body: SafeArea(
          // Scrollable so small phones and landscape never overflow.
          child: LayoutBuilder(
            builder: (context, box) => SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: (box.maxHeight - 48).clamp(0.0, double.infinity),
                ),
                child: IntrinsicHeight(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 12),
                      Icon(
                        _isCamera
                            ? Icons.remove_red_eye_outlined
                            : Icons.mic_none_rounded,
                        size: 64,
                        color: colors.primary,
                      ),
                      const SizedBox(height: 24),
                      Text(
                        _t('Title'),
                        style: Theme.of(context)
                            .textTheme
                            .headlineMedium
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 24),
                      _BulletLine(text: _t('Bullet1')),
                      const SizedBox(height: 18),
                      _BulletLine(text: _t('Bullet2')),
                      const SizedBox(height: 18),
                      _BulletLine(text: _t('Bullet3')),
                      if (_denied) ...[
                        const SizedBox(height: 28),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            // withAlpha exists on every Flutter version.
                            color: colors.primary.withAlpha(28),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            SmartText.en['permissionDenied']!,
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                        ),
                      ],
                      const Spacer(),
                      const SizedBox(height: 16),
                      if (_denied)
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton(
                            onPressed: _close,
                            child: Text(SmartText.en['close']!),
                          ),
                        )
                      else ...[
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton(
                            onPressed: _requesting ? null : _close,
                            child: Text(SmartText.en['notNow']!),
                          ),
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton(
                            onPressed: _requesting ? null : _continue,
                            child: _requesting
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : Text(SmartText.en['continue']!),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BulletLine extends StatelessWidget {
  const _BulletLine({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.only(top: 3),
          child: Icon(Icons.check_circle_outline, size: 21),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            text,
            style: Theme.of(context)
                .textTheme
                .bodyLarge
                ?.copyWith(height: 1.45),
          ),
        ),
      ],
    );
  }
}
