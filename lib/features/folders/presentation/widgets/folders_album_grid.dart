import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:my_reels/core/icons/material_symbols.dart';
import 'package:my_reels/features/folders/domain/folders_models.dart';
import 'package:my_reels/features/folders/presentation/folders_notifier.dart';
import 'package:my_reels/theme/reel_vault_tokens.dart';

class FoldersAlbumGrid extends ConsumerWidget {
  const FoldersAlbumGrid({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final folderCount =
        ref.watch(foldersNotifierProvider.select((s) => s.folders.length));

    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(
            ReelVaultTokens.gutterLg,
            0,
            ReelVaultTokens.gutterLg,
            ReelVaultTokens.gutterXl,
          ),
          sliver: SliverLayoutBuilder(
            builder: (context, constraints) {
              const spacing = ReelVaultTokens.gutterMd;
              final tileWidth = (constraints.crossAxisExtent - spacing) / 2;
              // Square cover + 8px gap + 20px title + 4px gap + 16px stats + 2px slack
              final tileHeight = tileWidth + 50;

              return SliverGrid.builder(
                itemCount: folderCount,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: spacing,
                  mainAxisSpacing: spacing,
                  mainAxisExtent: tileHeight,
                ),
                itemBuilder: (context, index) => _FolderAlbumCard(index: index),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _FolderAlbumCard extends ConsumerWidget {
  const _FolderAlbumCard({required this.index});

  final int index;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final folder =
        ref.watch(foldersNotifierProvider.select((s) => s.folders[index]));

    return Semantics(
      button: true,
      label: '${folder.name} folder',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => ref
            .read(foldersNotifierProvider.notifier)
            .selectActiveFolder(folder.id),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            AspectRatio(
              aspectRatio: 1,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: tokens.surfaceContainer,
                  borderRadius:
                      BorderRadius.circular(ReelVaultTokens.radiusLg),
                  border: Border.all(
                    color: folder.isActive
                        ? tokens.accent.withValues(alpha: 0.7)
                        : tokens.outlineVariant.withValues(alpha: 0.5),
                    width: 1,
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(1),
                  child: ClipRRect(
                    borderRadius:
                        BorderRadius.circular(ReelVaultTokens.radiusLg - 1),
                    child: _FolderCoverStack(folder: folder),
                  ),
                ),
              ),
            ),
            const SizedBox(height: ReelVaultTokens.gutterSm),
            Text(
              folder.name,
              style: ReelVaultTypography.titleMd,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: ReelVaultTokens.gutterXs),
            Text(
              folder.statsLabel,
              style: ReelVaultTypography.monoSm.copyWith(
                color: tokens.onSurfaceVariant,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}

class _FolderCoverStack extends StatelessWidget {
  const _FolderCoverStack({required this.folder});

  final FolderAlbum folder;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return Stack(
      fit: StackFit.expand,
      children: [
        Image.asset(
          folder.coverAsset,
          fit: BoxFit.cover,
          cacheWidth: 512,
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          height: 64,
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
        if (folder.isActive)
          Positioned(
            top: ReelVaultTokens.gutterSm,
            left: ReelVaultTokens.gutterSm,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: tokens.accent,
                borderRadius:
                    BorderRadius.circular(ReelVaultTokens.radiusFull),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: ReelVaultTokens.gutterSm,
                  vertical: ReelVaultTokens.gutterXs,
                ),
                child: Text(
                  'Active',
                  style: ReelVaultTypography.labelSm.copyWith(
                    color: tokens.onAccent,
                  ),
                ),
              ),
            ),
          )
        else if (folder.isLikedCollection)
          Positioned(
            top: ReelVaultTokens.gutterSm,
            left: ReelVaultTokens.gutterSm,
            child: RepaintBoundary(
              child: ClipOval(
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                  child: SizedBox(
                    width: 28,
                    height: 28,
                    child: ColoredBox(
                      color: tokens.frostedSurface,
                      child: Center(
                        child: Icon(
                          MaterialSymbols.favoriteFilled,
                          size: 16,
                          color: tokens.error,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        Positioned(
          bottom: ReelVaultTokens.gutterSm,
          right: ReelVaultTokens.gutterSm,
          child: RepaintBoundary(
            child: ClipOval(
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                child: SizedBox(
                  width: 32,
                  height: 32,
                  child: ColoredBox(
                    color: tokens.frostedSurface,
                    child: Center(
                      child: Icon(
                        MaterialSymbols.playArrow,
                        size: 18,
                        color: tokens.onSurface,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
