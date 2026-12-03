import 'package:flutter/material.dart';
import 'package:youtube_player_iframe/youtube_player_iframe.dart';

/// YouTube links play in YouTube's own official player, inside a ZEB screen. ZEB never
/// extracts or downloads the video stream, which keeps this within YouTube's terms.
/// (Needs the `youtube_player_iframe` package, see docs/STREAMING_INTEGRATION.md.)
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
          showFullscreenButton: true, strictRelatedVideos: true),
    );
  }

  @override
  void dispose() {
    _controller.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return YoutubePlayerScaffold(
      controller: _controller,
      builder: (context, player) => Scaffold(
        appBar: AppBar(
            title: Text(widget.title.isEmpty ? 'YouTube' : widget.title,
                maxLines: 1, overflow: TextOverflow.ellipsis)),
        body: Center(child: player),
      ),
    );
  }
}
