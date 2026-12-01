import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'edge_color_sampler.dart';

class EdgeGlowOverlay extends StatefulWidget {
  const EdgeGlowOverlay({
    super.key,
    required this.videoRect,
    required this.playing,
    required this.intensity,
    required this.thickness,
    required this.lowPower,
    this.freeze = false,
  });

  final Rect videoRect;
  final bool playing;
  final double intensity;
  final double thickness;
  final bool lowPower;

  /// While true the last colours stay on screen and nothing is sampled
  /// (used while the player controls cover the picture).
  final bool freeze;

  static bool hasRoom(Size screen, Rect video) {
    if (screen.width <= 0 || screen.height <= 0 || video.isEmpty) {
      return false;
    }

    final fillsScreen = video.left <= 0 &&
        video.top <= 0 &&
        video.right >= screen.width &&
        video.bottom >= screen.height;

    return !fillsScreen;
  }

  @override
  State<EdgeGlowOverlay> createState() => _EdgeGlowOverlayState();
}

class _EdgeGlowOverlayState extends State<EdgeGlowOverlay>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  static const Duration _animationDuration =
      Duration(milliseconds: 500);

  static const Duration _normalSampleInterval =
      Duration(milliseconds: 400);

  static const Duration _lowPowerSampleInterval =
      Duration(milliseconds: 1000);

  Timer? _sampleTimer;

  late final AnimationController _animationController;

  List<Color> _fromColors = <Color>[];
  List<Color> _toColors = <Color>[];

  ui.FragmentProgram? _program;
  ui.FragmentShader? _shader;

  bool _shaderFailed = false;
  bool _sampling = false;
  bool _appInBackground = false;

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addObserver(this);

    _animationController = AnimationController(
      vsync: this,
      duration: _animationDuration,
    )..addListener(_onAnimationChanged);

    _loadShader();
    _updateSampling();
  }

  @override
  void didUpdateWidget(covariant EdgeGlowOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.playing != widget.playing ||
        oldWidget.lowPower != widget.lowPower ||
        oldWidget.freeze != widget.freeze ||
        oldWidget.videoRect != widget.videoRect) {
      _updateSampling();
    }

    if (oldWidget.intensity != widget.intensity ||
        oldWidget.thickness != widget.thickness) {
      setState(() {});
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _appInBackground = state != AppLifecycleState.resumed;
    _updateSampling();
  }

  Future<void> _loadShader() async {
    try {
      final program = await ui.FragmentProgram.fromAsset(
        'shaders/edge_glow.frag',
      );

      final shader = program.fragmentShader();

      if (!mounted) {
        shader.dispose();
        return;
      }

      setState(() {
        _program = program;
        _shader = shader;
        _shaderFailed = false;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _program = null;
        _shader = null;
        _shaderFailed = true;
      });
    }
  }

  void _onAnimationChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  Duration get _sampleInterval {
    return widget.lowPower
        ? _lowPowerSampleInterval
        : _normalSampleInterval;
  }

  bool get _canSample {
    if (!mounted ||
        widget.freeze ||
        !widget.playing ||
        _appInBackground ||
        widget.intensity <= 0 ||
        widget.thickness <= 0) {
      return false;
    }

    return true;
  }

  void _updateSampling() {
    _sampleTimer?.cancel();
    _sampleTimer = null;

    if (!_canSample) {
      return;
    }

    _sampleColors();

    _sampleTimer = Timer.periodic(
      _sampleInterval,
      (_) => _sampleColors(),
    );
  }

  Future<void> _sampleColors() async {
    if (!_canSample || _sampling) {
      return;
    }

    _sampling = true;

    try {
      // FIX: the video rectangle is in logical pixels, PixelCopy needs window pixels.
      final dpr = View.of(context).devicePixelRatio;
      final r = widget.videoRect;

      final colors = await EdgeColorSampler.sample(
        Rect.fromLTRB(
          r.left * dpr,
          r.top * dpr,
          r.right * dpr,
          r.bottom * dpr,
        ),
      );

      if (!mounted) return;

      if (!_canSample) {
        _clearColors();
        return;
      }

      if (colors == null || colors.length != 16) {
        _clearColors();
        return;
      }

      _animateToColors(colors);
    } catch (_) {
      if (mounted) {
        _clearColors();
      }
    } finally {
      _sampling = false;
    }
  }

  void _animateToColors(List<Color> colors) {
    final current = _currentColors();

    _fromColors = current;
    _toColors = List<Color>.unmodifiable(colors);

    _animationController
      ..stop()
      ..value = 0
      ..forward();
  }

  List<Color> _currentColors() {
    if (_toColors.length != 16) {
      return <Color>[];
    }

    if (_fromColors.length != 16) {
      return _toColors;
    }

    final progress = Curves.easeInOut.transform(
      _animationController.value,
    );

    return List<Color>.generate(
      16,
      (index) => Color.lerp(
        _fromColors[index],
        _toColors[index],
        progress,
      )!,
      growable: false,
    );
  }

  void _clearColors() {
    _animationController.stop();

    if (_toColors.isEmpty && _fromColors.isEmpty) {
      return;
    }

    setState(() {
      _fromColors = <Color>[];
      _toColors = <Color>[];
      _animationController.value = 0;
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);

    _sampleTimer?.cancel();
    _animationController
      ..removeListener(_onAnimationChanged)
      ..dispose();

    _shader?.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.playing ||
        _appInBackground ||
        widget.intensity <= 0 ||
        widget.thickness <= 0) {
      return const SizedBox.shrink();
    }

    return RepaintBoundary(
      child: IgnorePointer(
        child: SizedBox.expand(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final screenSize = Size(
                constraints.maxWidth,
                constraints.maxHeight,
              );

              if (!EdgeGlowOverlay.hasRoom(
                screenSize,
                widget.videoRect,
              )) {
                return const SizedBox.shrink();
              }

              final colors = _currentColors();

              if (colors.length != 16) {
                return const SizedBox.shrink();
              }

              final painter = _shader != null && !_shaderFailed
                  ? _ShaderGlowPainter(
                      shader: _shader!,
                      colors: colors,
                      videoRect: widget.videoRect,
                      intensity: widget.intensity,
                      thickness: widget.thickness,
                    )
                  : _FallbackGlowPainter(
                      colors: colors,
                      videoRect: widget.videoRect,
                      intensity: widget.intensity,
                      thickness: widget.thickness,
                    );

              return CustomPaint(
                size: screenSize,
                painter: painter,
              );
            },
          ),
        ),
      ),
    );
  }
}

