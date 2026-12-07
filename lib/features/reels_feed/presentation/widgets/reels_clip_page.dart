import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:my_reels/core/icons/material_symbols.dart';
import 'package:my_reels/core/playback/playback_coordinator.dart';
import 'package:my_reels/features/folders/presentation/folder_profile_screen.dart';
import 'package:my_reels/features/library/domain/gallery_models.dart';
import 'package:my_reels/features/library/presentation/interactions_notifier.dart';
import 'package:my_reels/features/library/presentation/playback_prefs_notifier.dart';
import 'package:my_reels/features/library/presentation/video_preload_cache.dart';
import 'package:my_reels/features/library/presentation/watch_history_notifier.dart';
import 'package:my_reels/features/library/presentation/widgets/gallery_video_view.dart';
import 'package:my_reels/features/library/presentation/widgets/media_thumbnail.dart';
import 'package:my_reels/features/reels_feed/domain/reels_feed_models.dart';
import 'package:my_reels/features/reels_feed/presentation/landscape_reel_viewer.dart';
import 'package:my_reels/features/video_actions/domain/video_action_models.dart';
import 'package:my_reels/features/video_actions/presentation/delete_video_dialog.dart';
import 'package:my_reels/features/video_actions/presentation/reels_more_options_sheet.dart';
import 'package:my_reels/features/video_actions/presentation/share_video.dart';
import 'package:my_reels/features/video_actions/presentation/tag_video_sheet.dart';
import 'package:my_reels/theme/reel_vault_tokens.dart';
import 'package:video_player/video_player.dart';

class ReelsClipPage extends ConsumerStatefulWidget {
  const ReelsClipPage({super.key, required this.clip, this.isActive = true});

  final ReelClipItem clip;
  final bool isActive;

  @override
  ConsumerState<ReelsClipPage> createState() => _ReelsClipPageState();
}

class _ReelsClipPageState extends ConsumerState<ReelsClipPage> {
  VideoPlayerController? _controller;
  String? _controllerClipId;
  bool _speedBoost = false;
  bool _paused = false;

