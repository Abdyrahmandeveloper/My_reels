import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:my_reels/core/icons/material_symbols.dart';
import 'package:my_reels/core/navigation/app_nav.dart';
import 'package:my_reels/core/navigation/app_route_observer.dart';
import 'package:my_reels/features/library/presentation/library_prefs_notifier.dart';
import 'package:my_reels/features/library/presentation/video_preload_cache.dart';
import 'package:my_reels/features/reels_feed/domain/reels_feed_models.dart';
import 'package:my_reels/features/reels_feed/presentation/reels_feed_notifier.dart';
import 'package:my_reels/features/reels_feed/presentation/widgets/reels_clip_page.dart';
import 'package:my_reels/features/reels_feed/presentation/widgets/reels_top_header.dart';
import 'package:my_reels/theme/reel_vault_tokens.dart';

class ReelsFeedScreen extends ConsumerStatefulWidget {
  const ReelsFeedScreen({super.key});

  @override
  ConsumerState<ReelsFeedScreen> createState() => _ReelsFeedScreenState();
}

class _ReelsFeedScreenState extends ConsumerState<ReelsFeedScreen>
    with RouteAware {
  final PageController _controller = PageController();

  /// The clip the user is looking at. Tracking the id instead of the page
  /// index is what keeps the feed in place when a clip is deleted: the next
  /// clip slides into the same slot, and the clip above it is still the clip
  /// that was above it a moment ago.
  String? _anchorClipId;
  int _pageIndex = 0;
  String? _feedKey;
  String? _preloadKey;
  Timer? _preloadTimer;
  bool _jumpScheduled = false;
  bool _routeVisible = true;
  bool _routeSubscribed = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_routeSubscribed) return;
    final route = ModalRoute.of(context);
    if (route is! PageRoute) return;
    appRouteObserver.subscribe(this, route);
    _routeSubscribed = true;
  }

  @override
  void didPush() {
    if (mounted) setState(() => _routeVisible = true);
  }

  @override
  void didPopNext() {
    if (mounted) setState(() => _routeVisible = true);
  }

  @override
  void didPushNext() {
    if (mounted) setState(() => _routeVisible = false);
  }

  @override
  void didPop() {
    if (mounted) setState(() => _routeVisible = false);
  }

  @override
  void dispose() {
    appRouteObserver.unsubscribe(this);
    _preloadTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  /// A new folder selection, collection or hand-off clip changes the feed.
  ///
  /// A hand-off clip is shown, and any other change goes back to the clip the
  /// user was on in that same feed (the same album, sort mode and shuffle),
  /// so tapping the Reels tab or pressing back from another tab does not throw
  /// the user back to the first clip.
  void _startFeedAt(ReelsFeedState feed, List<ReelClipItem> clips) {
    final notifier = ref.read(reelsFeedNotifierProvider.notifier);
    final targetId = feed.focusedClipId ?? notifier.resumeClipId(feed);
    var target = 0;
    if (targetId != null) {
      final index = clips.indexWhere((clip) => clip.id == targetId);
      if (index >= 0) target = index;
    }
    _pageIndex = target;
    _anchorClipId = clips.isEmpty ? null : clips[target].id;
    _preloadKey = null;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_controller.hasClients) return;
      final page = _controller.page ?? 0;
      if ((page - target).abs() < 0.01) return;
      _controller.jumpToPage(target);
    });
  }

  /// Keeps the visible clip under the finger when the list itself changes
  /// (a clip was removed, a like re-sorted nothing, a folder was added).
  void _syncAnchor(List<ReelClipItem> clips) {
    if (clips.isEmpty) return;
    final found = _anchorClipId == null
        ? -1
        : clips.indexWhere((clip) => clip.id == _anchorClipId);
    final target = found >= 0 ? found : _pageIndex.clamp(0, clips.length - 1);
    _pageIndex = target;
    // The clip under the user was removed (deleted or hidden): move the saved
    // position to the clip that slides into its slot, so the next visit to
    // this feed starts there instead of at the first clip.
    if (_anchorClipId != null && found < 0) {
      ref.read(reelsFeedNotifierProvider.notifier).rememberClip(clips[target].id);
    }
    _anchorClipId = clips[target].id;

    if (!_controller.hasClients) return;
    if (_controller.position.isScrollingNotifier.value) return;
    final current = _controller.page;
    if (current == null || (current - target).abs() < 0.05) return;
    _scheduleJump(target);
  }

  void _scheduleJump(int target) {
    if (_jumpScheduled) return;
    _jumpScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _jumpScheduled = false;
      if (!mounted || !_controller.hasClients) return;
      if (_controller.position.isScrollingNotifier.value) return;
      final current = _controller.page;
      if (current != null && (current - target).abs() < 0.05) return;
      _controller.jumpToPage(target);
    });
  }

  /// Warms the players of the clips next to the one on screen so a swipe
  /// starts playing immediately instead of sitting on a dark frame.
  ///
  /// The warm-up waits until the feed has settled. Opening two decoders in the
  /// middle of a swipe is what made the feed feel heavy on phones that only
  /// expose a few hardware decoders.
  void _schedulePreload(List<ReelClipItem> clips, int index) {
    if (clips.isEmpty) return;
    final key = '${clips[index].id}:$index:${clips.length}';
    if (_preloadKey == key) return;
    _preloadKey = key;
    _preloadTimer?.cancel();
    _preloadTimer = Timer(const Duration(milliseconds: 320), () {
      if (!mounted || !_controller.hasClients) return;
      if (_controller.position.isScrollingNotifier.value) return;
      for (final offset in const [1, -1]) {
        final target = index + offset;
        if (target < 0 || target >= clips.length) continue;
        final clip = clips[target];
        VideoPreloadCache.instance.preload(clip.video, muted: clip.isMuted);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final clips = ref.watch(reelsClipsProvider);
    final feed = ref.watch(reelsFeedNotifierProvider);
    final prefs = ref.watch(libraryPrefsProvider);
    final tabActive = ref.watch(appNavTabProvider) == AppNavTab.reels;

    final folderFilterKey = prefs.feedFolderIds?.join(',') ?? 'all';
    final feedKey =
        '${feed.folderId}|${feed.collection?.name ?? '-'}|'
        '${feed.sortMode}|${feed.shuffleSeed}|$folderFilterKey|'
        '${feed.focusedClipId ?? '-'}';
    if (_feedKey != feedKey) {
      _feedKey = feedKey;
      _startFeedAt(feed, clips);
    }

    if (clips.isEmpty) {
      final inFolder = feed.folderId != null || feed.collection != null;
      return Stack(
        children: [
          Positioned.fill(
            child: Padding(
              padding: const EdgeInsets.all(ReelVaultTokens.section),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    inFolder
                        ? MaterialSymbols.folderOff
                        : MaterialSymbols.movie,
                    size: 44,
                    color: tokens.onSurfaceVariant,
                  ),
                  const SizedBox(height: ReelVaultTokens.gutterMd),
                  Text(
                    inFolder
                        ? 'No videos in this selection'
                        : 'No videos found',
                    style: ReelVaultTypography.titleLg,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: ReelVaultTokens.gutterXs),
                  Text(
                    inFolder
                        ? 'Pick another folder or play your whole library.'
                        : 'Record a video and it will show up here automatically.',
                    style: ReelVaultTypography.bodyMd.copyWith(
                      color: tokens.onSurfaceVariant,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  if (inFolder) ...[
                    const SizedBox(height: ReelVaultTokens.gutterLg),
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => ref
                          .read(reelsFeedNotifierProvider.notifier)
                          .showAllVideos(),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: ReelVaultTokens.gutterLg,
                          vertical: ReelVaultTokens.gutterSm,
                        ),
                        decoration: BoxDecoration(
                          color: tokens.accent,
                          borderRadius: BorderRadius.circular(
                            ReelVaultTokens.radiusFull,
                          ),
                        ),
                        child: Text(
                          'Play All Videos',
                          style: ReelVaultTypography.labelLg.copyWith(
                            color: tokens.onAccent,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const Positioned(top: 0, left: 0, right: 0, child: ReelsTopHeader()),
        ],
      );
    }

    _syncAnchor(clips);

    final pageIndex = _pageIndex.clamp(0, clips.length - 1);
    _schedulePreload(clips, pageIndex);

    return Stack(
      children: [
        PageView.builder(
          controller: _controller,
          scrollDirection: Axis.vertical,
          // Adjacent pages are not built during a swipe: each one is a full
          // player screen, and building them mid-drag was the other half of
          // the heavy scroll. The preload cache still warms their players.
          allowImplicitScrolling: false,
          physics: const ReelsSnapScrollPhysics(),
          itemCount: clips.length,
          onPageChanged: (index) {
            if (index < 0 || index >= clips.length) return;
            setState(() {
              _pageIndex = index;
              _anchorClipId = clips[index].id;
            });
            ref
                .read(reelsFeedNotifierProvider.notifier)
                .rememberClip(clips[index].id);
          },
          itemBuilder: (context, index) {
            final clip = clips[index];
            return ReelsClipPage(
              // Keying the page by the clip id keeps a page's controller with
              // its own clip when the list around it changes, instead of
              // letting a recycled page show the wrong video.
              key: ValueKey<String>(clip.id),
              clip: clip,
              isActive: tabActive && _routeVisible && index == pageIndex,
            );
          },
        ),
        const Positioned(top: 0, left: 0, right: 0, child: ReelsTopHeader()),
      ],
    );
  }
}

/// Snaps to the next reel with a stiff spring so the feed settles almost as
/// soon as the finger leaves the screen instead of drifting to a slow stop.
class ReelsSnapScrollPhysics extends PageScrollPhysics {
  const ReelsSnapScrollPhysics({super.parent});

  @override
  ReelsSnapScrollPhysics applyTo(ScrollPhysics? ancestor) {
    return ReelsSnapScrollPhysics(parent: buildParent(ancestor));
  }

  @override
  Simulation? createBallisticSimulation(
    ScrollMetrics position,
    double velocity,
  ) {
    if (!position.hasContentDimensions || position.viewportDimension <= 0) {
      return super.createBallisticSimulation(position, velocity);
    }

    final page = position.pixels / position.viewportDimension;
    // A real flick always advances exactly one clip, even when the finger only
    // travelled a few pixels. This is what makes the feed feel instant.
    double targetPage;
    if (velocity.abs() > 80) {
      final nearest = velocity > 0 ? page.ceilToDouble() : page.floorToDouble();
      targetPage = nearest == page ? page + (velocity > 0 ? 1 : -1) : nearest;
    } else {
      targetPage = page.roundToDouble();
    }
    final target = (targetPage * position.viewportDimension)
        .clamp(position.minScrollExtent, position.maxScrollExtent)
        .toDouble();

    if ((target - position.pixels).abs() < 0.5 && velocity.abs() < 40) {
      return null;
    }

    // A very stiff, light spring: the next clip drops into place almost the
    // moment the finger leaves the screen instead of gliding to it. The loose
    // velocity clamp keeps a hard flick from being damped down to a crawl.
    return ScrollSpringSimulation(
      SpringDescription.withDampingRatio(
        mass: 0.08,
        stiffness: 4200,
        ratio: 1.0,
      ),
      position.pixels,
      target,
      velocity.clamp(-24000.0, 24000.0),
      tolerance: const Tolerance(distance: 0.05, velocity: 6),
    );
  }
}
