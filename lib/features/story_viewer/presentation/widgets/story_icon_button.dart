import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:my_reels/theme/reel_vault_tokens.dart';

class StoryIconButton extends StatefulWidget {
  const StoryIconButton({
    super.key,
    required this.icon,
    required this.semanticLabel,
    required this.onTap,
    this.size = 24,
    this.color,
    this.frosted = false,
    this.diameter = 44,
  });

  final IconData icon;
  final String semanticLabel;
  final VoidCallback onTap;
  final double size;
  final Color? color;
  final bool frosted;
  final double diameter;

  @override
  State<StoryIconButton> createState() => _StoryIconButtonState();
}

class _StoryIconButtonState extends State<StoryIconButton> {
  bool _pressed = false;

  void _setPressed(bool pressed) {
    if (_pressed == pressed) return;
    setState(() => _pressed = pressed);
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final icon = Icon(
      widget.icon,
      size: widget.size,
      color: widget.color ?? tokens.onSurface,
    );

    return Semantics(
      button: true,
      label: widget.semanticLabel,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => _setPressed(true),
        onTapUp: (_) => _setPressed(false),
        onTapCancel: () => _setPressed(false),
        onTap: widget.onTap,
        child: AnimatedScale(
          scale: _pressed ? 0.90 : 1.0,
          duration: const Duration(milliseconds: 120),
          curve: Curves.easeOut,
          child: widget.frosted
              ? ClipOval(
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                    child: Container(
                      width: widget.diameter,
                      height: widget.diameter,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: tokens.frostedSurface,
                        border: Border.all(
                          color: tokens.outlineVariant.withValues(alpha: 0.6),
                        ),
                      ),
                      child: Center(child: icon),
                    ),
                  ),
                )
              : SizedBox(
                  width: widget.diameter,
                  height: widget.diameter,
                  child: Center(child: icon),
                ),
        ),
      ),
    );
  }
}
