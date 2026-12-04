import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:my_reels/core/icons/material_symbols.dart';
import 'package:my_reels/features/reels_feed/presentation/reels_feed_notifier.dart';
import 'package:my_reels/features/reels_feed/presentation/widgets/reels_clip_page.dart';
import 'package:my_reels/features/reels_feed/presentation/widgets/reels_top_header.dart';
import 'package:my_reels/theme/reel_vault_tokens.dart';

class ReelsFeedScreen extends ConsumerStatefulWidget {
  const ReelsFeedScreen({super.key});

  @override
  ConsumerState<ReelsFeedScreen> createState() => _ReelsFeedScreenState();
}

class _ReelsFeedScreenState extends ConsumerState<ReelsFeedScreen> {
  final PageController _controller = PageController();
  int _currentIndex = 0;
  String? _handledFocusId;
  String? _feedKey;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _jumpTo(int index) {
    if (!_controller.hasClients) return;
    _controller.jumpToPage(index);
    if (mounted) setState(() => _currentIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final clips = ref.watch(reelsClipsProvider);
    final feed = ref.watch(reelsFeedNotifierProvider);
    final focusedClipId = feed.focusedClipId;

    final feedKey = '${feed.folderId}|${feed.sortMode}|${feed.shuffleSeed}';
    if (_feedKey != feedKey) {
      _feedKey = feedKey;
      _currentIndex = 0;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !_controller.hasClients) return;
        _controller.jumpToPage(0);
      });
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
      final inFolder = feed.folderId != null;
      return Stack(
        children: [
          Positioned.fill(
            child: Padding(
              padding: const EdgeInsets.all(ReelVaultTokens.section),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    inFolder ? MaterialSymbols.folderOff : MaterialSymbols.movie,
                    size: 44,
                    color: tokens.onSurfaceVariant,
                  ),
                  const SizedBox(height: ReelVaultTokens.gutterMd),
                  Text(
                    inFolder ? 'No videos in this folder' : 'No videos found',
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
                      onTap: () =>
                          ref.read(reelsFeedNotifierProvider.notifier).showAllVideos(),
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

    return Stack(
      children: [
        PageView.builder(
          controller: _controller,
          scrollDirection: Axis.vertical,
          itemCount: clips.length,
          onPageChanged: (index) => setState(() => _currentIndex = index),
          itemBuilder: (context, index) => ReelsClipPage(
            index: index,
            isActive: index == pageIndex,
          ),
        ),
        const Positioned(top: 0, left: 0, right: 0, child: ReelsTopHeader()),
      ],
    );
  }
}
