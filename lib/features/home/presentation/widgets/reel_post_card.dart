import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:my_reels/core/icons/material_symbols.dart';
import 'package:my_reels/features/folders/presentation/folder_profile_screen.dart';
import 'package:my_reels/features/library/domain/gallery_models.dart';
import 'package:my_reels/features/library/presentation/interactions_notifier.dart';
import 'package:my_reels/features/library/presentation/playback_prefs_notifier.dart';
import 'package:my_reels/features/library/presentation/watch_history_notifier.dart';
import 'package:my_reels/features/library/presentation/widgets/gallery_video_view.dart';
import 'package:my_reels/features/library/presentation/widgets/media_thumbnail.dart';
import 'package:my_reels/features/reels_feed/domain/reels_feed_models.dart';
import 'package:my_reels/features/reels_feed/presentation/open_video_as_reel.dart';
import 'package:my_reels/features/video_actions/domain/video_action_models.dart';
import 'package:my_reels/features/video_actions/presentation/delete_video_dialog.dart';
import 'package:my_reels/features/video_actions/presentation/reels_more_options_sheet.dart';
import 'package:my_reels/features/video_actions/presentation/share_video.dart';
import 'package:my_reels/features/video_actions/presentation/video_details_sheet.dart';
import 'package:my_reels/theme/reel_vault_tokens.dart';
import 'package:video_player/video_player.dart';

class ReelPostCard extends ConsumerWidget {
  const ReelPostCard({super.key, required this.clip, this.active = true});

  final ReelClipItem clip;
  final bool active;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: tokens.surface,
        border: Border(bottom: BorderSide(color: tokens.divider, width: 1)),
      ),
      child: Padding(
        padding: const EdgeInsets.only(bottom: ReelVaultTokens.gutterLg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _PostHeader(clip: clip),
            _PostVideoPreview(clip: clip, active: active),
            _PostActionRow(clip: clip),
            _PostCaption(clip: clip),
          ],
        ),
      ),
    );
  }
}

class _PostHeader extends ConsumerWidget {
  const _PostHeader({required this.clip});

