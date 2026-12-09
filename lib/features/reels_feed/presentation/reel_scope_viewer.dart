import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:my_reels/core/icons/material_symbols.dart';
import 'package:my_reels/features/library/domain/gallery_models.dart';
import 'package:my_reels/features/library/presentation/interactions_notifier.dart';
import 'package:my_reels/features/library/presentation/library_notifier.dart';
import 'package:my_reels/features/reels_feed/domain/reels_feed_models.dart';
import 'package:my_reels/features/reels_feed/presentation/reels_feed_notifier.dart';
import 'package:my_reels/features/reels_feed/presentation/reels_feed_screen.dart';
import 'package:my_reels/features/reels_feed/presentation/widgets/reels_clip_page.dart';
import 'package:my_reels/features/settings/presentation/settings_notifier.dart';
import 'package:my_reels/theme/reel_vault_tokens.dart';

/// A reel feed built from an explicit list of clips, opened on top of the
/// screen that asked for it.
///
/// This is what the Saved tab uses: tapping a saved clip plays the saved clips
/// full screen, one swipe at a time, but the Saved tab stays underneath — so
/// closing the viewer drops the user back on their saved grid instead of
/// dumping them in the main Reels feed with a different set of videos.
///
/// The clip the user tapped is always the first page, so swiping up stops at
/// the top and swiping down walks the same order that was on screen.
class ReelScopeViewer extends ConsumerStatefulWidget {
  const ReelScopeViewer({
    super.key,
    required this.ids,
    required this.title,
    this.startId,
    this.scope = 'saved',
  });

  /// Video ids in display order, captured when the viewer was opened.
  final List<String> ids;
  final String title;
  final String? startId;

  /// Folder scope used for the clip metadata (folder name, avatar).
  final String scope;

  static Future<void> open(
    BuildContext context, {
    required List<String> ids,
    required String title,
    String? startId,
    String scope = 'saved',
  }) {
    if (ids.isEmpty) return Future<void>.value();
    return Navigator.of(context, rootNavigator: true).push<void>(
      PageRouteBuilder<void>(
        opaque: true,
        barrierColor: Colors.black,
        transitionDuration: const Duration(milliseconds: 220),
        reverseTransitionDuration: const Duration(milliseconds: 160),
        pageBuilder: (context, animation, secondaryAnimation) =>
            ReelScopeViewer(
              ids: ids,
              title: title,
              startId: startId,
              scope: scope,
            ),
        transitionsBuilder: (context, animation, secondaryAnimation, child) =>
            FadeTransition(opacity: animation, child: child),
      ),
    );
  }

  @override
  ConsumerState<ReelScopeViewer> createState() => _ReelScopeViewerState();
}

class _ReelScopeViewerState extends ConsumerState<ReelScopeViewer> {
  final PageController _controller = PageController();
  late List<String> _ids;
  String? _anchorId;
  int _pageIndex = 0;
  bool _jumpScheduled = false;

  @override
  void initState() {
    super.initState();
    _ids = _rotateTo(widget.startId);
    _anchorId = _ids.firstOrNull;
  }

  List<String> _rotateTo(String? startId) {
    if (startId == null) return List<String>.of(widget.ids);
    final index = widget.ids.indexOf(startId);
    if (index <= 0) return List<String>.of(widget.ids);
    return [
      ...widget.ids.sublist(index),
      ...widget.ids.sublist(0, index),
    ];
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _syncAnchor(List<ReelClipItem> clips) {
    if (clips.isEmpty) return;
    final found = _anchorId == null
        ? -1
        : clips.indexWhere((clip) => clip.id == _anchorId);
    final target = found >= 0 ? found : _pageIndex.clamp(0, clips.length - 1);
    _pageIndex = target;
    _anchorId = clips[target].id;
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

  List<ReelClipItem> _clips(
    GalleryLibrary? library,
    InteractionsState interactions,
  ) {
    if (library == null) return const [];
    final byId = <String, GalleryVideo>{
      for (final video in library.videos) video.id: video,
    };
    return [
      for (final id in _ids)
        if (byId[id] != null && !interactions.isHidden(id))
          buildReelClip(
            byId[id]!,
            library,
            interactions,
            scope: widget.scope,
          ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final library = ref.watch(libraryProvider.select((s) => s.library));
    final interactions = ref.watch(interactionsProvider);
    final clips = _clips(library, interactions);

    if (clips.isEmpty) {
      return Scaffold(
        backgroundColor: tokens.surface,
        body: SafeArea(
          child: Stack(
            children: [
              Center(
                child: Padding(
                  padding: const EdgeInsets.all(ReelVaultTokens.section),
                  child: Text(
                    'No clips left in ${widget.title}.',
                    textAlign: TextAlign.center,
                    style: ReelVaultTypography.titleMd,
                  ),
                ),
              ),
              Positioned(
                top: ReelVaultTokens.gutterSm,
                left: ReelVaultTokens.gutterSm,
                child: _ViewerButton(
                  icon: MaterialSymbols.arrowBack,
                  label: 'Close saved reels',
                  onTap: () => Navigator.of(context).maybePop(),
                ),
              ),
            ],
          ),
        ),
      );
    }

    _syncAnchor(clips);
    final pageIndex = _pageIndex.clamp(0, clips.length - 1);

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          PageView.builder(
            controller: _controller,
            scrollDirection: Axis.vertical,
            physics: ReelsSnapScrollPhysics(
              speedScale: ref.watch(
                settingsNotifierProvider.select((s) => s.snapSpeed),
              ),
            ),
            itemCount: clips.length,
            onPageChanged: (index) {
              if (index < 0 || index >= clips.length) return;
              setState(() {
                _pageIndex = index;
                _anchorId = clips[index].id;
              });
            },
            itemBuilder: (context, index) {
              final clip = clips[index];
              return ReelsClipPage(
                key: ValueKey<String>(clip.id),
                clip: clip,
                isActive: index == pageIndex,
              );
            },
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  ReelVaultTokens.gutterMd,
                  ReelVaultTokens.gutterSm,
                  ReelVaultTokens.gutterMd,
                  0,
                ),
                child: Row(
                  children: [
                    _ViewerButton(
                      icon: MaterialSymbols.arrowBack,
                      label: 'Close saved reels',
                      onTap: () => Navigator.of(context).maybePop(),
                    ),
                    const SizedBox(width: ReelVaultTokens.gutterSm),
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: ReelVaultTokens.gutterMd,
                          vertical: ReelVaultTokens.gutterXs,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.42),
                          borderRadius: BorderRadius.circular(
                            ReelVaultTokens.radiusFull,
                          ),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.14),
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              MaterialSymbols.bookmarkFilled,
                              size: 15,
                              color: tokens.accent,
                            ),
                            const SizedBox(width: ReelVaultTokens.gutterXs),
                            Expanded(
                              child: Text(
                                widget.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: ReelVaultTypography.labelMd.copyWith(
                                  color: Colors.white,
                                ),
                              ),
                            ),
                            Text(
                              '${pageIndex + 1}/${clips.length}',
                              style: ReelVaultTypography.monoSm.copyWith(
                                color: Colors.white70,
                              ),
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
        ],
      ),
    );
  }
}

class _ViewerButton extends StatelessWidget {
  const _ViewerButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.black.withValues(alpha: 0.42),
            border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
          ),
          child: Icon(icon, size: 20, color: Colors.white),
        ),
      ),
    );
  }
}
