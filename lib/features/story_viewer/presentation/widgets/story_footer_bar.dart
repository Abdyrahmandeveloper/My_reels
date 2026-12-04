import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:my_reels/core/icons/material_symbols.dart';
import 'package:my_reels/features/story_viewer/domain/story_viewer_models.dart';
import 'package:my_reels/features/story_viewer/presentation/widgets/story_icon_button.dart';
import 'package:my_reels/theme/reel_vault_tokens.dart';

class StoryFooterBar extends StatelessWidget {
  const StoryFooterBar({
    super.key,
    required this.clip,
    required this.isLiked,
    required this.isSaved,
    required this.onOpenInReels,
    required this.onToggleLike,
    required this.onToggleSave,
    required this.onDelete,
  });

  final StoryClip clip;
  final bool isLiked;
  final bool isSaved;
  final VoidCallback onOpenInReels;
  final VoidCallback onToggleLike;
  final VoidCallback onToggleSave;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        ReelVaultTokens.gutterLg,
        ReelVaultTokens.gutterMd,
        ReelVaultTokens.gutterLg,
        ReelVaultTokens.gutterXl,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: double.infinity,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  clip.fileName,
                  style: ReelVaultTypography.titleMd,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  clip.metaLabel,
                  style: ReelVaultTypography.monoSm.copyWith(
                    color: tokens.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: ReelVaultTokens.gutterMd),
          Row(
            children: [
              Expanded(child: _OpenInReelsButton(onTap: onOpenInReels)),
              const SizedBox(width: ReelVaultTokens.gutterMd),
              StoryIconButton(
                icon: isLiked
                    ? MaterialSymbols.favoriteFilled
                    : MaterialSymbols.favorite,
                semanticLabel: 'Like clip',
                size: 22,
                color: isLiked ? tokens.error : tokens.onSurface,
                frosted: true,
                onTap: onToggleLike,
              ),
              const SizedBox(width: ReelVaultTokens.gutterMd),
              StoryIconButton(
                icon: isSaved
                    ? MaterialSymbols.bookmarkFilled
                    : MaterialSymbols.bookmark,
                semanticLabel: 'Save clip',
                size: 22,
                frosted: true,
                onTap: onToggleSave,
              ),
              const SizedBox(width: ReelVaultTokens.gutterMd),
              StoryIconButton(
                icon: MaterialSymbols.delete,
                semanticLabel: 'Delete clip',
                size: 22,
                color: tokens.error,
                frosted: true,
                onTap: onDelete,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _OpenInReelsButton extends StatefulWidget {
  const _OpenInReelsButton({required this.onTap});

  final VoidCallback onTap;

  @override
  State<_OpenInReelsButton> createState() => _OpenInReelsButtonState();
}

class _OpenInReelsButtonState extends State<_OpenInReelsButton> {
  bool _pressed = false;

  void _setPressed(bool pressed) {
    if (_pressed == pressed) return;
    setState(() => _pressed = pressed);
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final radius = BorderRadius.circular(ReelVaultTokens.radiusFull);

    return Semantics(
      button: true,
      label: 'Open in Reels',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => _setPressed(true),
        onTapUp: (_) => _setPressed(false),
        onTapCancel: () => _setPressed(false),
        onTap: widget.onTap,
        child: AnimatedScale(
          scale: _pressed ? 0.95 : 1.0,
          duration: const Duration(milliseconds: 120),
          curve: Curves.easeOut,
          child: ClipRRect(
            borderRadius: radius,
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: ReelVaultTokens.gutterLg,
                  vertical: ReelVaultTokens.gutterMd,
                ),
                decoration: BoxDecoration(
                  color: tokens.frostedSurface,
                  borderRadius: radius,
                  border: Border.all(
                    color: tokens.outlineVariant.withValues(alpha: 0.7),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(MaterialSymbols.movie, size: 18, color: tokens.accent),
                    const SizedBox(width: ReelVaultTokens.gutterSm),
                    Flexible(
                      child: Text(
                        'Open in Reels',
                        style: ReelVaultTypography.labelMd.copyWith(
                          color: tokens.onSurface,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
