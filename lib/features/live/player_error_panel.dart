import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:youtube_player_iframe/youtube_player_iframe.dart';

import '../streaming/streaming_strings.dart';

/// The screen shown over the player when YouTube cannot play a video (embedding switched off,
/// age-restricted, removed, private ...). Before this existed the person only saw YouTube's own
/// short error text and had no way to go on.
class PlayerErrorPanel extends StatelessWidget {
  const PlayerErrorPanel({
    super.key,
    required this.onRetry,
    required this.link,
    this.onNext,
    this.code = '',
  });

  /// Tries the same video again.
  final VoidCallback onRetry;

  /// Plays another live channel. When null the button is not shown.
  final VoidCallback? onNext;

  /// The YouTube link copied by "Copy link" (so it can be opened in the YouTube app or browser).
  final String link;

  /// Technical name of the error, shown small for support. May be empty.
  final String code;

  @override
  Widget build(BuildContext context) {
    final s = StreamingStrings.of(context);
    final cs = Theme.of(context).colorScheme;
    return ColoredBox(
      color: Colors.black,
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.error_outline_rounded, color: cs.error, size: 34),
              const SizedBox(height: 8),
              Text(
                s.t('playerErrTitle'),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  fontSize: 16,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                s.t('playerErrBody'),
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white70, fontSize: 12.5),
              ),
              if (code.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  code,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white38, fontSize: 11),
                ),
              ],
              const SizedBox(height: 12),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilledButton.tonalIcon(
                    onPressed: onRetry,
                    icon: const Icon(Icons.refresh_rounded, size: 18),
                    label: Text(s.t('retry')),
                  ),
                  if (onNext != null)
                    FilledButton.icon(
                      onPressed: onNext,
                      icon: const Icon(Icons.skip_next_rounded, size: 18),
                      label: Text(s.t('nextChannel')),
                    ),
                  OutlinedButton.icon(
                    onPressed: () => unawaited(_copy(context, s)),
                    icon: const Icon(Icons.link_rounded, size: 18),
                    label: Text(s.t('copyLink')),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _copy(BuildContext context, StreamingStrings s) async {
    final messenger = ScaffoldMessenger.maybeOf(context);
    final text = s.t('linkCopied');
    try {
      await Clipboard.setData(ClipboardData(text: link));
    } on Object catch (_) {
      return;
    }
    messenger?.showSnackBar(SnackBar(content: Text(text)));
  }
}

/// Puts [PlayerErrorPanel] on top of the player as soon as YouTube reports an error, and
/// leaves the player alone otherwise.
class PlayerErrorGuard extends StatelessWidget {
  const PlayerErrorGuard({
    super.key,
    required this.controller,
    required this.player,
    required this.videoId,
    this.onNext,
  });

  final YoutubePlayerController controller;
  final Widget player;
  final String videoId;
  final VoidCallback? onNext;

  @override
  Widget build(BuildContext context) {
    return YoutubeValueBuilder(
      controller: controller,
      builder: (context, value) {
        return Stack(
          children: [
            player,
            if (value.hasError)
              Positioned.fill(
                child: PlayerErrorPanel(
                  code: '${value.error}',
                  link: 'https://www.youtube.com/watch?v=$videoId',
                  onNext: onNext,
                  onRetry: () =>
                      unawaited(controller.loadVideoById(videoId: videoId)),
                ),
              ),
          ],
        );
      },
    );
  }
}