  final ReelClipItem clip;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: ReelVaultTokens.gutterLg,
        vertical: ReelVaultTokens.gutterMd,
      ),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              button: true,
              label: 'Open ${clip.folderName} folder profile',
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => _openFolderProfile(context, ref, clip.folderName),
                child: Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: tokens.outlineVariant,
                          width: 1,
                        ),
                      ),
                      child: ClipOval(
                        child: MediaThumbnail(
                          image: clip.folderAvatar,
                          width: 36,
                          height: 36,
                          decodeSize: 108,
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
                            clip.folderName,
                            style: ReelVaultTypography.titleMd,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            '${clip.folderPath} · ${clip.dateLabel}',
                            style: ReelVaultTypography.labelSm.copyWith(
                              color: tokens.onSurfaceVariant,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: ReelVaultTokens.gutterSm),
                    const _PostSwitchPill(),
                  ],
                ),
              ),
            ),
          ),
          Semantics(
            button: true,
            label: 'More options',
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => _openPostMoreOptions(context, ref, clip),
              child: Padding(
                padding: const EdgeInsets.all(ReelVaultTokens.gutterXs),
                child: Icon(
                  MaterialSymbols.moreVert,
                  size: 20,
                  color: tokens.onSurfaceVariant,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PostVideoPreview extends ConsumerStatefulWidget {
  const _PostVideoPreview({required this.clip, required this.active});

  final ReelClipItem clip;
  final bool active;

  @override
  ConsumerState<_PostVideoPreview> createState() => _PostVideoPreviewState();
}

class _PostVideoPreviewState extends ConsumerState<_PostVideoPreview> {
  ScrollPosition? _scrollPosition;
  VideoPlayerController? _controller;
  bool _subscribed = false;
  bool _visible = false;
  bool _updateScheduled = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_subscribed) return;
    final scrollable = Scrollable.maybeOf(context);
    _scrollPosition = scrollable?.position;
    _scrollPosition?.addListener(_scheduleVisibilityCheck);
    _subscribed = true;
    _scheduleVisibilityCheck();
  }

  @override
  void didUpdateWidget(_PostVideoPreview oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.clip.id != widget.clip.id) {
      // A recycled card: the old player is being disposed by its own widget,
      // so drop the reference before the badge can listen to it again.
      _controller = null;
    }
    if (oldWidget.active != widget.active) _scheduleVisibilityCheck();
  }

  void _scheduleVisibilityCheck() {
    if (_updateScheduled) return;
    _updateScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _updateScheduled = false;
      if (mounted) _updateVisibility();
    });
  }

  /// A card plays only while the middle of the feed sits inside it. Two cards
  /// can both be half on screen, and an area test used to keep the card the
  /// user already scrolled past active: its player paused the new card, and it
  /// stayed silent even after the user scrolled back to it. The centre line
  /// belongs to exactly one card, so the card on screen always plays.
  void _updateVisibility() {
    final renderObject = context.findRenderObject();
    if (renderObject is! RenderBox || !renderObject.hasSize) return;
    final viewport = Scrollable.maybeOf(context)?.context.findRenderObject();
    if (viewport is! RenderBox || !viewport.hasSize) return;
    final top = renderObject.localToGlobal(Offset.zero).dy;
    final bottom = top + renderObject.size.height;
    final center = viewport.localToGlobal(Offset.zero).dy +
        viewport.size.height / 2;
    final nextVisible = top <= center && bottom >= center;
    if (nextVisible != _visible) {
      setState(() => _visible = nextVisible);
      if (nextVisible && widget.active) {
        ref.read(watchHistoryProvider.notifier).markWatched(widget.clip.id);
      }
    }
  }

  @override
  void dispose() {
    _scrollPosition?.removeListener(_scheduleVisibilityCheck);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final clip = widget.clip;
    final play = widget.active && _visible;
    final playback = ref.watch(playbackPrefsProvider);

    return AspectRatio(
      aspectRatio: clip.video.feedAspectRatio,
      child: ColoredBox(
        color: tokens.surfaceContainer,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Semantics(
              button: true,
              label: 'Play ${clip.fileName}',
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () =>
                    openVideoAsReel(ref, videoId: clip.id, folderId: 'all'),
                child: GalleryVideoView(
                  video: clip.video,
                  active: play,
                  muted: clip.isMuted,
                  speed: playback.speed,
                  loop: playback.loop,
                  autoLoad: false,
                  enableGestures: false,
                  showLoadingIndicator: false,
                  showPlayIcon: false,
                  onControllerReady: (controller) {
                    if (!mounted || identical(_controller, controller)) return;
                    setState(() => _controller = controller);
                  },
                ),
              ),
            ),
            Positioned(
              top: ReelVaultTokens.gutterMd,
              right: ReelVaultTokens.gutterMd,
              // A countdown instead of the clip length: while the card plays
              // this is the time left, not the time it started with.
              child: _FrostedCountdownBadge(
                controller: _controller,
                fallback: clip.video.duration,
              ),
            ),
            Positioned(
              top: ReelVaultTokens.gutterMd,
              left: ReelVaultTokens.gutterMd,
              child: _OrientationBadge(isPortrait: clip.video.isPortrait),
            ),
            Positioned(
              bottom: ReelVaultTokens.gutterMd,
              right: ReelVaultTokens.gutterMd,
              child: _FrostedAudioButton(
                isMuted: clip.isMuted,
                onTap: () =>
                    ref.read(interactionsProvider.notifier).toggleMute(clip.id),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OrientationBadge extends StatelessWidget {
  const _OrientationBadge({required this.isPortrait});

  final bool isPortrait;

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
              child: Text(
                isPortrait ? '9:16' : '16:9',
                style: ReelVaultTypography.monoSm,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FrostedCountdownBadge extends StatelessWidget {
  const _FrostedCountdownBadge({
    required this.controller,
    required this.fallback,
  });

  final VideoPlayerController? controller;
  final Duration fallback;

  @override
  Widget build(BuildContext context) {
    final controller = this.controller;
    if (controller == null || !controller.value.isInitialized) {
      return _badge(context, formatClockLabel(fallback), counting: false);
    }
    return ValueListenableBuilder<VideoPlayerValue>(
      valueListenable: controller,
      builder: (context, value, _) {
        final duration = value.duration.inMilliseconds > 0
            ? value.duration
            : fallback;
        final remaining = duration - value.position;
        return _badge(
          context,
          formatClockLabel(remaining.isNegative ? Duration.zero : remaining),
          counting: value.isPlaying,
        );
      },
    );
  }

  Widget _badge(
    BuildContext context,
    String label, {
    required bool counting,
  }) {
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
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    MaterialSymbols.timer,
                    size: 13,
                    color: counting ? tokens.accent : tokens.onSurface,
                  ),
                  const SizedBox(width: ReelVaultTokens.gutterXs),
                  Text(label, style: ReelVaultTypography.monoSm),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FrostedAudioButton extends StatelessWidget {
  const _FrostedAudioButton({required this.isMuted, required this.onTap});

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
  const _PostActionRow({required this.clip});

  final ReelClipItem clip;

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
                icon: clip.isLiked
                    ? MaterialSymbols.favoriteFilled
                    : MaterialSymbols.favorite,
                size: 26,
                color: clip.isLiked ? tokens.error : tokens.onSurface,
                onTap: () =>
                    ref.read(interactionsProvider.notifier).toggleLike(clip.id),
              ),
              const SizedBox(width: ReelVaultTokens.gutterLg),
              _ActionIconButton(
                semanticLabel: 'Save video',
                icon: clip.isSaved
                    ? MaterialSymbols.bookmarkFilled
                    : MaterialSymbols.bookmark,
                size: 26,
                color: tokens.onSurface,
                onTap: () =>
                    ref.read(interactionsProvider.notifier).toggleSave(clip.id),
              ),
              const SizedBox(width: ReelVaultTokens.gutterLg),
              _ActionIconButton(
                semanticLabel: 'Video details',
                icon: MaterialSymbols.info,
                size: 24,
                color: tokens.onSurface,
                onTap: () => showVideoDetailsSheet(
                  context,
                  info: VideoFileInfo.fromReelClip(clip),
                ),
              ),
            ],
          ),
          _ActionIconButton(
            semanticLabel: 'Remove video',
            icon: MaterialSymbols.delete,
            size: 24,
            color: tokens.error,
            onTap: () => _removeClip(context, ref, clip),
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
          child: Icon(widget.icon, size: widget.size, color: widget.color),
        ),
      ),
    );
  }
}

void _openFolderProfile(
  BuildContext context,
  WidgetRef ref,
  String folderName,
) {
  FolderProfileScreen.openByName(context, ref, folderName);
}

class _PostSwitchPill extends StatelessWidget {
  const _PostSwitchPill();

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(ReelVaultTokens.radiusSm),
        border: Border.all(
          color: tokens.onSurface.withValues(alpha: 0.6),
          width: 1,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: ReelVaultTokens.gutterSm,
          vertical: ReelVaultTokens.gutterXs,
        ),
        child: Text(
          'Switch',
          style: ReelVaultTypography.labelSm.copyWith(color: tokens.onSurface),
        ),
      ),
    );
  }
}

