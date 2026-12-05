import 'dart:async';

import 'package:flutter/material.dart';
import 'package:youtube_player_iframe/youtube_player_iframe.dart';

import '../../core/theme/zeb_theme.dart';
import '../live/player_error_panel.dart';

/// YouTube links play in YouTube's own official player, inside a ZEB screen. ZEB never
/// extracts or downloads the video stream, which keeps this within YouTube's terms.
/// (Needs the `youtube_player_iframe` package.)
class YoutubeEmbedPage extends StatefulWidget {
  const YoutubeEmbedPage({super.key, required this.videoId, this.title = ''});
  final String videoId;
  final String title;

  @override
  State<YoutubeEmbedPage> createState() => _YoutubeEmbedPageState();
}

class _YoutubeEmbedPageState extends State<YoutubeEmbedPage> {
  late final YoutubePlayerController _controller;

  @override
  void initState() {
    super.initState();
    _controller = YoutubePlayerController.fromVideoId(
      videoId: widget.videoId,
      autoPlay: true,
      params: const YoutubePlayerParams(
        showFullscreenButton: true,
        strictRelatedVideos: true,
        showControls: true,
      ),
    );
  }

  @override
  void dispose() {
    unawaited(_controller.close());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: ZebTheme.dark(),
      child: Builder(
        builder: (context) {
          final cs = Theme.of(context).colorScheme;
          return YoutubePlayerScaffold(
            controller: _controller,
            builder: (context, player) => Scaffold(
              backgroundColor: cs.surface,
              appBar: AppBar(
                title: Text(
                  widget.title.isEmpty ? 'YouTube' : widget.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              body: Align(
                alignment: Alignment.topCenter,
                child: PlayerErrorGuard(
                  controller: _controller,
                  player: player,
                  videoId: widget.videoId,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
