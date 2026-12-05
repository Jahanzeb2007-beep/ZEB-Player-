import 'dart:async';

import 'package:flutter/material.dart';
import 'package:youtube_player_iframe/youtube_player_iframe.dart';

import '../../core/theme/zeb_theme.dart';
import '../live/player_error_panel.dart';
import 'youtube_api.dart';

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

  /// From the official YouTube Data API (null = unknown, e.g. no key or no internet).
  YoutubeVideoInfo? _info;

  /// With an API key we wait for YouTube's answer before starting by itself (it may say
  /// "made for kids"). Without a key there is nothing to wait for.
  bool _apiDone = !YoutubeApi.instance.isConfigured;

  @override
  void initState() {
    super.initState();
    _controller = YoutubePlayerController.fromVideoId(
      videoId: widget.videoId,
      // Started by ZebPlayerFrame only when the player is really visible.
      autoPlay: false,
      params: const YoutubePlayerParams(
        showFullscreenButton: true,
        strictRelatedVideos: true,
        showControls: true,
      ),
    );
    unawaited(_askApi());
  }

  Future<void> _askApi() async {
    final info = await YoutubeApi.instance.video(widget.videoId);
    if (!mounted) return;
    setState(() {
      _info = info;
      _apiDone = true;
    });
  }

  /// Something the API already knows will fail, so say it at once instead of a black player.
  String? get _blockedReason {
    final i = _info;
    if (i == null) return null;
    if (i.privacyStatus == 'private') return 'video is private';
    if (!i.embeddable) return 'owner switched embedding off';
    return null;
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
                  // Made-for-kids videos never start by themselves.
                  autoStart: _apiDone && !(_info?.madeForKids ?? false),
                  blockedReason: _blockedReason,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
