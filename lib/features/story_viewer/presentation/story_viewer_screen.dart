import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:my_reels/features/library/domain/gallery_models.dart';
import 'package:my_reels/features/library/presentation/interactions_notifier.dart';
import 'package:my_reels/features/library/presentation/video_preload_cache.dart';
import 'package:my_reels/features/library/presentation/widgets/gallery_video_view.dart';
import 'package:my_reels/features/library/presentation/widgets/media_thumbnail.dart';
import 'package:my_reels/features/reels_feed/presentation/open_video_as_reel.dart';
import 'package:my_reels/features/story_viewer/domain/story_viewer_models.dart';
import 'package:my_reels/features/story_viewer/presentation/story_viewer_notifier.dart';
import 'package:my_reels/features/story_viewer/presentation/widgets/story_footer_bar.dart';
import 'package:my_reels/features/story_viewer/presentation/widgets/story_header_bar.dart';
import 'package:my_reels/theme/reel_vault_tokens.dart';

class StoryViewerScreen extends ConsumerStatefulWidget {
  const StoryViewerScreen({super.key});

  static Future<void> open(
    WidgetRef ref,
    BuildContext context, {
    required String folderId,
  }) {
    ref.read(storyViewerProvider.notifier).openFolder(folderId);
    return Navigator.of(context, rootNavigator: true).push<void>(
      PageRouteBuilder<void>(
        opaque: true,
        barrierColor: Colors.black,
        transitionDuration: const Duration(milliseconds: 240),
        reverseTransitionDuration: const Duration(milliseconds: 160),
        pageBuilder: (context, animation, secondaryAnimation) =>
            const StoryViewerScreen(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) =>
            FadeTransition(opacity: animation, child: child),
      ),
    );
  }

  @override
  ConsumerState<StoryViewerScreen> createState() => _StoryViewerScreenState();
}

