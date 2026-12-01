import 'package:flutter/material.dart';

class SleepSmartText {
  static const String awakeQuestion = 'Are you awake?';
  static const String awakeButton = "I'm awake";
  static const String resumeTitle = 'Resume playback?';
  static const String resumeMessage =
      'Resume from where you last stayed awake?';
  static const String resumeButton = 'Resume';
  static const String startOverButton = 'Start over';
}

class SleepWarningOverlay extends StatelessWidget {
  const SleepWarningOverlay({
    super.key,
    required this.secondsLeft,
    required this.onAwake,
  });

  final int secondsLeft;
  final VoidCallback onAwake;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Positioned.fill(
      child: Material(
        color: Colors.black54,
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Card(
                color: const Color(0xFF171A20),
                elevation: 12,
                margin: const EdgeInsets.all(20),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24),
                  side: const BorderSide(
                    color: Color(0xFF8AB4F8),
                    width: 1.5,
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 28,
                    vertical: 30,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.nightlight_round,
                        color: Color(0xFFFFD166),
                        size: 42,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        SleepSmartText.awakeQuestion,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.headlineSmall?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 22),
                      Text(
                        secondsLeft.clamp(0, 30).toString(),
                        textAlign: TextAlign.center,
                        style: theme.textTheme.displayLarge?.copyWith(
                          color: const Color(0xFFFFD166),
                          fontWeight: FontWeight.w800,
                          fontFeatures: const [],
                        ),
                      ),
                      const SizedBox(height: 24),
                      SizedBox(
                        width: double.infinity,
                        height: 58,
                        child: ElevatedButton(
                          onPressed: onAwake,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF8AB4F8),
                            foregroundColor: const Color(0xFF101820),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          child: Text(
                            SleepSmartText.awakeButton,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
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

Future<bool> askResumeFromAwake(
  BuildContext context,
  Duration position,
) async {
  final minutes = position.inMinutes;
  final seconds = position.inSeconds.remainder(60);
  final timestamp =
      '$minutes:${seconds.toString().padLeft(2, '0')}';

  final result = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) {
      return AlertDialog(
        title: const Text(SleepSmartText.resumeTitle),
        content: Text(
          '${SleepSmartText.resumeMessage} ($timestamp)',
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(dialogContext).pop(false);
            },
            child: const Text(SleepSmartText.startOverButton),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(dialogContext).pop(true);
            },
            child: const Text(SleepSmartText.resumeButton),
          ),
        ],
      );
    },
  );

  return result ?? false;
}
