import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:my_reels/core/icons/material_symbols.dart';

/// Instagram-style double-tap heart: it pops in with an overshoot, settles,
/// releases a ring of tiny particles and fades away. Multiple instances can
/// overlap so rapid double-taps stack hearts on screen.
class InstagramHeartBurst extends StatefulWidget {
  const InstagramHeartBurst({super.key, this.size = 118, this.onCompleted});

  final double size;
  final VoidCallback? onCompleted;

  @override
  State<InstagramHeartBurst> createState() => _InstagramHeartBurstState();
}

class _InstagramHeartBurstState extends State<InstagramHeartBurst>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scale;
  late final Animation<double> _opacity;
  late final Animation<double> _rotation;
  late final Animation<double> _lift;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 880),
    );
    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed) widget.onCompleted?.call();
    });

    _scale = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween(
          begin: 0.0,
          end: 1.28,
        ).chain(CurveTween(curve: Curves.easeOutBack)),
        weight: 18,
      ),
      TweenSequenceItem(tween: Tween(begin: 1.28, end: 0.94), weight: 10),
      TweenSequenceItem(tween: Tween(begin: 0.94, end: 1.02), weight: 8),
      TweenSequenceItem(tween: Tween(begin: 1.02, end: 1.0), weight: 8),
      TweenSequenceItem(tween: ConstantTween(1.0), weight: 40),
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 0.86), weight: 16),
    ]).animate(_controller);

    _opacity = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 0.0, end: 1.0), weight: 7),
      TweenSequenceItem(tween: ConstantTween(1.0), weight: 72),
      TweenSequenceItem(
        tween: Tween(
          begin: 1.0,
          end: 0.0,
        ).chain(CurveTween(curve: Curves.easeIn)),
        weight: 21,
      ),
    ]).animate(_controller);

    _rotation = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: -0.24, end: 0.06), weight: 34),
      TweenSequenceItem(tween: Tween(begin: 0.06, end: 0.0), weight: 22),
      TweenSequenceItem(tween: ConstantTween(0.0), weight: 44),
    ]).animate(_controller);

    _lift = Tween<double>(
      begin: 8,
      end: -14,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic));

    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          return Opacity(
            opacity: _opacity.value.clamp(0.0, 1.0),
            child: Transform.translate(
              offset: Offset(0, _lift.value),
              child: Transform.rotate(
                angle: _rotation.value,
                child: Transform.scale(
                  scale: _scale.value,
                  child: SizedBox(
                    width: widget.size,
                    height: widget.size,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        CustomPaint(
                          size: Size.square(widget.size),
                          painter: _HeartParticlesPainter(
                            progress: _controller.value,
                          ),
                        ),
                        Icon(
                          MaterialSymbols.favoriteFilled,
                          size: widget.size * 0.94,
                          color: Colors.white.withValues(alpha: 0.92),
                        ),
                        ShaderMask(
                          blendMode: BlendMode.srcIn,
                          shaderCallback: (bounds) => const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              Color(0xFFFF7A9A),
                              Color(0xFFFF2D55),
                              Color(0xFFE90B3E),
                            ],
                          ).createShader(bounds),
                          child: Icon(
                            MaterialSymbols.favoriteFilled,
                            size: widget.size * 0.82,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _HeartParticlesPainter extends CustomPainter {
  _HeartParticlesPainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final burst = ((progress - 0.12) / 0.48).clamp(0.0, 1.0);
    if (burst <= 0 || burst >= 1) return;
    final opacity = (1 - burst).clamp(0.0, 1.0);
    final center = size.center(Offset.zero);
    final distance = size.width * (0.28 + burst * 0.34);
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: opacity * 0.9)
      ..style = PaintingStyle.fill;

    for (var i = 0; i < 9; i++) {
      final angle = (math.pi * 2 / 9) * i - math.pi / 2;
      final offset = Offset(
        center.dx + math.cos(angle) * distance,
        center.dy + math.sin(angle) * distance,
      );
      final radius = 2.6 * (1 - burst) + 0.8;
      canvas.drawCircle(offset, radius, paint);
    }
  }

  @override
  bool shouldRepaint(_HeartParticlesPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
