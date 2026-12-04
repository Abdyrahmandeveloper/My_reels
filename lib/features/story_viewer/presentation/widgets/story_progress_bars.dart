import 'package:flutter/material.dart';
import 'package:my_reels/theme/reel_vault_tokens.dart';

class StoryProgressBars extends StatelessWidget {
  const StoryProgressBars({
    super.key,
    required this.clipCount,
    required this.currentIndex,
    required this.progress,
  });

  final int clipCount;
  final int currentIndex;
  final Animation<double> progress;

  static const double _height = 4;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return Semantics(
      label: 'Folder story progress',
      value: '${currentIndex + 1} of $clipCount',
      child: Row(
        children: [
          for (var index = 0; index < clipCount; index++) ...[
            if (index > 0) const SizedBox(width: ReelVaultTokens.gutterXs),
            Expanded(
              child: _Segment(
                tokens: tokens,
                index: index,
                progress: progress,
                currentIndex: currentIndex,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Segment extends StatelessWidget {
  const _Segment({
    required this.tokens,
    required this.index,
    required this.progress,
    required this.currentIndex,
  });

  final ReelVaultTokens tokens;
  final int index;
  final Animation<double> progress;
  final int currentIndex;

  @override
  Widget build(BuildContext context) {
    final inactiveColor = tokens.onSurface.withValues(alpha: 0.35);
    final isCurrent = index == currentIndex;
    final isComplete = index < currentIndex;

    return ClipRRect(
      borderRadius: BorderRadius.circular(ReelVaultTokens.radiusFull),
      child: SizedBox(
        height: StoryProgressBars._height,
        child: isCurrent
            ? Stack(
                fit: StackFit.expand,
                children: [
                  ColoredBox(color: inactiveColor),
                  AnimatedBuilder(
                    animation: progress,
                    builder: (context, _) => FractionallySizedBox(
                      alignment: Alignment.centerLeft,
                      widthFactor: progress.value.clamp(0.0, 1.0),
                      child: ColoredBox(color: tokens.onSurface),
                    ),
                  ),
                ],
              )
            : ColoredBox(color: isComplete ? tokens.onSurface : inactiveColor),
      ),
    );
  }
}
