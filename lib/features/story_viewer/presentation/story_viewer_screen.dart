import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:my_reels/features/library/presentation/interactions_notifier.dart';
import 'package:my_reels/features/library/presentation/video_preload_cache.dart';
import 'package:my_reels/features/library/presentation/widgets/gallery_video_view.dart';
import 'package:my_reels/features/library/presentation/widgets/media_thumbnail.dart';
import 'package:my_reels/features/reels_feed/presentation/open_video_as_reel.dart';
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
    with SingleTickerProviderStateMixin {
  late final AnimationController _progress;
  bool _wasPausedBeforeLongPress = false;

  @override
  void initState() {
    super.initState();
    _progress = AnimationController(vsync: this)
      ..addStatusListener(_handleProgressStatus);
    _startCurrentClip();
  }

  @override
  void dispose() {
    _progress.dispose();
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

  /// Swipe left: skip the rest of this folder and open the next one at its
  /// first clip, without watching the clips in between.
  void _nextFolder() {
    ref.read(storyViewerProvider.notifier).nextSet();
  }

  /// Swipe right: open the previous folder at its first clip. At the first
  /// folder the swipe does nothing.
  void _previousFolder() {
    ref.read(storyViewerProvider.notifier).previousSet();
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
              child: Stack(
                fit: StackFit.expand,
                children: [
                  const ColoredBox(color: Color(0xFF0B0D10)),
                  if (clip.video != null)
                    GalleryVideoView(
                      video: clip.video!,
                      active: !state.isPaused,
                      muted: state.isMuted,
                      loop: false,
                      // Show the whole frame. Filling the screen cropped tall
                      // clips until some videos looked zoomed in.
                      alwaysContain: true,
                    )
                  else
                    MediaThumbnail(image: clip.image, decodeSize: 1290),
                  Positioned.fill(
                    child: SafeArea(
                      child: _StoryTapZones(
                        onPrevious: _previous,
                        onNext: _next,
                        onPreviousFolder: _previousFolder,
                        onNextFolder: _nextFolder,
                        onPressStart: _handlePressStart,
                        onPressEnd: _handlePressEnd,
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
                            onToggleLike: () => ref
                                .read(interactionsProvider.notifier)
                                .toggleLike(clip.id),
                            onToggleSave: () => ref
                                .read(interactionsProvider.notifier)
                                .toggleSave(clip.id),
                            onDelete: _deleteClip,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _StoryTapZones extends StatelessWidget {
  const _StoryTapZones({
    required this.onPrevious,
    required this.onNext,
    required this.onPreviousFolder,
    required this.onNextFolder,
    required this.onPressStart,
    required this.onPressEnd,
  });

  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final VoidCallback onPreviousFolder;
  final VoidCallback onNextFolder;
  final VoidCallback onPressStart;
  final VoidCallback onPressEnd;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      // The story moves with the finger: swiping left brings the next folder
      // in from the right, swiping right goes back to the previous folder.
      onHorizontalDragEnd: (details) {
        final velocity = details.primaryVelocity ?? 0;
        if (velocity < -250) {
          onNextFolder();
        } else if (velocity > 250) {
          onPreviousFolder();
        }
      },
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
