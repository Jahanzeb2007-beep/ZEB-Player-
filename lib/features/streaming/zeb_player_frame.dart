import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:youtube_player_iframe/youtube_player_iframe.dart';

/// Puts YouTube's player on screen the way YouTube's embedded-player rules ask for:
///  * the player box is never smaller than 200 x 200 logical pixels (normally 16:9, full width);
///  * playback starts by itself only when the player is really visible (at least half of it on
///    screen, this page on top, app in front), never while it is hidden or behind another page;
///  * nothing is ever drawn on top of the player. Messages go under it (see [PlayerErrorGuard]).
class ZebPlayerFrame extends StatefulWidget {
  const ZebPlayerFrame({
    super.key,
    required this.controller,
    required this.player,
    this.autoStart = true,
  });

  final YoutubePlayerController controller;
  final Widget player;

  /// false = the person has to tap play (kids content, or the video is not allowed to start alone).
  final bool autoStart;

  /// YouTube asks for at least 200 x 200.
  static const double minSide = 200;

  /// Width and height of the player box for [availableWidth]: 16:9, never below [minSide].
  static Size boxSize(double availableWidth) {
    final w = math.max(availableWidth, minSide);
    final h = math.max(w * 9 / 16, minSide);
    return Size(w, h);
  }

  /// How much of [box] (global coordinates) is inside [screen], from 0 to 1.
  static double visibleFraction(Rect box, Size screen) {
    if (box.isEmpty) return 0;
    final shown = box.intersect(Offset.zero & screen);
    if (shown.isEmpty || shown.width <= 0 || shown.height <= 0) return 0;
    return (shown.width * shown.height) / (box.width * box.height);
  }

  /// Autoplay is allowed only when the box is big enough and at least half of it is visible.
  static bool mayAutoplay(Rect box, Size screen) =>
      box.width >= minSide &&
      box.height >= minSide &&
      visibleFraction(box, screen) >= 0.5;

  @override
  State<ZebPlayerFrame> createState() => _ZebPlayerFrameState();
}

class _ZebPlayerFrameState extends State<ZebPlayerFrame>
    with WidgetsBindingObserver {
  Timer? _watch;
  bool _started = false;
  bool _foreground = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (widget.autoStart) _startWatching();
  }

  void _startWatching() {
    _watch ??= Timer.periodic(
      const Duration(milliseconds: 400),
      (_) => unawaited(_check()),
    );
  }

  @override
  void didUpdateWidget(ZebPlayerFrame old) {
    super.didUpdateWidget(old);
    if (widget.autoStart && !_started) {
      _startWatching();
    } else if (!widget.autoStart) {
      _watch?.cancel();
      _watch = null;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _watch?.cancel();
    super.dispose();
  }

  Future<void> _check() async {
    if (!mounted || _started || !widget.autoStart || !_foreground) return;
    // Another page on top of this one, or this page hidden (e.g. inside an inactive tab).
    final route = ModalRoute.of(context);
    if (route != null && !route.isCurrent) return;
    if (!TickerMode.of(context)) return;
    // Only start once YouTube says the video is loaded and waiting.
    final state = widget.controller.value.playerState;
    if (state != PlayerState.cued && state != PlayerState.unStarted) return;
    final ro = context.findRenderObject();
    if (ro is! RenderBox || !ro.attached || !ro.hasSize) return;
    final box = ro.localToGlobal(Offset.zero) & ro.size;
    final screen = MediaQuery.sizeOf(context);
    if (!ZebPlayerFrame.mayAutoplay(box, screen)) return;
    _started = true;
    _watch?.cancel();
    try {
      await widget.controller.playVideo();
    } on Object catch (_) {
      // If YouTube refuses, the person just taps play.
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final avail = c.maxWidth.isFinite
            ? c.maxWidth
            : MediaQuery.sizeOf(context).width;
        final size = ZebPlayerFrame.boxSize(avail);
        return SizedBox(
          width: size.width,
          height: size.height,
          child: widget.player,
        );
      },
    );
  }
}