class _StoryViewerScreenState extends ConsumerState<StoryViewerScreen>
    with TickerProviderStateMixin {
  late final AnimationController _progress;

  /// Swipe progress of the folder turn: 0 is the current folder, 1 is the
  /// next folder and -1 the previous one. The two folders are drawn as the
  /// two faces of a turning cube.
  late final AnimationController _cube;

  bool _wasPausedBeforeLongPress = false;

  @override
  void initState() {
    super.initState();
    _progress = AnimationController(vsync: this)
      ..addStatusListener(_handleProgressStatus);
    _cube = AnimationController(
      vsync: this,
      lowerBound: -1,
      upperBound: 1,
      duration: const Duration(milliseconds: 240),
    );
    _startCurrentClip();
  }

  @override
  void dispose() {
    _progress.dispose();
    _cube.dispose();
    super.dispose();
  }

  void _startCurrentClip() {
    final state = ref.read(storyViewerProvider);
    final clip = state.currentClip;
    if (clip == null) return;
    _preloadFollowingClip(state);
    _progress.duration = clip.playDuration;
    _progress.forward(from: 0);
  }

  /// Warms the next story clip so tapping through a folder never shows a dark
  /// frame while its player opens the file.
  void _preloadFollowingClip(StoryViewerState state) {
    final set = state.currentSet;
    if (set == null) return;
    final nextIndex = state.clipIndex + 1;
    if (nextIndex >= set.clips.length) return;
    final nextVideo = set.clips[nextIndex].video;
    if (nextVideo == null) return;
    VideoPreloadCache.instance.preload(nextVideo, muted: state.isMuted);
  }

  void _syncToCurrentClip() {
    if (!mounted) return;
    final state = ref.read(storyViewerProvider);
    final clip = state.currentClip;
    if (clip == null) return;
    _preloadFollowingClip(state);
    _progress.duration = clip.playDuration;
    if (state.isPaused) {
      _progress.stop();
      _progress.value = 0;
    } else {
      _progress.forward(from: 0);
    }
  }

  void _handleProgressStatus(AnimationStatus status) {
    if (status != AnimationStatus.completed) return;
    final finished = ref.read(storyViewerProvider.notifier).nextClip();
    if (finished) _close();
  }

  void _close() {
    if (!mounted) return;
    Navigator.of(context).maybePop();
  }

  void _next() {
    final finished = ref.read(storyViewerProvider.notifier).nextClip();
    if (finished) _close();
  }

  void _previous() {
    final moved = ref.read(storyViewerProvider.notifier).previousClip();
    if (!moved) {
      _progress.forward(from: 0);
    }
  }

  void _togglePause() {
    final paused = !ref.read(storyViewerProvider).isPaused;
    ref.read(storyViewerProvider.notifier).setPaused(paused);
    if (paused) {
      _progress.stop();
    } else {
      _progress.forward();
    }
  }

  void _toggleMute() {
    ref.read(storyViewerProvider.notifier).toggleMute();
  }

  void _deleteClip() {
    final clip = ref.read(storyViewerProvider).currentClip;
    if (clip != null) {
      ref.read(interactionsProvider.notifier).hide(clip.id);
    }
    final finished = ref.read(storyViewerProvider.notifier).deleteCurrentClip();
    if (finished) _close();
  }

  void _openInReels() {
    final state = ref.read(storyViewerProvider);
    final clip = state.currentClip;
    final set = state.currentSet;
    if (clip == null) return;
    _close();
    openVideoAsReel(
      ref,
      videoId: clip.id,
      folderId: set == null ? 'all' : set.folderId,
    );
  }

  void _handlePressStart() {
    _wasPausedBeforeLongPress = ref.read(storyViewerProvider).isPaused;
    if (_wasPausedBeforeLongPress) return;
    ref.read(storyViewerProvider.notifier).setPaused(true);
    _progress.stop();
  }

  void _handlePressEnd() {
    if (_wasPausedBeforeLongPress) return;
    ref.read(storyViewerProvider.notifier).setPaused(false);
    _progress.forward();
  }

  // --- Folder turn ---------------------------------------------------------

  double get _shellWidth =>
      context.size?.width ?? MediaQuery.sizeOf(context).width;

  /// The story moves with the finger: a left swipe turns the cube towards the
  /// next folder, a right swipe turns it back to the previous folder.
  void _handleSwipeStart(DragStartDetails details) {
    _cube.stop();
    _progress.stop();
  }

  void _handleSwipeUpdate(DragUpdateDetails details) {
    final width = _shellWidth;
    if (width <= 0) return;
    final state = ref.read(storyViewerProvider);
    var next = _cube.value - details.delta.dx / width;
    // The first and the last folder have nothing behind them: hold the cube
    // flat instead of turning to an empty face.
    if (next > 0 && state.setIndex + 1 >= state.sets.length) next = 0;
    if (next < 0 && state.setIndex <= 0) next = 0;
    _cube.value = next.clamp(-1.0, 1.0);
  }

  Future<void> _handleSwipeEnd(DragEndDetails details) async {
    final velocity = details.primaryVelocity ?? 0;
    final state = ref.read(storyViewerProvider);
    final value = _cube.value;

    final bool goNext;
    if (velocity.abs() > 250) {
      goNext = velocity < 0;
    } else {
      if (value.abs() < 0.25) {
        _settleCube();
        return;
      }
      goNext = value > 0;
    }

    final canTurn = goNext
        ? state.setIndex + 1 < state.sets.length
        : state.setIndex > 0;
    if (!canTurn) {
      _settleCube();
      return;
    }

    try {
      await _cube.animateTo(
        goNext ? 1 : -1,
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOutCubic,
      );
    } catch (_) {
      // A new drag took over the cube; nothing to finish.
      return;
    }
    if (!mounted) return;
    final notifier = ref.read(storyViewerProvider.notifier);
    if (goNext) {
      notifier.nextSet();
    } else {
      notifier.previousSet();
    }
    // The face that was coming in is now the current folder and lies flat on
    // screen, so resetting the cube shows the new folder without a jump.
    _cube.value = 0;
    _resumeProgress();
  }

  /// Turns back to the folder the user was already on.
  void _settleCube() {
    _cube
        .animateTo(
          0,
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
        )
        .orCancel
        .then((_) => _resumeProgress(), onError: (_) {});
  }

  void _resumeProgress() {
    if (!mounted) return;
    if (ref.read(storyViewerProvider).isPaused) return;
    _progress.forward();
  }

  /// Angle of one cube face. Both faces turn around the same vertical line at
  /// the middle of the screen, which is the edge of the box.
  double _faceAngle({required bool incoming, required double swipe}) {
    final t = swipe.abs().clamp(0.0, 1.0);
    final sign = swipe >= 0 ? 1.0 : -1.0;
    const quarter = math.pi / 2;
    return incoming ? sign * quarter * (1 - t) : -sign * quarter * t;
  }

  Widget _cubeFace({
    required double angle,
    required Widget child,
    double shade = 0,
  }) {
    return Transform(
      alignment: Alignment.center,
      transform: Matrix4.identity()
        ..setEntry(3, 2, 0.0016)
        ..rotateY(angle),
      child: Stack(
        fit: StackFit.expand,
        children: [
          child,
          if (shade > 0.001)
            IgnorePointer(
              child: ColoredBox(color: Colors.black.withValues(alpha: shade)),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final state = ref.watch(storyViewerProvider);
    final interactions = ref.watch(interactionsProvider);
    final set = state.currentSet;
    final clip = state.currentClip;

    ref.listen<String>(
      storyViewerProvider.select(
        (value) => '${value.setIndex}:${value.clipIndex}',
      ),
      (previous, next) {
        if (previous == next) return;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _syncToCurrentClip();
        });
      },
    );

    if (set == null || clip == null) {
      return Scaffold(backgroundColor: tokens.surface);
    }

    final isLiked = interactions.isLiked(clip.id);
    final isSaved = interactions.isSaved(clip.id);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarIconBrightness: Brightness.light,
      ),
      child: Scaffold(
        backgroundColor: tokens.surfaceContainerLowest,
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: ReelVaultTokens.shellMaxWidth,
            ),
            child: ClipRect(
              child: AnimatedBuilder(
                animation: _cube,
                builder: (context, _) {
                  final swipe = _cube.value;
                  final neighborIndex = state.setIndex + (swipe > 0 ? 1 : -1);
                  final neighborSet =
                      swipe.abs() > 0.002 &&
                          neighborIndex >= 0 &&
                          neighborIndex < state.sets.length
                      ? state.sets[neighborIndex]
                      : null;

                  return Stack(
                    fit: StackFit.expand,
                    children: [
                      // Keyed so the faces keep their state while the cube
                      // turns: a recreated gesture detector would drop the
                      // drag that is turning the cube.
                      KeyedSubtree(
                        key: const ValueKey<String>('story-cube-incoming'),
                        child: neighborSet == null
                            ? const SizedBox.expand()
                            : _cubeFace(
                                angle: _faceAngle(
                                  incoming: true,
                                  swipe: swipe,
                                ),
                                child: _IncomingStoryFace(set: neighborSet),
                              ),
                      ),
                      KeyedSubtree(
                        key: const ValueKey<String>('story-cube-current'),
                        child: _cubeFace(
                          angle: _faceAngle(incoming: false, swipe: swipe),
                          shade: swipe.abs().clamp(0.0, 1.0) * 0.38,
                          child: _buildLiveFace(
                            state: state,
                            set: set,
                            clip: clip,
                            isLiked: isLiked,
                            isSaved: isSaved,
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLiveFace({
    required StoryViewerState state,
    required StorySet set,
    required StoryClip clip,
    required bool isLiked,
    required bool isSaved,
  }) {
    return Stack(
      fit: StackFit.expand,
      children: [
        const ColoredBox(color: Color(0xFF0B0D10)),
        if (clip.video != null)
          GalleryVideoView(
            video: clip.video!,
            active: !state.isPaused,
            muted: state.isMuted,
            loop: false,
            // Show the whole frame. Filling the screen cropped tall clips
            // until some videos looked zoomed in.
            alwaysContain: true,
          )
        else
          MediaThumbnail(image: clip.image, decodeSize: 1290),
        Positioned.fill(
          child: SafeArea(
            child: _StoryTapZones(
              onPrevious: _previous,
              onNext: _next,
              onPressStart: _handlePressStart,
              onPressEnd: _handlePressEnd,
              onSwipeStart: _handleSwipeStart,
              onSwipeUpdate: _handleSwipeUpdate,
              onSwipeEnd: _handleSwipeEnd,
            ),
          ),
        ),
        SafeArea(
          child: DefaultTextStyle.merge(
            style: const TextStyle(
              shadows: [
                Shadow(
                  color: Color(0xCC000000),
                  blurRadius: 7,
                  offset: Offset(0, 1),
                ),
              ],
            ),
            child: Column(
              children: [
                StoryHeaderBar(
                  title: set.title,
                  avatar: set.avatar,
                  currentIndex: state.clipIndex,
                  clipCount: set.clips.length,
                  isPaused: state.isPaused,
                  isMuted: state.isMuted,
                  progress: _progress,
                  onTogglePause: _togglePause,
                  onToggleMute: _toggleMute,
                  onClose: _close,
                ),
                const Spacer(),
                StoryFooterBar(
                  clip: clip,
                  isLiked: isLiked,
                  isSaved: isSaved,
                  onOpenInReels: _openInReels,
                  onToggleLike: () =>
                      ref.read(interactionsProvider.notifier).toggleLike(clip.id),
                  onToggleSave: () =>
                      ref.read(interactionsProvider.notifier).toggleSave(clip.id),
                  onDelete: _deleteClip,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// The folder that the cube turns to. It shows a still frame: a second video
/// player during the turn would fight the current clip for the decoder.
class _IncomingStoryFace extends StatelessWidget {
  const _IncomingStoryFace({required this.set});

  final StorySet set;

  @override
  Widget build(BuildContext context) {
    final MediaImage? image = set.clips.isEmpty ? null : set.clips.first.image;

    return ColoredBox(
      color: const Color(0xFF0B0D10),
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (image != null)
            Center(
              child: MediaThumbnail(
                image: image,
                fit: BoxFit.contain,
                decodeSize: 1080,
              ),
            ),
          Positioned(
            top: 18,
            left: 18,
            right: 18,
            child: Text(
              set.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 15,
                fontWeight: FontWeight.w600,
                shadows: [
                  Shadow(
                    color: Color(0xCC000000),
                    blurRadius: 7,
                    offset: Offset(0, 1),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StoryTapZones extends StatelessWidget {
  const _StoryTapZones({
    required this.onPrevious,
    required this.onNext,
    required this.onPressStart,
    required this.onPressEnd,
    required this.onSwipeStart,
    required this.onSwipeUpdate,
    required this.onSwipeEnd,
  });

  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final VoidCallback onPressStart;
  final VoidCallback onPressEnd;
  final GestureDragStartCallback onSwipeStart;
  final GestureDragUpdateCallback onSwipeUpdate;
  final GestureDragEndCallback onSwipeEnd;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      // The story moves with the finger: swiping left turns to the next folder,
      // swiping right back to the previous one, and the whole page turns like
      // a side of a box instead of switching with no motion.
      onHorizontalDragStart: onSwipeStart,
      onHorizontalDragUpdate: onSwipeUpdate,
      onHorizontalDragEnd: onSwipeEnd,
      onHorizontalDragCancel: () {},
      child: Row(
        children: [
          Expanded(
            flex: 32,
            child: _StoryTapZone(
              semanticLabel: 'Previous story',
              onTap: onPrevious,
              onPressStart: onPressStart,
              onPressEnd: onPressEnd,
            ),
          ),
          Expanded(
            flex: 68,
            child: _StoryTapZone(
              semanticLabel: 'Next story',
              onTap: onNext,
              onPressStart: onPressStart,
              onPressEnd: onPressEnd,
            ),
          ),
        ],
      ),
    );
  }
}

class _StoryTapZone extends StatelessWidget {
  const _StoryTapZone({
    required this.semanticLabel,
    required this.onTap,
    required this.onPressStart,
    required this.onPressEnd,
  });

  final String semanticLabel;
  final VoidCallback onTap;
  final VoidCallback onPressStart;
  final VoidCallback onPressEnd;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: semanticLabel,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        onLongPressStart: (_) => onPressStart(),
        onLongPressEnd: (_) => onPressEnd(),
        child: const SizedBox.expand(),
      ),
    );
  }
}