Future<void> _removeClip(
  BuildContext context,
  WidgetRef ref,
  ReelClipItem clip,
) async {
  final confirmed = await showDeleteVideoDialog(
    context,
    info: VideoFileInfo.fromReelClip(clip),
  );
  if (!confirmed || !context.mounted) return;
  ref.read(interactionsProvider.notifier).hide(clip.id);
}

Future<void> _openPostMoreOptions(
  BuildContext context,
  WidgetRef ref,
  ReelClipItem clip,
) {
  return showReelsMoreOptionsSheet(
    context,
    info: VideoFileInfo.fromReelClip(clip),
    onToggleSave: (saved) =>
        ref.read(interactionsProvider.notifier).setSaved(clip.id, saved),
    onRenamed: (name) =>
        ref.read(interactionsProvider.notifier).rename(clip.id, name),
    onDeleted: () => _deleteFromDevice(context, ref, clip),
    onShare: () => shareVideoFile(
      context,
      ref,
      VideoFileInfo.fromReelClip(clip),
    ),
  );
}

Future<void> _deleteFromDevice(
  BuildContext context,
  WidgetRef ref,
  ReelClipItem clip,
) async {
  final messenger = ScaffoldMessenger.maybeOf(context);
  final outcome = await deleteClipFromDevice(ref, clip.video);
  messenger?.hideCurrentSnackBar();
  messenger?.showSnackBar(
    SnackBar(
      content: Text(switch (outcome) {
        ClipDeleteOutcome.deleted => '${clip.fileName} deleted from your device.',
        ClipDeleteOutcome.noDeviceFile =>
          'This clip has no device file, so it was only removed from the feed.',
        ClipDeleteOutcome.failed =>
          'The device did not delete this clip. Nothing was changed.',
      }),
    ),
  );
}

class _PostCaption extends StatelessWidget {
  const _PostCaption({required this.clip});

  final ReelClipItem clip;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: ReelVaultTokens.gutterLg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(clip.fileName, style: ReelVaultTypography.titleMd),
          const SizedBox(height: ReelVaultTokens.gutterXs),
          Text(
            clip.specsLabel,
            style: ReelVaultTypography.monoSm.copyWith(
              color: tokens.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
