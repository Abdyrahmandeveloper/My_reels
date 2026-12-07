import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:my_reels/core/icons/material_symbols.dart';
import 'package:my_reels/features/library/domain/gallery_models.dart';
import 'package:my_reels/features/library/presentation/interactions_notifier.dart';
import 'package:my_reels/features/library/presentation/playback_prefs_notifier.dart';
import 'package:my_reels/features/library/presentation/widgets/gallery_video_view.dart';
import 'package:my_reels/features/library/presentation/widgets/media_thumbnail.dart';
import 'package:my_reels/features/reels_feed/domain/reels_feed_models.dart';
import 'package:my_reels/features/reels_feed/presentation/reels_feed_notifier.dart';
import 'package:my_reels/theme/reel_vault_tokens.dart';
import 'package:video_player/video_player.dart';

class LandscapeReelViewer extends ConsumerStatefulWidget {
  const LandscapeReelViewer({
    super.key,
    required this.clipId,
    this.startPosition,
  });

  final String clipId;

  /// The position the portrait reel was on when landscape was opened, so the
  /// clip continues there instead of starting over from the first frame.
  final Duration? startPosition;

  static Future<void> open(
    BuildContext context,
    String clipId, {
    Duration? startPosition,
  }) {
    return Navigator.of(context, rootNavigator: true).push<void>(
      PageRouteBuilder<void>(
        opaque: true,
        transitionDuration: const Duration(milliseconds: 220),
        reverseTransitionDuration: const Duration(milliseconds: 160),
        pageBuilder: (context, animation, secondaryAnimation) =>
            LandscapeReelViewer(clipId: clipId, startPosition: startPosition),
        transitionsBuilder: (context, animation, secondaryAnimation, child) =>
            FadeTransition(opacity: animation, child: child),
      ),
    );
  }

  @override
  ConsumerState<LandscapeReelViewer> createState() =>
      _LandscapeReelViewerState();
}

class _LandscapeReelViewerState extends ConsumerState<LandscapeReelViewer> {
  static const Duration _seekStep = Duration(seconds: 10);
  static const Duration _seekFeedbackDuration = Duration(milliseconds: 650);

  /// How long the controls stay on screen after the last touch.
  static const Duration _controlsAutoHide = Duration(seconds: 3);
  static const Duration _holdDelay = Duration(milliseconds: 240);

  bool _controlsVisible = true;
  bool _paused = false;
  VideoPlayerController? _controller;
  int _seekDirection = 0;
  Timer? _seekFeedbackTimer;
  Timer? _controlsTimer;
  Timer? _holdTimer;

  /// Press-and-hold anywhere on the video plays it at 2x.
  bool _speedBoost = false;
  bool _suppressTap = false;

