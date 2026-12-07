import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:my_reels/core/icons/material_symbols.dart';
import 'package:my_reels/features/library/presentation/widgets/media_thumbnail.dart';
import 'package:my_reels/features/reels_feed/presentation/open_video_as_reel.dart';
import 'package:my_reels/features/search/domain/search_models.dart';
import 'package:my_reels/features/search/presentation/recent_searches_notifier.dart';
import 'package:my_reels/features/search/presentation/search_notifier.dart';
import 'package:my_reels/theme/reel_vault_tokens.dart';

class ExploreVideoGrid extends ConsumerWidget {
  const ExploreVideoGrid({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final placedTiles = ref.watch(
      searchNotifierProvider.select((s) => s.placedTiles),
    );
    final totalRows = ref.watch(
      searchNotifierProvider.select((s) => s.totalRows),
    );

    if (placedTiles.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: ReelVaultTokens.gutterLg,
          vertical: ReelVaultTokens.section,
        ),
        child: Center(
          child: Text(
            'No matching clips found',
            style: ReelVaultTypography.bodyMd.copyWith(
              color: tokens.onSurfaceVariant,
            ),
          ),
        ),
      );
    }

    // The notifier already places every clip on a 3-column mosaic: square-ish
    // cells for landscape clips, two rows tall for portrait reels. Render that
    // placement instead of squeezing everything into identical 3:4 boxes.
    return LayoutBuilder(
      builder: (context, constraints) {
        const gap = ReelVaultTokens.gutterXs;
        final contentWidth =
            constraints.maxWidth - ReelVaultTokens.gutterLg * 2;
        final cell = (contentWidth - gap * 2) / 3;
        final height = totalRows * cell + (totalRows - 1) * gap;

        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            ReelVaultTokens.gutterLg,
            0,
            ReelVaultTokens.gutterLg,
            ReelVaultTokens.section,
          ),
          child: SizedBox(
            height: height,
            child: Stack(
              children: [
                for (final placed in placedTiles)
                  Positioned(
                    left: placed.column * (cell + gap),
                    top: placed.row * (cell + gap),
                    width: cell,
                    height: placed.rowSpan * cell + (placed.rowSpan - 1) * gap,
                    child: _ExploreVideoTileCard(tile: placed.tile),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _ExploreVideoTileCard extends ConsumerWidget {
  const _ExploreVideoTileCard({required this.tile});

  final ExploreVideoTile tile;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final double scrimHeight = tile.isTallReel ? 64 : 48;

    return Semantics(
      button: true,
      excludeSemantics: true,
      label: tile.title,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          final query = ref.read(searchNotifierProvider).query.trim();
          if (query.length >= 2) {
            ref.read(recentSearchesProvider.notifier).record(query);
          }
          openVideoAsReel(ref, videoId: tile.id, folderId: 'all');
        },
        child: ClipRRect(
          borderRadius: BorderRadius.circular(ReelVaultTokens.radiusSm),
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
                  height: scrimHeight,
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
                  child: Icon(
                    tile.isTallReel
                        ? MaterialSymbols.movie
                        : MaterialSymbols.playArrow,
                    size: 18,
                    color: tokens.onSurface,
                    shadows: const [
                      Shadow(color: Color(0xCC000000), blurRadius: 6),
                    ],
                  ),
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
      ),
    );
  }
}
