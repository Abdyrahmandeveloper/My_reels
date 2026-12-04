import 'package:flutter/material.dart';
import 'package:my_reels/core/icons/material_symbols.dart';
import 'package:my_reels/features/library/domain/gallery_models.dart';
import 'package:my_reels/features/library/presentation/widgets/media_thumbnail.dart';
import 'package:my_reels/features/story_viewer/presentation/widgets/story_icon_button.dart';
import 'package:my_reels/features/story_viewer/presentation/widgets/story_progress_bars.dart';
import 'package:my_reels/theme/reel_vault_tokens.dart';

class StoryHeaderBar extends StatelessWidget {
  const StoryHeaderBar({
    super.key,
    required this.title,
    required this.avatar,
    required this.currentIndex,
    required this.clipCount,
    required this.isPaused,
    required this.isMuted,
    required this.progress,
    required this.onTogglePause,
    required this.onToggleMute,
    required this.onClose,
  });

  final String title;
  final MediaImage avatar;
  final int currentIndex;
  final int clipCount;
  final bool isPaused;
  final bool isMuted;
  final Animation<double> progress;
  final VoidCallback onTogglePause;
  final VoidCallback onToggleMute;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        ReelVaultTokens.gutterMd,
        ReelVaultTokens.gutterMd,
        ReelVaultTokens.gutterMd,
        0,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          StoryProgressBars(
            clipCount: clipCount,
            currentIndex: currentIndex,
            progress: progress,
          ),
          const SizedBox(height: ReelVaultTokens.gutterMd),
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: ReelVaultTokens.gutterXs,
            ),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: tokens.onSurface.withValues(alpha: 0.6),
                    ),
                  ),
                  child: ClipOval(
                    child: MediaThumbnail(
                      image: avatar,
                      width: 36,
                      height: 36,
                      decodeSize: 108,
                    ),
                  ),
                ),
                const SizedBox(width: ReelVaultTokens.gutterSm),
                Expanded(
                  child: Row(
                    children: [
                      Flexible(
                        child: Text(
                          title,
                          style: ReelVaultTypography.titleMd,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: ReelVaultTokens.gutterSm),
                      Text(
                        '${currentIndex + 1} / $clipCount',
                        style: ReelVaultTypography.monoSm.copyWith(
                          color: tokens.onSurface.withValues(alpha: 0.8),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: ReelVaultTokens.gutterSm),
                StoryIconButton(
                  icon: isPaused
                      ? MaterialSymbols.playArrow
                      : MaterialSymbols.pause,
                  semanticLabel: isPaused ? 'Play story' : 'Pause story',
                  size: 24,
                  diameter: 24,
                  onTap: onTogglePause,
                ),
                const SizedBox(width: ReelVaultTokens.gutterMd),
                StoryIconButton(
                  icon: isMuted
                      ? MaterialSymbols.volumeOff
                      : MaterialSymbols.volumeUp,
                  semanticLabel: isMuted ? 'Unmute story' : 'Mute story',
                  size: 24,
                  diameter: 24,
                  onTap: onToggleMute,
                ),
                const SizedBox(width: ReelVaultTokens.gutterMd),
                StoryIconButton(
                  icon: MaterialSymbols.close,
                  semanticLabel: 'Close story viewer',
                  size: 26,
                  diameter: 26,
                  onTap: onClose,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
