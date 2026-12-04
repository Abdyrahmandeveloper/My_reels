import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:my_reels/core/icons/material_symbols.dart';
import 'package:my_reels/features/library/presentation/widgets/media_thumbnail.dart';
import 'package:my_reels/features/reels_feed/presentation/open_video_as_reel.dart';
import 'package:my_reels/features/search/domain/search_models.dart';
import 'package:my_reels/features/search/presentation/search_notifier.dart';
import 'package:my_reels/theme/reel_vault_tokens.dart';

class ExploreVideoGrid extends ConsumerWidget {
  const ExploreVideoGrid({super.key});

  static const double _gap = ReelVaultTokens.gutterXs;
  static const double _baseRowHeight = 126;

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

    return LayoutBuilder(
      builder: (context, constraints) {
        final colWidth = (constraints.maxWidth - (_gap * 2)) / 3;
        final totalHeight =
            (totalRows * _baseRowHeight) + ((totalRows - 1) * _gap);

        return SizedBox(
          width: constraints.maxWidth,
          height: totalHeight,
          child: Stack(
            children: [
              for (final placed in placedTiles)
                Positioned(
                  key: ValueKey(placed.tile.id),
                  left: placed.column * (colWidth + _gap),
                  top: placed.row * (_baseRowHeight + _gap),
                  width: colWidth,
                  height:
                      (placed.rowSpan * _baseRowHeight) +
                      ((placed.rowSpan - 1) * _gap),
                  child: _ExploreVideoTileCard(tile: placed.tile),
                ),
            ],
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
        onTap: () => openVideoAsReel(ref, videoId: tile.id, folderId: 'all'),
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
                  tile.isTallReel ? MaterialSymbols.movie : MaterialSymbols.playArrow,
                  size: 18,
                  color: tokens.onSurface,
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
    );
  }
}