  @override
  void didUpdateWidget(ReelsClipPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.clip.id != widget.clip.id) {
      // The page now shows a different clip: forget the old controller, the
      // player below owns it and disposes it with its own widget.
      _controller = null;
      _controllerClipId = null;
      _paused = false;
      _speedBoost = false;
    }
    if (oldWidget.isActive && !widget.isActive) {
      // Swiping away, changing tabs or pushing a route must silence this clip
      // immediately, otherwise its audio keeps playing from another screen.
      _paused = false;
      final controller = _controller;
      if (controller != null) {
        controller.pause();
        PlaybackCoordinator.instance.release(controller);
      }
    } else if (!oldWidget.isActive && widget.isActive) {
      _markWatched();
      // A page that comes back on screen (after a swipe, a route or a clip
      // being removed from the feed) must really be playing: the poster used
      // to stay until the clip was swiped away and back again.
      final controller = _controller;
      if (controller != null &&
          !_paused &&
          !controller.value.isPlaying &&
          controller.value.isInitialized) {
        PlaybackCoordinator.instance.requestPlay(controller);
        controller.play();
      }
    }
  }

  void _markWatched() {
    final clipId = _controllerClipId;
    if (clipId == null) return;
    ref.read(watchHistoryProvider.notifier).markWatched(clipId);
  }

  void _handleControllerReady(String clipId, VideoPlayerController controller) {
    if (!mounted) return;
    final playback = ref.read(playbackPrefsProvider);
    try {
      controller.setPlaybackSpeed(_speedBoost ? 2.0 : playback.speed);
      controller.setLooping(playback.loop);
    } catch (_) {
      // The controller can be torn down between load and this callback.
    }
    if (_paused || !widget.isActive) {
      controller.pause();
      PlaybackCoordinator.instance.release(controller);
    }
    setState(() {
      _controller = controller;
      _controllerClipId = clipId;
    });
    if (widget.isActive && !_paused) _markWatched();
  }

  void _setSpeedBoost(bool boost) {
    if (_speedBoost == boost) return;
    // The speed is handed to the player as a widget value, so this rebuild is
    // what applies (and later restores) the hold-to-speed-up rate.
    if (mounted) setState(() => _speedBoost = boost);
  }

  /// A tap is a pure play/pause toggle: nothing else happens on tap, so a
  /// quick second tap can never change the clip's like state.
  void _handleTap() {
    _setPaused(!_paused);
  }

  void _setPaused(bool paused) {
    _paused = paused;
    final controller = _controller;
    if (controller != null) {
      if (paused) {
        controller.pause();
        PlaybackCoordinator.instance.release(controller);
      } else {
        PlaybackCoordinator.instance.requestPlay(controller);
        controller.play();
      }
    }
    if (mounted) setState(() {});
    if (!paused && widget.isActive) _markWatched();
  }

  void _seekTo(Duration duration, double value) {
    _controller?.seekTo(duration * value.clamp(0.0, 1.0));
  }

  @override
  Widget build(BuildContext context) {
    final clip = widget.clip;
    final playback = ref.watch(playbackPrefsProvider);
    final speed = _speedBoost ? 2.0 : playback.speed;
    final controller = _controllerClipId == clip.id ? _controller : null;

    return Stack(
      fit: StackFit.expand,
      children: [
        GalleryVideoView(
          video: clip.video,
          active: widget.isActive,
          paused: _paused,
          muted: clip.isMuted,
          speed: speed,
          loop: playback.loop,
          fillScreen: true,
          // Every clip is shown whole: wide and square videos are letterboxed
          // instead of being zoomed until their edges are cropped away.
          alwaysContain: true,
          enableTapToggle: false,
          enableGestures: false,
          // Only the visible reel holds a decoder: offscreen pages stay on
          // their poster so a phone never runs out of players, which is what
          // left some clips stuck on a black frame.
          autoLoad: false,
          showLoadingIndicator: false,
          showPlayIcon: false,
          onControllerReady: (controller) =>
              _handleControllerReady(clip.id, controller),
        ),
        Positioned.fill(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _handleTap,
          ),
        ),
        if (_paused)
          Positioned.fill(
            child: IgnorePointer(
              child: Center(
                child: Semantics(
                  label: 'Video paused, tap to resume',
                  child: ClipOval(
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                      child: Container(
                        width: 72,
                        height: 72,
                        color: Colors.black.withValues(alpha: 0.38),
                        // Paused, so the badge offers the action that is
                        // available: resume the clip.
                        child: const Icon(
                          MaterialSymbols.playArrow,
                          size: 34,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        // Press and hold above the like rail to play at 2x. The area reaches
        // down towards the like button so a longer press (or a lower grip on
        // a tall phone) also speeds the clip up.
        Positioned(
          top: 92,
          right: 0,
          width: 96,
          height: 296,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {},
            child: Listener(
              behavior: HitTestBehavior.translucent,
              onPointerDown: (_) => _setSpeedBoost(true),
              onPointerUp: (_) => _setSpeedBoost(false),
              onPointerCancel: (_) => _setSpeedBoost(false),
              child: Stack(
                children: [
                  const SizedBox.expand(),
                  if (_speedBoost)
                    Positioned(
                      top: 8,
                      right: 8,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.86),
                          borderRadius: BorderRadius.circular(
                            ReelVaultTokens.radiusFull,
                          ),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: ReelVaultTokens.gutterSm,
                            vertical: ReelVaultTokens.gutterXs,
                          ),
                          child: Text(
                            '2x',
                            style: ReelVaultTypography.labelMd.copyWith(
                              color: const Color(0xFF111318),
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        // Bottom metadata + right action rail + flush scrubber
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: controller == null || !controller.value.isInitialized
              ? _buildBottom(
                  clip: clip,
                  position: Duration.zero,
                  duration: clip.video.duration,
                  controller: null,
                )
              : ValueListenableBuilder<VideoPlayerValue>(
                  valueListenable: controller,
                  builder: (context, value, _) {
                    final duration = value.duration.inMilliseconds > 0
                        ? value.duration
                        : clip.video.duration;
                    return _buildBottom(
                      clip: clip,
                      position: value.position,
                      duration: duration,
                      controller: controller,
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildBottom({
    required ReelClipItem clip,
    required Duration position,
    required Duration duration,
    required VideoPlayerController? controller,
  }) {
    final fraction = duration.inMilliseconds <= 0
        ? 0.0
        : (position.inMilliseconds / duration.inMilliseconds).clamp(0.0, 1.0);
    final timeLabel =
        '${clip.folderPath} · ${formatClockLabel(position)} / ${formatClockLabel(duration)}';

    return DefaultTextStyle.merge(
      style: const TextStyle(
        shadows: [
          Shadow(color: Color(0xCC000000), blurRadius: 7, offset: Offset(0, 1)),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              ReelVaultTokens.gutterLg,
              0,
              ReelVaultTokens.gutterLg,
              ReelVaultTokens.gutterMd,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: _ReelsMetadataStack(clip: clip, timeLabel: timeLabel),
                ),
                const SizedBox(width: ReelVaultTokens.gutterLg),
                _ReelsActionRail(clip: clip, position: position),
              ],
            ),
          ),
          _ReelsScrubberBar(
            progress: fraction,
            onSeek: controller == null
                ? (_) {}
                : (value) => _seekTo(duration, value),
          ),
        ],
      ),
    );
  }
}

class _ReelsMetadataStack extends ConsumerWidget {
  const _ReelsMetadataStack({required this.clip, required this.timeLabel});

  final ReelClipItem clip;
  final String timeLabel;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          button: true,
          label: 'Open ${clip.folderName} folder profile',
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => _openFolderProfile(context, ref, clip),
            child: Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: tokens.onSurface.withValues(alpha: 0.6),
                      width: 1,
                    ),
                  ),
                  child: ClipOval(
                    child: MediaThumbnail(
                      image: clip.folderAvatar,
                      width: 32,
                      height: 32,
                      decodeSize: 96,
                    ),
                  ),
                ),
                const SizedBox(width: ReelVaultTokens.gutterSm),
                Flexible(
                  child: Text(
                    clip.folderName,
                    style: ReelVaultTypography.titleMd,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: ReelVaultTokens.gutterSm),
                DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(
                      ReelVaultTokens.radiusSm,
                    ),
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
                      style: ReelVaultTypography.labelSm.copyWith(
                        color: tokens.onSurface,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: ReelVaultTokens.gutterSm),
        Text(
          clip.titleWithDate,
          style: ReelVaultTypography.bodyMd,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: ReelVaultTokens.gutterSm),
        Wrap(
          spacing: ReelVaultTokens.gutterXs,
          runSpacing: ReelVaultTokens.gutterXs,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            for (final tag in clip.hashtags)
              Text(
                tag,
                style: ReelVaultTypography.labelMd.copyWith(
                  color: tokens.accent,
                ),
              ),
            if (clip.video.duration.inSeconds > 0)
              Text(
                clip.video.isPortrait ? 'PORTRAIT · 9:16' : 'LANDSCAPE · 16:9',
                style: ReelVaultTypography.monoSm.copyWith(
                  color: tokens.onSurfaceVariant,
                ),
              ),
            _TagActionPill(clip: clip),
          ],
        ),
        const SizedBox(height: ReelVaultTokens.gutterSm),
        Row(
          children: [
            Icon(MaterialSymbols.folderOpen, size: 15, color: tokens.onSurface),
            const SizedBox(width: ReelVaultTokens.gutterXs),
            Expanded(
              child: Text(
                timeLabel,
                style: ReelVaultTypography.monoSm,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _TagActionPill extends ConsumerWidget {
  const _TagActionPill({required this.clip});

  final ReelClipItem clip;

  Future<void> _openTagSheet(BuildContext context, WidgetRef ref) async {
    final tags = await showTagVideoSheet(
      context,
      info: VideoFileInfo.fromReelClip(clip),
    );
    if (tags == null || !context.mounted) return;
    ref.read(interactionsProvider.notifier).updateTags(clip.id, tags);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _openTagSheet(context, ref),
      child: RepaintBoundary(
        child: ClipRRect(
          borderRadius: BorderRadius.circular(ReelVaultTokens.radiusFull),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: tokens.surfaceContainer.withValues(alpha: 0.75),
                borderRadius: BorderRadius.circular(ReelVaultTokens.radiusFull),
                border: Border.all(
                  color: tokens.onSurface.withValues(alpha: 0.35),
                  width: 1,
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: ReelVaultTokens.gutterSm,
                  vertical: ReelVaultTokens.gutterXs,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(MaterialSymbols.tag, size: 13, color: tokens.accent),
                    const SizedBox(width: ReelVaultTokens.gutterXs),
                    Text(
                      '+ Tag',
                      style: ReelVaultTypography.labelSm.copyWith(
                        color: tokens.onSurface,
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

class _ReelsActionRail extends ConsumerWidget {
  const _ReelsActionRail({required this.clip, this.position = Duration.zero});

  final ReelClipItem clip;

  /// How far into the clip the portrait player is; landscape resumes here.
  final Duration position;

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDeleteVideoDialog(
      context,
      info: VideoFileInfo.fromReelClip(clip),
    );
    if (!confirmed || !context.mounted) return;
    ref.read(interactionsProvider.notifier).hide(clip.id);
    VideoPreloadCache.instance.forget(clip.id);
  }

  Future<void> _openMoreOptions(BuildContext context, WidgetRef ref) {
    return showReelsMoreOptionsSheet(
      context,
      info: VideoFileInfo.fromReelClip(clip),
      onToggleSave: (saved) =>
          ref.read(interactionsProvider.notifier).setSaved(clip.id, saved),
      onRenamed: (name) =>
          ref.read(interactionsProvider.notifier).rename(clip.id, name),
      onDeleted: () => _deleteFromDevice(context, ref),
      onShare: () =>
          shareVideoFile(context, ref, VideoFileInfo.fromReelClip(clip)),
    );
  }

  /// "Delete from Device" in the sheet really deletes the gallery file; the
  /// feed drops it once the library rescans.
  Future<void> _deleteFromDevice(BuildContext context, WidgetRef ref) async {
    final messenger = ScaffoldMessenger.maybeOf(context);
    final outcome = await deleteClipFromDevice(ref, clip.video);
    messenger?.hideCurrentSnackBar();
    messenger?.showSnackBar(
      SnackBar(
        content: Text(switch (outcome) {
          ClipDeleteOutcome.deleted =>
            '${clip.fileName} deleted from your device.',
          ClipDeleteOutcome.noDeviceFile =>
            'This clip has no device file, so it was only removed from the feed.',
          ClipDeleteOutcome.failed =>
            'The device did not delete this clip. Nothing was changed.',
        }),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _RailIconButton(
          semanticLabel: 'Like video',
          icon: clip.isLiked
              ? MaterialSymbols.favoriteFilled
              : MaterialSymbols.favorite,
          iconSize: 28,
          iconColor: clip.isLiked ? tokens.error : tokens.onSurface,
          label: 'Like',
          onTap: () =>
              ref.read(interactionsProvider.notifier).toggleLike(clip.id),
        ),
        const SizedBox(height: ReelVaultTokens.gutterMd),
        _RailIconButton(
          semanticLabel: 'Save video',
          icon: clip.isSaved
              ? MaterialSymbols.bookmarkFilled
              : MaterialSymbols.bookmark,
          iconSize: 28,
          iconColor: tokens.onSurface,
          label: 'Save',
          onTap: () =>
              ref.read(interactionsProvider.notifier).toggleSave(clip.id),
        ),
        const SizedBox(height: ReelVaultTokens.gutterMd),
        _RailIconButton(
          semanticLabel: 'Toggle sound',
          icon: clip.isMuted
              ? MaterialSymbols.volumeOff
              : MaterialSymbols.volumeUp,
          iconSize: 28,
          iconColor: tokens.onSurface,
          label: clip.isMuted ? 'Muted' : 'Sound',
          onTap: () =>
              ref.read(interactionsProvider.notifier).toggleMute(clip.id),
        ),
        const SizedBox(height: ReelVaultTokens.gutterMd),
        _RailIconButton(
          semanticLabel: 'Remove video',
          icon: MaterialSymbols.delete,
          iconSize: 26,
          iconColor: tokens.error,
          label: 'Remove',
          onTap: () => _confirmDelete(context, ref),
        ),
        const SizedBox(height: ReelVaultTokens.gutterMd),
        Semantics(
          button: true,
          label: 'More video options',
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => _openMoreOptions(context, ref),
            child: Icon(
              MaterialSymbols.moreVert,
              size: 24,
              color: tokens.onSurface,
            ),
          ),
        ),
        const SizedBox(height: ReelVaultTokens.gutterMd),
        Semantics(
          button: true,
          label: 'Open ${clip.folderName} folder profile',
          child: GestureDetector(
            onTap: () => _openFolderProfile(context, ref, clip),
            child: Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(ReelVaultTokens.radiusSm),
                border: Border.all(color: tokens.onSurface, width: 2),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(
                  ReelVaultTokens.radiusSm - 2,
                ),
                child: MediaThumbnail(image: clip.folderAvatar, decodeSize: 96),
              ),
            ),
          ),
        ),
        const SizedBox(height: ReelVaultTokens.gutterMd),
        _LandscapeButton(clip: clip, startPosition: position),
      ],
    );
  }
}

class _RailIconButton extends StatelessWidget {
  const _RailIconButton({
    required this.semanticLabel,
    required this.icon,
    required this.iconSize,
    required this.iconColor,
    required this.label,
    required this.onTap,
  });

  final String semanticLabel;
  final IconData icon;
  final double iconSize;
  final Color iconColor;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return Semantics(
      button: true,
      excludeSemantics: true,
      label: semanticLabel,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: iconSize,
              color: iconColor,
              shadows: const [Shadow(color: Color(0xCC000000), blurRadius: 6)],
            ),
            const SizedBox(height: ReelVaultTokens.gutterXs),
            Text(
              label,
              style: ReelVaultTypography.labelSm.copyWith(
                color: tokens.onSurface,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

void _openFolderProfile(
  BuildContext context,
  WidgetRef ref,
  ReelClipItem clip,
) {
  FolderProfileScreen.openByName(context, ref, clip.folderName);
}

class _LandscapeButton extends StatelessWidget {
  const _LandscapeButton({required this.clip, this.startPosition});

  final ReelClipItem clip;

  /// Hands the portrait position over so landscape continues, not restarts.
  final Duration? startPosition;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return Semantics(
      button: true,
      label: 'Watch in landscape',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => LandscapeReelViewer.open(
          context,
          clip.id,
          startPosition: startPosition,
        ),
        child: RepaintBoundary(
          child: ClipOval(
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
              child: SizedBox(
                width: 36,
                height: 36,
                child: ColoredBox(
                  color: tokens.frostedSurface,
                  child: Center(
                    child: Icon(
                      MaterialSymbols.fullscreen,
                      size: 20,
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

class _ReelsScrubberBar extends StatefulWidget {
  const _ReelsScrubberBar({required this.progress, required this.onSeek});

  final double progress;
  final ValueChanged<double> onSeek;

  @override
  State<_ReelsScrubberBar> createState() => _ReelsScrubberBarState();
}

class _ReelsScrubberBarState extends State<_ReelsScrubberBar> {
  double? _dragValue;

  void _updateFromLocalX(double localX, double width) {
    if (width <= 0) return;
    setState(() => _dragValue = (localX / width).clamp(0.0, 1.0));
  }

  void _finishDrag() {
    final value = _dragValue;
    setState(() => _dragValue = null);
    if (value != null) widget.onSeek(value);
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final dragging = _dragValue != null;
    final clamped = (_dragValue ?? widget.progress).clamp(0.0, 1.0);

    return Semantics(
      slider: true,
      label: 'Video progress',
      value: '${(clamped * 100).round()}%',
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          final barHeight = dragging ? 6.0 : 4.0;
          final thumbLeft = (clamped * width - 6).clamp(0.0, width - 12);

          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (details) => setState(
              () => _dragValue = (details.localPosition.dx / width).clamp(
                0.0,
                1.0,
              ),
            ),
            onTapUp: (_) => _finishDrag(),
            onTapCancel: () => setState(() => _dragValue = null),
            onHorizontalDragStart: (details) {
              _updateFromLocalX(details.localPosition.dx, width);
            },
            onHorizontalDragUpdate: (details) =>
                _updateFromLocalX(details.localPosition.dx, width),
            onHorizontalDragEnd: (_) => _finishDrag(),
            onHorizontalDragCancel: () => setState(() => _dragValue = null),
            child: SizedBox(
              height: 20,
              child: Stack(
                alignment: Alignment.bottomLeft,
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 100),
                    width: width,
                    height: barHeight,
                    color: tokens.onSurface.withValues(alpha: 0.25),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: FractionallySizedBox(
                        widthFactor: clamped,
                        child: ColoredBox(
                          color: tokens.onSurface,
                          child: const SizedBox.expand(),
                        ),
                      ),
                    ),
                  ),
                  if (dragging)
                    Positioned(
                      left: thumbLeft,
                      bottom: -3,
                      child: Container(
                        width: 12,
                        height: 12,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: tokens.onSurface,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
