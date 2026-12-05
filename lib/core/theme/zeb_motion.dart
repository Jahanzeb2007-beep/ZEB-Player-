import 'dart:async';
import 'package:flutter/material.dart';

/// Light, premium motion used across the app. Every piece here is a single short animation
/// that runs once (or while a finger is down): no repeating animation, no blur, no shaders, so
/// the app stays fast and cool on weak phones.

/// Fades and slides its child in once, a few tens of milliseconds later for each [index]
/// (only the first [maxStagger] items are delayed, so long lists never wait).
class ZebReveal extends StatefulWidget {
  const ZebReveal({
    super.key,
    required this.child,
    this.index = 0,
    this.maxStagger = 8,
    this.dy = 14,
  });

  final Widget child;
  final int index;
  final int maxStagger;
  final double dy;

  @override
  State<ZebReveal> createState() => _ZebRevealState();
}

class _ZebRevealState extends State<ZebReveal>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
  );
  late final Animation<double> _a = CurvedAnimation(
    parent: _c,
    curve: Curves.easeOutCubic,
  );

  @override
  void initState() {
    super.initState();
    // Only the first items (what is on screen when a list opens) are animated. Items that scroll in
    // later appear at once, so fast scrolling never shows empty rows.
    if (widget.index >= widget.maxStagger) {
      _c.value = 1;
      return;
    }
    unawaited(
      Future<void>.delayed(Duration(milliseconds: 40 * widget.index), () {
        if (mounted) _c.forward();
      }),
    );
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _a,
      child: widget.child,
      builder: (context, child) => Opacity(
        opacity: _a.value,
        child: Transform.translate(
          offset: Offset(0, (1 - _a.value) * widget.dy),
          child: child,
        ),
      ),
    );
  }
}

/// One-time entrance for a whole screen (app open): soft fade with a very small zoom-in.
class ZebEntrance extends StatefulWidget {
  const ZebEntrance({super.key, required this.child});

  final Widget child;

  @override
  State<ZebEntrance> createState() => _ZebEntranceState();
}

class _ZebEntranceState extends State<ZebEntrance>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 650),
  )..forward();
  late final Animation<double> _a = CurvedAnimation(
    parent: _c,
    curve: Curves.easeOutCubic,
  );

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _a,
      child: widget.child,
      builder: (context, child) => Opacity(
        opacity: _a.value.clamp(0.0, 1.0),
        child: Transform.scale(scale: 0.985 + 0.015 * _a.value, child: child),
      ),
    );
  }
}

/// Shows [child] with a short fade (and a tiny rise) and fades it out again. After the fade-out the
/// child is removed, so a hidden player bar costs nothing. While hidden it takes no touches.
class ZebFade extends StatefulWidget {
  const ZebFade({
    super.key,
    required this.visible,
    required this.child,
    this.duration = const Duration(milliseconds: 220),
  });

  final bool visible;
  final Widget child;
  final Duration duration;

  @override
  State<ZebFade> createState() => _ZebFadeState();
}

class _ZebFadeState extends State<ZebFade> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: widget.duration,
    value: widget.visible ? 1 : 0,
  );
  late final Animation<double> _a = CurvedAnimation(
    parent: _c,
    curve: Curves.easeOutCubic,
    reverseCurve: Curves.easeInCubic,
  );
  Widget? _held;

  @override
  void initState() {
    super.initState();
    if (widget.visible) _held = widget.child;
  }

  @override
  void didUpdateWidget(ZebFade old) {
    super.didUpdateWidget(old);
    if (widget.visible) {
      _held = widget.child; // keep it fresh while it is shown
      _c.forward();
    } else {
      _c.reverse();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _a,
      builder: (context, _) {
        final held = _held;
        if (held == null || (_c.isDismissed && !widget.visible))
          return const SizedBox.shrink();
        return IgnorePointer(
          ignoring: !widget.visible,
          child: Opacity(
            opacity: _a.value,
            child: Transform.translate(
              offset: Offset(0, (1 - _a.value) * 8),
              child: held,
            ),
          ),
        );
      },
    );
  }
}

/// A press feedback for cards and tiles: shrinks very slightly while the finger is down.
class ZebPressable extends StatefulWidget {
  const ZebPressable({super.key, required this.child, this.scale = 0.97});

  final Widget child;
  final double scale;

  @override
  State<ZebPressable> createState() => _ZebPressableState();
}

class _ZebPressableState extends State<ZebPressable> {
  bool _down = false;

  void _set(bool v) {
    if (_down != v && mounted) setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) => _set(true),
      onPointerUp: (_) => _set(false),
      onPointerCancel: (_) => _set(false),
      child: AnimatedScale(
        scale: _down ? widget.scale : 1,
        duration: const Duration(milliseconds: 110),
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
}
