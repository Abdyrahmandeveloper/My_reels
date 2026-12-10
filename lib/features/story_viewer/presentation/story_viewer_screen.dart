import 'dart:async';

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
  /// next folder and -1 the previous one.
  late final AnimationController _cube;

  Timer? _preloadTimer;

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
      // Without this the controller starts at its lower bound (-1): the
      // neighbour folder stands flat in front while the real folder is turned
      // edge-on, which left a screen that could not be tapped or swiped.
      value: 0,
      duration: const Duration(milliseconds: 240),
    );
    // The screen under the story can hold warm players. A phone only has a
    // few decoders, so the story takes them back before it opens its clip.
    VideoPreloadCache.instance.clear();
    _startCurrentClip();
  }

  @override
  void dispose() {
    _preloadTimer?.cancel();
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
  ///
  /// The warm-up waits until the clip on screen is really playing. Opening the
  /// two players at the same moment is what made the visible clip sit on
  /// "Tap to retry" on phones with a small number of decoders.
  void _preloadFollowingClip(StoryViewerState state) {
    _preloadTimer?.cancel();
    final set = state.currentSet;
    if (set == null) return;
    final nextIndex = state.clipIndex + 1;
    if (nextIndex >= set.clips.length) return;
    final nextVideo = set.clips[nextIndex].video;
    if (nextVideo == null) return;
    _preloadTimer = Timer(const Duration(milliseconds: 1400), () {
      if (!mounted) return;
      VideoPreloadCache.instance.preload(
        nextVideo,
        muted: ref.read(storyViewerProvider).isMuted,
      );
    });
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

  /// The story moves with the finger: a left swipe pulls the next folder in
  /// from the right, a right swipe brings the previous folder back.
  void _handleSwipeStart(DragStartDetails details) {
    _cube.stop();
    _progress.stop();
  }

  void _handleSwipeUpdate(DragUpdateDetails details) {
    final width = _shellWidth;
    if (width <= 0) return;
    final state = ref.read(storyViewerProvider);
    // About 90% of the screen width with the finger is one full folder turn.
    var next = _cube.value - details.delta.dx / (width * 0.9);
    // The first and the last folder have nothing behind them: stay put
    // instead of sliding to an empty screen.
    if (next > 0 && state.setIndex + 1 >= state.sets.length) next = 0;
    if (next < 0 && state.setIndex <= 0) next = 0;
    _cube.value = next.clamp(-1.0, 1.0);
  }

  Future<void> _handleSwipeEnd(DragEndDetails details) async {
    final velocity = details.primaryVelocity ?? 0;
    final state = ref.read(storyViewerProvider);
    final value = _cube.value;

    final bool goNext;
    if (velocity.abs() > 220) {
      goNext = velocity < 0;
    } else {
      // A short drag that has moved the folder a fifth of the way counts as a
      // real turn, so the story reacts to a light flick.
      if (value.abs() < 0.2) {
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
      // Fast start, soft landing: the folder arrives at once and stops
      // exactly on the edge instead of drifting in.
      await _cube.animateTo(
        goNext ? 1 : -1,
        duration: Duration(
          milliseconds: (230 - velocity.abs() / 32).clamp(120, 230).round(),
        ),
        curve: Curves.easeOutCubic,
      );
    } catch (_) {
      // A new drag took over the move; nothing to finish.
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
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
        )
        .orCancel
        .then((_) => _resumeProgress(), onError: (_) {});
  }

  void _resumeProgress() {
    if (!mounted) return;
    if (ref.read(storyViewerProvider).isPaused) return;
    _progress.forward();
  }

  /// One folder during a turn.
  ///
  /// The folder on screen leaves with the finger and grows a little darker,
  /// while the folder that comes in takes its place, so the move reads as one
  /// folder sliding over another instead of two pictures swapping. The touching
  /// edges stay glued, so no black gap shows between the two folders.
  Widget _folderFace({
    required double width,
    required bool incoming,
    required double swipe,
    required Widget child,
  }) {
    final amount = swipe.abs().clamp(0.0, 1.0);
    final direction = swipe >= 0 ? 1.0 : -1.0;

    final double dx;
    final double scale;
    double shade = 0;
    if (incoming) {
      // The edge stays glued to the folder that leaves, so no black slit can
      // open between the two during the swipe.
      dx = direction * width * (1 - amount);
      scale = 1;
    } else {
      dx = -direction * width * amount;
      scale = 1 - 0.05 * amount;
      shade = 0.32 * amount;
    }

    return Transform.translate(
      offset: Offset(dx, 0),
      child: Transform.scale(
        scale: scale,
        child: Stack(
          fit: StackFit.expand,
          children: [
            child,
            if (shade > 0.001)
              IgnorePointer(
                child: ColoredBox(
                  color: Colors.black.withValues(alpha: shade),
                ),
              ),
          ],
        ),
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
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final width = constraints.maxWidth;
                  // The folder on screen is built once per frame of the app,
                  // not once per frame of the drag, so the swipe stays smooth
                  // even while a video plays under it.
                  return AnimatedBuilder(
                    animation: _cube,
                    child: _buildLiveFace(
                      state: state,
                      set: set,
                      clip: clip,
                      isLiked: isLiked,
                      isSaved: isSaved,
                    ),
                    builder: (context, liveFace) {
                      final swipe = _cube.value;
                      final amount = swipe.abs().clamp(0.0, 1.0);
                      final neighborIndex =
                          state.setIndex + (swipe > 0 ? 1 : -1);
                      final neighborSet =
                          amount > 0.001 &&
                              neighborIndex >= 0 &&
                              neighborIndex < state.sets.length
                          ? state.sets[neighborIndex]
                          : null;

                      return Stack(
                        fit: StackFit.expand,
                        children: [
                          // Keyed so a folder keeps its state for the whole
                          // drag: a recreated tap layer would drop the drag.
                          KeyedSubtree(
                            key: const ValueKey<String>('story-folder-next'),
                            child: neighborSet == null
                                ? const SizedBox.expand()
                                : _folderFace(
                                    width: width,
                                    incoming: true,
                                    swipe: swipe,
                                    child: _IncomingStoryFace(set: neighborSet),
                                  ),
                          ),
                          KeyedSubtree(
                            key: const ValueKey<String>(
                              'story-folder-current',
                            ),
                            child: _folderFace(
                              width: width,
                              incoming: false,
                              swipe: swipe,
                              child: liveFace ?? const SizedBox.expand(),
                            ),
                          ),
                        ],
                      );
                    },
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
            // A new clip needs a new player state. Reusing one view for
            // another file could leave the story parked on its poster.
            key: ValueKey<String>(clip.id),
            video: clip.video!,
            // Always the clip on screen, so a pause never unloads it.
            active: true,
            paused: state.isPaused,
            muted: state.isMuted,
            loop: false,
            // Show the whole frame. Filling the screen cropped tall clips
            // until some videos looked zoomed in.
            alwaysContain: true,
            // The badge would sit under the story tap layer and never be
            // reachable; the player retries on its own instead.
            showRetryBadge: false,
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

/// The folder that slides in during a swipe.
///
/// It shows the same chrome as the live story (progress bars, name and counter,
/// footer), so the swipe reads as one folder arriving and not as a bare picture
/// passing over the story. It is a still frame: a second video player during the
/// turn would fight the current clip for the decoder.
class _IncomingStoryFace extends StatelessWidget {
  const _IncomingStoryFace({required this.set});

  final StorySet set;

  static const Animation<double> _freshProgress = AlwaysStoppedAnimation<double>(
    0,
  );

  static void _noop() {}

  @override
  Widget build(BuildContext context) {
    final MediaImage? image = set.clips.isEmpty ? null : set.clips.first.image;
    final StoryClip? firstClip = set.clips.isEmpty ? null : set.clips.first;

    return ColoredBox(
      color: const Color(0xFF0B0D10),
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Same soft background as the live clip, so the folder that comes in
          // looks like the story itself and not like a bare picture.
          if (image != null) MediaBackdrop(image: image),
          if (image != null)
            Center(
              child: MediaThumbnail(
                image: image,
                fit: BoxFit.contain,
                decodeSize: 1080,
              ),
            ),
          // The chrome is only there to look like the story that is coming in;
          // the drag belongs to the folder on screen, so this copy takes no
          // touches.
          Positioned.fill(
            child: IgnorePointer(
              child: SafeArea(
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
                        currentIndex: 0,
                        clipCount: set.clips.length,
                        isPaused: false,
                        isMuted: false,
                        progress: _freshProgress,
                        onTogglePause: _noop,
                        onToggleMute: _noop,
                        onClose: _noop,
                      ),
                      const Spacer(),
                      if (firstClip != null)
                        StoryFooterBar(
                          clip: firstClip,
                          isLiked: false,
                          isSaved: false,
                          onOpenInReels: _noop,
                          onToggleLike: _noop,
                          onToggleSave: _noop,
                          onDelete: _noop,
                        ),
                    ],
                  ),
                ),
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
