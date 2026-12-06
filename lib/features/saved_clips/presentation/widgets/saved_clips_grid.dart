import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:my_reels/core/icons/material_symbols.dart';
import 'package:my_reels/features/library/presentation/widgets/media_thumbnail.dart';
import 'package:my_reels/features/reels_feed/presentation/reel_scope_viewer.dart';
import 'package:my_reels/features/saved_clips/domain/saved_clips_models.dart';
import 'package:my_reels/features/saved_clips/presentation/saved_clips_notifier.dart';
import 'package:my_reels/theme/reel_vault_tokens.dart';

class SavedClipsGrid extends ConsumerWidget {
  const SavedClipsGrid({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final tiles = ref.watch(
      savedClipsNotifierProvider.select((s) => s.visibleTiles),
    );
    final selectedFilter = ref.watch(
      savedClipsNotifierProvider.select((s) => s.selectedFilter),
    );

    if (tiles.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(ReelVaultTokens.section),
        child: Center(
          child: Text(
            'Like or bookmark clips and they will appear here.',
            textAlign: TextAlign.center,
            style: ReelVaultTypography.bodyMd.copyWith(
              color: tokens.onSurfaceVariant,
            ),
          ),
        ),
      );
    }

    // The whole visible scope travels with the viewer, so swiping inside a
    // saved clip walks only the saved clips — never the main library feed.
    final ids = [for (final tile in tiles) tile.id];

    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.only(bottom: ReelVaultTokens.gutterSm),
          sliver: SliverGrid.builder(
            itemCount: tiles.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              crossAxisSpacing: ReelVaultTokens.gutterXs,
              mainAxisSpacing: ReelVaultTokens.gutterXs,
              childAspectRatio: 9 / 16,
            ),
            itemBuilder: (context, index) => _SavedClipGridTile(
              tile: tiles[index],
              ids: ids,
              title: selectedFilter.label,
              scope: selectedFilter.reelsScope,
            ),
          ),
        ),
      ],
    );
  }
}

class _SavedClipGridTile extends ConsumerWidget {
  const _SavedClipGridTile({
    required this.tile,
    required this.ids,
    required this.title,
    required this.scope,
  });

  final SavedClipTile tile;
  final List<String> ids;
  final String title;
  final String scope;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final IconData badgeIcon = switch (tile.badgeKind) {
      SavedBadgeKind.bookmark => MaterialSymbols.bookmarkFilled,
      SavedBadgeKind.favorite => MaterialSymbols.favoriteFilled,
    };
    final Color badgeColor = switch (tile.badgeKind) {
      SavedBadgeKind.bookmark => tokens.onSurface,
      SavedBadgeKind.favorite => tokens.error,
    };

    return Semantics(
      button: true,
      excludeSemantics: true,
      label: tile.title,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => ReelScopeViewer.open(
          context,
          ids: ids,
          title: title,
          startId: tile.id,
          scope: scope,
        ),
        child: ColoredBox(
          color: tokens.surfaceContainer,
          child: Stack(
            fit: StackFit.expand,
            children: [
              MediaThumbnail(image: tile.thumbnail, decodeSize: 430),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: 56,
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.bottomCenter,
                        end: Alignment.topCenter,
                        colors: [
                          tokens.surface.withValues(alpha: 0.9),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                top: ReelVaultTokens.gutterXs,
                right: ReelVaultTokens.gutterXs,
                child: Icon(badgeIcon, size: 16, color: badgeColor),
              ),
              Positioned(
                bottom: ReelVaultTokens.gutterXs,
                left: ReelVaultTokens.gutterXs,
                child: Text(
                  tile.durationLabel,
                  style: ReelVaultTypography.monoSm,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