  @override
  void initState() {
    super.initState();
    SystemChrome.setPreferredOrientations(const [
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    _restartControlsTimer();
  }

  @override
  void dispose() {
    _seekFeedbackTimer?.cancel();
    _controlsTimer?.cancel();
    _holdTimer?.cancel();
    SystemChrome.setPreferredOrientations(const [DeviceOrientation.portraitUp]);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  /// The bars and labels fade out on their own a few seconds after the last
  /// touch, so a landscape clip can be watched without anything on top of it.
  void _restartControlsTimer() {
    _controlsTimer?.cancel();
    _controlsTimer = Timer(_controlsAutoHide, () {
      if (!mounted || !_controlsVisible) return;
      setState(() => _controlsVisible = false);
    });
  }

  void _showControls() {
    if (!_controlsVisible) setState(() => _controlsVisible = true);
    _restartControlsTimer();
  }

  void _toggleControls() {
    if (_controlsVisible) {
      _controlsTimer?.cancel();
      setState(() => _controlsVisible = false);
    } else {
      _showControls();
    }
  }

  void _beginHold() {
    _suppressTap = false;
    _holdTimer?.cancel();
    _holdTimer = Timer(_holdDelay, () {
      if (!mounted) return;
      // The hold is a speed-up, not a tap: the release must not toggle the
      // controls on top of it.
      _suppressTap = true;
      setState(() => _speedBoost = true);
    });
  }

  void _endHold() {
    _holdTimer?.cancel();
    if (!_speedBoost) return;
    if (mounted) setState(() => _speedBoost = false);
  }

  void _handleTap() {
    if (_suppressTap) {
      _suppressTap = false;
      return;
    }
    _toggleControls();
  }

  void _togglePlayback() {
    setState(() => _paused = !_paused);
    _restartControlsTimer();
    final controller = _controller;
    if (controller == null) return;
    if (_paused) {
      controller.pause();
    } else {
      controller.play();
    }
  }

  void _seekTo(Duration duration, double value) {
    _restartControlsTimer();
    _controller?.seekTo(duration * value.clamp(0.0, 1.0));
  }

  /// Double-tap seek, YouTube style: the left half rewinds and the right half
  /// jumps forward. The target is clamped inside the clip.
  void _seekBy(Duration offset, int direction) {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) return;
    final durationMs = controller.value.duration.inMilliseconds;
    if (durationMs <= 0) return;
    final targetMs = (controller.value.position + offset).inMilliseconds.clamp(
      0,
      durationMs,
    );
    controller.seekTo(Duration(milliseconds: targetMs));
    _showSeekFeedback(direction);
  }

  void _showSeekFeedback(int direction) {
    _seekFeedbackTimer?.cancel();
    setState(() => _seekDirection = direction);
    _seekFeedbackTimer = Timer(_seekFeedbackDuration, () {
      if (!mounted) return;
      setState(() => _seekDirection = 0);
    });
  }

  @override
  Widget build(BuildContext context) {
    final clips = ref.watch(reelsClipsProvider);
    final interactions = ref.watch(interactionsProvider);
    final index = clips.indexWhere((clip) => clip.id == widget.clipId);

    if (index < 0) {
      return const Scaffold(backgroundColor: Colors.black);
    }
    final clip = clips[index];
    final isMuted = clip.isMuted;
    final isLiked = interactions.isLiked(clip.id);
    final isSaved = interactions.isSaved(clip.id);
    final playback = ref.watch(playbackPrefsProvider);
    final controller = _controller;
    final speed = _speedBoost ? 2.0 : playback.speed;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarIconBrightness: Brightness.light,
      ),
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Stack(
          fit: StackFit.expand,
          children: [
            GalleryVideoView(
              video: clip.video,
              active: !_paused,
              muted: isMuted,
              speed: speed,
              loop: playback.loop,
              alwaysContain: true,
              enableTapToggle: false,
              // Continue from the portrait position instead of restarting.
              initialPosition: widget.startPosition,
              onControllerReady: (value) {
                if (!mounted) return;
                setState(() => _controller = value);
              },
            ),
            Positioned.fill(
              child: Listener(
                behavior: HitTestBehavior.opaque,
                onPointerDown: (_) => _beginHold(),
                onPointerUp: (_) => _endHold(),
                onPointerCancel: (_) => _endHold(),
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: _handleTap,
                  onDoubleTapDown: (details) {
                    final forward =
                        details.localPosition.dx >=
                        MediaQuery.sizeOf(context).width / 2;
                    _seekBy(forward ? _seekStep : -_seekStep, forward ? 1 : -1);
                  },
                  onDoubleTap: () {},
                ),
              ),
            ),
            if (_speedBoost)
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: SafeArea(
                  bottom: false,
                  child: IgnorePointer(
                    child: Center(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.86),
                          borderRadius: BorderRadius.circular(
                            ReelVaultTokens.radiusFull,
                          ),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: ReelVaultTokens.gutterMd,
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
                  ),
                ),
              ),
            if (_seekDirection != 0)
              Positioned.fill(
                child: IgnorePointer(
                  child: Align(
                    alignment: _seekDirection > 0
                        ? Alignment.centerRight
                        : Alignment.centerLeft,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: ReelVaultTokens.gutterXl * 2,
                      ),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.55),
                          borderRadius: BorderRadius.circular(
                            ReelVaultTokens.radiusFull,
                          ),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: ReelVaultTokens.gutterLg,
                            vertical: ReelVaultTokens.gutterMd,
                          ),
                          child: Text(
                            _seekDirection > 0 ? '+10s' : '-10s',
                            style: ReelVaultTypography.titleMd.copyWith(
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            AnimatedOpacity(
              opacity: _controlsVisible ? 1 : 0,
              duration: const Duration(milliseconds: 160),
              child: IgnorePointer(
                ignoring: !_controlsVisible,
                // Any touch on the bars keeps them up a little longer.
                child: Listener(
                  onPointerDown: (_) => _restartControlsTimer(),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Positioned(
                        top: 0,
                        left: 0,
                        right: 0,
                        child: _LandscapeTopBar(clip: clip),
                      ),
                      Center(
                        child: _PlayerButton(
                          icon: _paused
                              ? MaterialSymbols.playArrow
                              : MaterialSymbols.pause,
                          semanticLabel: _paused
                              ? 'Resume video'
                              : 'Pause video',
                          onTap: _togglePlayback,
                        ),
                      ),
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: 0,
                        child:
                            controller == null ||
                                !controller.value.isInitialized
                            ? _LandscapeBottomBar(
                                clip: clip,
                                position: Duration.zero,
                                duration: clip.video.duration,
                                isMuted: isMuted,
                                isLiked: isLiked,
                                isSaved: isSaved,
                                onToggleMute: () => ref
                                    .read(interactionsProvider.notifier)
                                    .toggleMute(clip.id),
                                onToggleLike: () => ref
                                    .read(interactionsProvider.notifier)
                                    .toggleLike(clip.id),
                                onToggleSave: () => ref
                                    .read(interactionsProvider.notifier)
                                    .toggleSave(clip.id),
                                onSeek: (_) {},
                              )
                            : ValueListenableBuilder<VideoPlayerValue>(
                                valueListenable: controller,
                                builder: (context, value, _) {
                                  final duration =
                                      value.duration.inMilliseconds > 0
                                      ? value.duration
                                      : clip.video.duration;
                                  return _LandscapeBottomBar(
                                    clip: clip,
                                    position: value.position,
                                    duration: duration,
                                    isMuted: isMuted,
                                    isLiked: isLiked,
                                    isSaved: isSaved,
                                    onToggleMute: () => ref
                                        .read(interactionsProvider.notifier)
                                        .toggleMute(clip.id),
                                    onToggleLike: () => ref
                                        .read(interactionsProvider.notifier)
                                        .toggleLike(clip.id),
                                    onToggleSave: () => ref
                                        .read(interactionsProvider.notifier)
                                        .toggleSave(clip.id),
                                    onSeek: (fraction) =>
                                        _seekTo(duration, fraction),
                                  );
                                },
                              ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (!_controlsVisible)
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      ReelVaultTokens.gutterLg,
                      ReelVaultTokens.gutterSm,
                      ReelVaultTokens.gutterLg,
                      0,
                    ),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: _PlayerButton(
                        compact: true,
                        icon: MaterialSymbols.arrowBack,
                        semanticLabel: 'Exit landscape',
                        onTap: () => Navigator.of(context).maybePop(),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _LandscapeTopBar extends StatelessWidget {
  const _LandscapeTopBar({required this.clip});

  final ReelClipItem clip;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          ReelVaultTokens.gutterLg,
          ReelVaultTokens.gutterSm,
          ReelVaultTokens.gutterLg,
          0,
        ),
        child: Row(
          children: [
            _PlayerButton(
              compact: true,
              icon: MaterialSymbols.arrowBack,
              semanticLabel: 'Exit landscape',
              onTap: () => Navigator.of(context).maybePop(),
            ),
            const SizedBox(width: ReelVaultTokens.gutterMd),
            ClipOval(
              child: MediaThumbnail(
                image: clip.folderAvatar,
                width: 32,
                height: 32,
                decodeSize: 96,
              ),
            ),
            const SizedBox(width: ReelVaultTokens.gutterSm),
            Expanded(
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
                    '${clip.folderName} · ${clip.folderPath}',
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
            _PlayerButton(
              compact: true,
              icon: MaterialSymbols.fullscreenExit,
              semanticLabel: 'Exit fullscreen',
              onTap: () => Navigator.of(context).maybePop(),
            ),
          ],
        ),
      ),
    );
  }
}

class _LandscapeBottomBar extends StatelessWidget {
  const _LandscapeBottomBar({
    required this.clip,
    required this.position,
    required this.duration,
    required this.isMuted,
    required this.isLiked,
    required this.isSaved,
    required this.onToggleMute,
    required this.onToggleLike,
    required this.onToggleSave,
    required this.onSeek,
  });

  final ReelClipItem clip;
  final Duration position;
  final Duration duration;
  final bool isMuted;
  final bool isLiked;
  final bool isSaved;
  final VoidCallback onToggleMute;
  final VoidCallback onToggleLike;
  final VoidCallback onToggleSave;
  final ValueChanged<double> onSeek;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final progress = duration.inMilliseconds <= 0
        ? 0.0
        : (position.inMilliseconds / duration.inMilliseconds).clamp(0.0, 1.0);

    return DefaultTextStyle.merge(
      style: const TextStyle(
        shadows: [
          Shadow(color: Color(0xCC000000), blurRadius: 7, offset: Offset(0, 1)),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            ReelVaultTokens.gutterLg,
            ReelVaultTokens.gutterXl,
            ReelVaultTokens.gutterLg,
            ReelVaultTokens.gutterSm,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Text(
                    formatClockLabel(position),
                    style: ReelVaultTypography.monoSm,
                  ),
                  const SizedBox(width: ReelVaultTokens.gutterSm),
                  Expanded(
                    child: _LandscapeProgressBar(
                      progress: progress,
                      onChanged: onSeek,
                    ),
                  ),
                  const SizedBox(width: ReelVaultTokens.gutterSm),
                  Text(
                    formatClockLabel(duration),
                    style: ReelVaultTypography.monoSm.copyWith(
                      color: tokens.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: ReelVaultTokens.gutterSm),
              Row(
                children: [
                  Icon(
                    MaterialSymbols.folderOpen,
                    size: 16,
                    color: tokens.onSurfaceVariant,
                  ),
                  const SizedBox(width: ReelVaultTokens.gutterXs),
                  Expanded(
                    child: Text(
                      '${clip.folderPath} · ${clip.video.resolutionLabel}',
                      style: ReelVaultTypography.monoSm.copyWith(
                        color: tokens.onSurfaceVariant,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  _LandscapeAction(
                    icon: isLiked
                        ? MaterialSymbols.favoriteFilled
                        : MaterialSymbols.favorite,
                    color: isLiked ? tokens.error : tokens.onSurface,
                    label: 'Like',
                    onTap: onToggleLike,
                  ),
                  const SizedBox(width: ReelVaultTokens.gutterLg),
                  _LandscapeAction(
                    icon: isSaved
                        ? MaterialSymbols.bookmarkFilled
                        : MaterialSymbols.bookmark,
                    color: tokens.onSurface,
                    label: 'Save',
                    onTap: onToggleSave,
                  ),
                  const SizedBox(width: ReelVaultTokens.gutterLg),
                  _LandscapeAction(
                    icon: isMuted
                        ? MaterialSymbols.volumeOff
                        : MaterialSymbols.volumeUp,
                    color: tokens.onSurface,
                    label: isMuted ? 'Muted' : 'Sound',
                    onTap: onToggleMute,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LandscapeProgressBar extends StatelessWidget {
  const _LandscapeProgressBar({
    required this.progress,
    required this.onChanged,
  });

  final double progress;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return Semantics(
      slider: true,
      label: 'Landscape video progress',
      value: '${(progress * 100).round()}%',
      child: LayoutBuilder(
        builder: (context, constraints) {
          void update(Offset local) {
            if (constraints.maxWidth <= 0) return;
            onChanged((local.dx / constraints.maxWidth).clamp(0.0, 1.0));
          }

          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (details) => update(details.localPosition),
            onHorizontalDragUpdate: (details) => update(details.localPosition),
            child: SizedBox(
              height: 20,
              child: Center(
                child: Stack(
                  children: [
                    Container(
                      width: constraints.maxWidth,
                      height: 3,
                      color: tokens.onSurface.withValues(alpha: 0.3),
                    ),
                    Positioned(
                      left: 0,
                      top: 0,
                      width: constraints.maxWidth * progress,
                      height: 3,
                      child: ColoredBox(color: tokens.accent),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _LandscapeAction extends StatelessWidget {
  const _LandscapeAction({
    required this.icon,
    required this.color,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return Semantics(
      button: true,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 22, color: color),
            const SizedBox(width: ReelVaultTokens.gutterXs),
            Text(
              label,
              style: ReelVaultTypography.labelSm.copyWith(
                color: tokens.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PlayerButton extends StatelessWidget {
  const _PlayerButton({
    required this.icon,
    required this.semanticLabel,
    required this.onTap,
    this.compact = false,
  });

  final IconData icon;
  final String semanticLabel;
  final VoidCallback onTap;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final size = compact ? 36.0 : 64.0;

    return Semantics(
      button: true,
      label: semanticLabel,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: tokens.frostedSurface,
            border: Border.all(color: tokens.onSurface.withValues(alpha: 0.25)),
          ),
          child: Icon(icon, size: compact ? 20 : 32, color: tokens.onSurface),
        ),
      ),
    );
  }
}
