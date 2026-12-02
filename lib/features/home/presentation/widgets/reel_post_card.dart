import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:my_reels/core/icons/material_symbols.dart';
import 'package:my_reels/features/home/domain/home_models.dart';
import 'package:my_reels/features/home/presentation/home_notifier.dart';
import 'package:my_reels/theme/reel_vault_tokens.dart';

class ReelPostCard extends ConsumerWidget {
  const ReelPostCard({
    super.key,
    required this.index,
  });

  final int index;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final post = ref.watch(homeNotifierProvider.select((s) => s.posts[index]));

    return DecoratedBox(
      decoration: BoxDecoration(
        color: tokens.surface,
        border: post.showBottomBorder
            ? Border(
                bottom: BorderSide(color: tokens.divider, width: 1),
              )
            : null,
      ),
      child: Padding(
        padding: EdgeInsets.only(
          bottom: post.showBottomBorder
              ? ReelVaultTokens.gutterLg
              : ReelVaultTokens.gutterMd,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _PostHeader(post: post),
            _PostVideoPreview(post: post),
            if (post.showFooterActions) ...[
              _PostActionRow(post: post),
              _PostCaption(post: post),
            ],
          ],
        ),
      ),
    );
  }
}

class _PostHeader extends StatelessWidget {
  const _PostHeader({required this.post});

  final ReelFeedPost post;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: ReelVaultTokens.gutterLg,
        vertical: ReelVaultTokens.gutterMd,
      ),
      child: Row(
        children: [
          Expanded(
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: tokens.outlineVariant, width: 1),
                  ),
                  child: ClipOval(
                    child: Image.asset(
                      post.avatarAsset,
                      width: 36,
                      height: 36,
                      fit: BoxFit.cover,
                      cacheWidth: 108,
                      cacheHeight: 108,
                    ),
                  ),
                ),
                const SizedBox(width: ReelVaultTokens.gutterMd),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        post.folderName,
                        style: ReelVaultTypography.titleMd,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        post.subtitle,
                        style: ReelVaultTypography.labelSm
                            .copyWith(color: tokens.onSurfaceVariant),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Semantics(
            button: true,
            label: 'More options',
            child: Padding(
              padding: const EdgeInsets.all(ReelVaultTokens.gutterXs),
              child: Icon(
                MaterialSymbols.moreVert,
                size: 20,
                color: tokens.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PostVideoPreview extends ConsumerWidget {
  const _PostVideoPreview({required this.post});

  final ReelFeedPost post;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;

    return AspectRatio(
      aspectRatio: post.aspectRatio,
      child: ColoredBox(
        color: tokens.surfaceContainer,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(
              post.previewAsset,
              fit: BoxFit.cover,
              cacheWidth: 1290,
            ),
            Positioned(
              top: ReelVaultTokens.gutterMd,
              right: ReelVaultTokens.gutterMd,
              child: _FrostedDurationBadge(label: post.durationLabel),
            ),
            if (post.showAudioToggle)
              Positioned(
                bottom: ReelVaultTokens.gutterMd,
                right: ReelVaultTokens.gutterMd,
                child: _FrostedAudioButton(
                  isMuted: post.isMuted,
                  onTap: () => ref
                      .read(homeNotifierProvider.notifier)
                      .toggleMute(post.id),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _FrostedDurationBadge extends StatelessWidget {
  const _FrostedDurationBadge({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return RepaintBoundary(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(ReelVaultTokens.radiusFull),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: ColoredBox(
            color: tokens.frostedSurface,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: ReelVaultTokens.gutterSm,
                vertical: ReelVaultTokens.gutterXs,
              ),
              child: Text(label, style: ReelVaultTypography.monoSm),
            ),
          ),
        ),
      ),
    );
  }
}

class _FrostedAudioButton extends StatelessWidget {
  const _FrostedAudioButton({
    required this.isMuted,
    required this.onTap,
  });

  final bool isMuted;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return Semantics(
      button: true,
      label: 'Toggle audio',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: RepaintBoundary(
          child: ClipOval(
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
              child: SizedBox(
                width: 32,
                height: 32,
                child: ColoredBox(
                  color: tokens.frostedSurface,
                  child: Center(
                    child: Icon(
                      isMuted
                          ? MaterialSymbols.volumeOff
                          : MaterialSymbols.volumeUp,
                      size: 18,
                      color: tokens.onSurface,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PostActionRow extends ConsumerWidget {
  const _PostActionRow({required this.post});

  final ReelFeedPost post;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        ReelVaultTokens.gutterLg,
        ReelVaultTokens.gutterMd,
        ReelVaultTokens.gutterLg,
        ReelVaultTokens.gutterXs,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _ActionIconButton(
                semanticLabel: 'Like video',
                icon: post.isLiked
                    ? MaterialSymbols.favoriteFilled
                    : MaterialSymbols.favorite,
                size: 26,
                color: post.isLiked ? tokens.error : tokens.onSurface,
                onTap: () =>
                    ref.read(homeNotifierProvider.notifier).toggleLike(post.id),
              ),
              const SizedBox(width: ReelVaultTokens.gutterLg),
              _ActionIconButton(
                semanticLabel: 'Save video',
                icon: post.isSaved
                    ? MaterialSymbols.bookmarkFilled
                    : MaterialSymbols.bookmark,
                size: 26,
                color: tokens.onSurface,
                onTap: () =>
                    ref.read(homeNotifierProvider.notifier).toggleSave(post.id),
              ),
              const SizedBox(width: ReelVaultTokens.gutterLg),
              _ActionIconButton(
                semanticLabel: 'Video details',
                icon: MaterialSymbols.info,
                size: 24,
                color: tokens.onSurface,
                onTap: () {},
              ),
            ],
          ),
          _ActionIconButton(
            semanticLabel: 'Delete video',
            icon: MaterialSymbols.delete,
            size: 24,
            color: tokens.error,
            onTap: () {},
          ),
        ],
      ),
    );
  }
}

class _ActionIconButton extends StatefulWidget {
  const _ActionIconButton({
    required this.semanticLabel,
    required this.icon,
    required this.size,
    required this.color,
    required this.onTap,
  });

  final String semanticLabel;
  final IconData icon;
  final double size;
  final Color color;
  final VoidCallback onTap;

  @override
  State<_ActionIconButton> createState() => _ActionIconButtonState();
}

class _ActionIconButtonState extends State<_ActionIconButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: widget.semanticLabel,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _pressed = true),
        onTapUp: (_) => setState(() => _pressed = false),
        onTapCancel: () => setState(() => _pressed = false),
        onTap: widget.onTap,
        child: AnimatedScale(
          scale: _pressed ? 0.90 : 1.0,
          duration: const Duration(milliseconds: 120),
          curve: Curves.easeOut,
          child: Icon(
            widget.icon,
            size: widget.size,
            color: widget.color,
          ),
        ),
      ),
    );
  }
}

class _PostCaption extends StatelessWidget {
  const _PostCaption({required this.post});

  final ReelFeedPost post;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: ReelVaultTokens.gutterLg,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (post.fileName != null)
            Text(post.fileName!, style: ReelVaultTypography.titleMd),
          if (post.fileName != null && post.fileSpecs != null)
            const SizedBox(height: ReelVaultTokens.gutterXs),
          if (post.fileSpecs != null)
            Text(
              post.fileSpecs!,
              style: ReelVaultTypography.monoSm
                  .copyWith(color: tokens.onSurfaceVariant),
            ),
        ],
      ),
    );
  }
}
