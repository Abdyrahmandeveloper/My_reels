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
  int _currentIndex = 0;
  String? _handledFocusId;
  String? _feedKey;
  String? _preloadKey;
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
    _controller.dispose();
    super.dispose();
  }

  void _jumpTo(int index) {
    if (!_controller.hasClients) return;
    _controller.jumpToPage(index);
    if (mounted) setState(() => _currentIndex = index);
  }

  /// A new folder selection or collection starts a fresh feed at the first
  /// clip without tearing down the live video controllers.
  void _resetFeed() {
    _currentIndex = 0;
    _preloadKey = null;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_controller.hasClients) return;
      _controller.jumpToPage(0);
    });
  }

  /// Warms the players of the following clips (and the previous one) so a
  /// swipe starts playing immediately instead of sitting on a dark frame.
  void _schedulePreload(List<ReelClipItem> clips, int index) {
    if (clips.isEmpty) return;
    final key = '${clips[index].id}:$index:${clips.length}';
    if (_preloadKey == key) return;
    _preloadKey = key;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      for (final offset in const [1, 2, -1]) {
        final target = index + offset;
        if (target < 0 || target >= clips.length) continue;
        VideoPreloadCache.instance.preload(
          clips[target].video,
          muted: clips[target].isMuted,
        );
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
    final focusedClipId = feed.focusedClipId;

    final folderFilterKey = prefs.feedFolderIds?.join(',') ?? 'all';
    final feedKey =
        '${feed.folderId}|${feed.collection?.name ?? '-'}|'
        '${feed.sortMode}|${feed.shuffleSeed}|$folderFilterKey';
    if (_feedKey != feedKey) {
      _feedKey = feedKey;
      _resetFeed();
    }

    if (focusedClipId == null) {
      _handledFocusId = null;
    } else if (focusedClipId != _handledFocusId) {
      _handledFocusId = focusedClipId;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final current = ref.read(reelsClipsProvider);
        final index = current.indexWhere((clip) => clip.id == focusedClipId);
        if (index >= 0 && _controller.hasClients) _jumpTo(index);
        ref.read(reelsFeedNotifierProvider.notifier).clearFocusedClip();
      });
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

    final pageIndex = _currentIndex.clamp(0, clips.length - 1);
    _schedulePreload(clips, pageIndex);

    return Stack(
      children: [
        PageView.builder(
          controller: _controller,
          scrollDirection: Axis.vertical,
          allowImplicitScrolling: true,
          physics: const ReelsSnapScrollPhysics(),
          itemCount: clips.length,
          onPageChanged: (index) => setState(() => _currentIndex = index),
          itemBuilder: (context, index) => ReelsClipPage(
            clip: clips[index],
            isActive: tabActive && _routeVisible && index == pageIndex,
          ),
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
    if (velocity.abs() > 120) {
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

    return ScrollSpringSimulation(
      SpringDescription.withDampingRatio(
        mass: 0.18,
        stiffness: 1400,
        ratio: 1.0,
      ),
      position.pixels,
      target,
      velocity.clamp(-12000.0, 12000.0),
      tolerance: const Tolerance(distance: 0.25, velocity: 12),
    );
  }
}
