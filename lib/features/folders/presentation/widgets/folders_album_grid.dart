import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:my_reels/core/icons/material_symbols.dart';
import 'package:my_reels/features/folders/domain/folders_models.dart';
import 'package:my_reels/features/folders/presentation/folder_profile_screen.dart';
import 'package:my_reels/features/folders/presentation/folders_notifier.dart';
import 'package:my_reels/features/library/presentation/widgets/media_thumbnail.dart';
import 'package:my_reels/features/reels_feed/presentation/reels_feed_notifier.dart';
import 'package:my_reels/theme/reel_vault_tokens.dart';

class FoldersAlbumGrid extends ConsumerWidget {
  const FoldersAlbumGrid({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(foldersNotifierProvider);
    final folders = state.folders;

    if (folders.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(ReelVaultTokens.section),
        child: Center(
          child: Text(
            'No video folders found yet.',
            style: ReelVaultTypography.bodyMd.copyWith(
              color: context.tokens.onSurfaceVariant,
            ),
          ),
        ),
      );
    }

    if (!state.gridView) {
      return ListView.separated(
        padding: const EdgeInsets.fromLTRB(
          ReelVaultTokens.gutterLg,
          0,
          ReelVaultTokens.gutterLg,
          ReelVaultTokens.gutterXl,
        ),
        itemCount: folders.length,
        separatorBuilder: (_, _) =>
            const SizedBox(height: ReelVaultTokens.gutterSm),
        itemBuilder: (context, index) =>
            _FolderListTile(folder: folders[index]),
      );
    }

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
                itemCount: folders.length,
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
    final folders = ref.watch(foldersNotifierProvider.select((s) => s.folders));
    if (folders.isEmpty) return const SizedBox.shrink();
    final folder = folders[index < folders.length ? index : folders.length - 1];
    final activeFolderId = ref.watch(
      reelsFeedNotifierProvider.select((state) => state.folderId),
    );
    final isActive = activeFolderId == folder.id;

    return Semantics(
      button: true,
      label: '${folder.name} folder',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => FolderProfileScreen.open(context, folder),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            AspectRatio(
              aspectRatio: 1,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: tokens.surfaceContainer,
                  borderRadius: BorderRadius.circular(ReelVaultTokens.radiusLg),
                  border: Border.all(
                    color: isActive
                        ? tokens.accent.withValues(alpha: 0.7)
                        : tokens.outlineVariant.withValues(alpha: 0.5),
                    width: 1,
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(1),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(
                      ReelVaultTokens.radiusLg - 1,
                    ),
                    child: _FolderCoverStack(
                      folder: folder,
                      isActive: isActive,
                    ),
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

/// Compact album row used by the list layout of the folders tab.
class _FolderListTile extends ConsumerWidget {
  const _FolderListTile({required this.folder});

  final FolderAlbum folder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final activeFolderId = ref.watch(
      reelsFeedNotifierProvider.select((state) => state.folderId),
    );
    final isActive = activeFolderId == folder.id;

    return Semantics(
      button: true,
      label: '${folder.name} folder',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => FolderProfileScreen.open(context, folder),
        child: Container(
          padding: const EdgeInsets.all(ReelVaultTokens.gutterSm),
          decoration: BoxDecoration(
            color: tokens.surfaceContainer,
            borderRadius: BorderRadius.circular(ReelVaultTokens.radiusLg),
            border: Border.all(
              color: isActive
                  ? tokens.accent.withValues(alpha: 0.7)
                  : tokens.outlineVariant.withValues(alpha: 0.5),
            ),
          ),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(ReelVaultTokens.radiusMd),
                child: SizedBox(
                  width: 64,
                  height: 64,
                  child: MediaThumbnail(image: folder.cover, decodeSize: 256),
                ),
              ),
              const SizedBox(width: ReelVaultTokens.gutterMd),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      folder.name,
                      style: ReelVaultTypography.titleMd,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      folder.statsLabel,
                      style: ReelVaultTypography.monoSm.copyWith(
                        color: tokens.onSurfaceVariant,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (isActive) ...[
                      const SizedBox(height: 2),
                      Text(
                        'Active in Reels',
                        style: ReelVaultTypography.labelSm.copyWith(
                          color: tokens.accent,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: ReelVaultTokens.gutterSm),
              Icon(
                MaterialSymbols.playArrow,
                size: 22,
                color: tokens.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FolderCoverStack extends StatelessWidget {
  const _FolderCoverStack({required this.folder, required this.isActive});

  final FolderAlbum folder;
  final bool isActive;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return Stack(
      fit: StackFit.expand,
      children: [
        MediaThumbnail(image: folder.cover, decodeSize: 512),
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
        if (isActive)
          Positioned(
            top: ReelVaultTokens.gutterSm,
            left: ReelVaultTokens.gutterSm,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: tokens.accent,
                borderRadius: BorderRadius.circular(ReelVaultTokens.radiusFull),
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