class _ShaderGlowPainter extends CustomPainter {
  _ShaderGlowPainter({
    required this.shader,
    required this.colors,
    required this.videoRect,
    required this.intensity,
    required this.thickness,
  });

  final ui.FragmentShader shader;
  final List<Color> colors;
  final Rect videoRect;
  final double intensity;
  final double thickness;

  @override
  void paint(Canvas canvas, Size size) {
    if (colors.length != 16 || size.isEmpty) {
      return;
    }

    // Each color occupies four float slots.
    for (var i = 0; i < 16; i++) {
      final color = colors[i];
      final base = i * 4;

      shader.setFloat(base, color.red / 255.0);
      shader.setFloat(base + 1, color.green / 255.0);
      shader.setFloat(base + 2, color.blue / 255.0);
      shader.setFloat(base + 3, color.opacity);
    }

    // Uniform order must match the shader declarations.
    shader.setFloat(64, size.width);
    shader.setFloat(65, size.height);

    shader.setFloat(66, videoRect.left);
    shader.setFloat(67, videoRect.top);
    shader.setFloat(68, videoRect.right);
    shader.setFloat(69, videoRect.bottom);

    shader.setFloat(70, _glowThickness(thickness));
    shader.setFloat(71, intensity.clamp(0.0, 100.0) / 100.0);

    canvas.drawRect(
      Offset.zero & size,
      Paint()..shader = shader,
    );
  }

  @override
  bool shouldRepaint(covariant _ShaderGlowPainter oldDelegate) {
    return oldDelegate.colors != colors ||
        oldDelegate.videoRect != videoRect ||
        oldDelegate.intensity != intensity ||
        oldDelegate.thickness != thickness ||
        oldDelegate.shader != shader;
  }
}

class _FallbackGlowPainter extends CustomPainter {
  _FallbackGlowPainter({
    required this.colors,
    required this.videoRect,
    required this.intensity,
    required this.thickness,
  });

  final List<Color> colors;
  final Rect videoRect;
  final double intensity;
  final double thickness;

  @override
  void paint(Canvas canvas, Size size) {
    if (colors.length != 16 || size.isEmpty) {
      return;
    }

    final rect = videoRect.intersect(Offset.zero & size);

    if (rect.isEmpty) {
      return;
    }

    final glowSize = _glowThickness(thickness);
    final opacity = intensity.clamp(0.0, 100.0) / 100.0;

    final blurPaint = Paint()
      ..maskFilter = ui.MaskFilter.blur(
        ui.BlurStyle.normal,
        glowSize * 0.35,
      )
      ..blendMode = BlendMode.screen;

    // Top edge: colors 0 to 3.
    _drawEdge(
      canvas: canvas,
      clip: Rect.fromLTRB(0, 0, size.width, rect.top),
      drawRect: Rect.fromLTRB(
        rect.left,
        rect.top - glowSize,
        rect.right,
        rect.top + 1,
      ),
      colors: colors.sublist(0, 4),
      opacity: opacity,
      paint: blurPaint,
      horizontal: true,
    );

    // Right edge: colors 4 to 7.
    _drawEdge(
      canvas: canvas,
      clip: Rect.fromLTRB(
        rect.right,
        0,
        size.width,
        size.height,
      ),
      drawRect: Rect.fromLTRB(
        rect.right - 1,
        rect.top,
        rect.right + glowSize,
        rect.bottom,
      ),
      colors: colors.sublist(4, 8),
      opacity: opacity,
      paint: blurPaint,
      horizontal: false,
    );

    // Bottom edge: colors 8 to 11.
    _drawEdge(
      canvas: canvas,
      clip: Rect.fromLTRB(
        0,
        rect.bottom,
        size.width,
        size.height,
      ),
      drawRect: Rect.fromLTRB(
        rect.left,
        rect.bottom - 1,
        rect.right,
        rect.bottom + glowSize,
      ),
      colors: colors.sublist(8, 12),
      opacity: opacity,
      paint: blurPaint,
      horizontal: true,
    );

    // Left edge: colors 12 to 15.
    _drawEdge(
      canvas: canvas,
      clip: Rect.fromLTRB(0, 0, rect.left, size.height),
      drawRect: Rect.fromLTRB(
        rect.left - glowSize,
        rect.top,
        rect.left + 1,
        rect.bottom,
      ),
      colors: colors.sublist(12, 16),
      opacity: opacity,
      paint: blurPaint,
      horizontal: false,
    );
  }

  void _drawEdge({
    required Canvas canvas,
    required Rect clip,
    required Rect drawRect,
    required List<Color> colors,
    required double opacity,
    required Paint paint,
    required bool horizontal,
  }) {
    if (clip.isEmpty || drawRect.isEmpty) {
      return;
    }

    final edgeColors = colors
        .map((color) => color.withOpacity(opacity))
        .toList(growable: false);

    final start = horizontal
        ? Offset(drawRect.left, drawRect.center.dy)
        : Offset(drawRect.center.dx, drawRect.top);

    final end = horizontal
        ? Offset(drawRect.right, drawRect.center.dy)
        : Offset(drawRect.center.dx, drawRect.bottom);

    final gradientPaint = Paint()
      ..shader = ui.Gradient.linear(
        start,
        end,
        edgeColors,
      )
      ..maskFilter = paint.maskFilter
      ..blendMode = paint.blendMode;

    canvas.save();
    canvas.clipRect(clip);
    canvas.drawRect(drawRect, gradientPaint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _FallbackGlowPainter oldDelegate) {
    return oldDelegate.colors != colors ||
        oldDelegate.videoRect != videoRect ||
        oldDelegate.intensity != intensity ||
        oldDelegate.thickness != thickness;
  }
}

double _glowThickness(double value) {
  final normalized = value.clamp(0.0, 100.0) / 100.0;
  return 8.0 + (normalized * 72.0);
}
