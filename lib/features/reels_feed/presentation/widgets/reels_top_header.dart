import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:my_reels/core/icons/material_symbols.dart';
import 'package:my_reels/core/widgets/my_reels_sheet.dart';
import 'package:my_reels/core/widgets/my_reels_switch.dart';
import 'package:my_reels/features/folders/presentation/folder_cover_notifier.dart';
import 'package:my_reels/features/library/domain/gallery_models.dart';
import 'package:my_reels/features/library/presentation/library_notifier.dart';
import 'package:my_reels/features/library/presentation/library_prefs_notifier.dart';
import 'package:my_reels/features/library/presentation/widgets/media_thumbnail.dart';
import 'package:my_reels/features/reels_feed/domain/reels_feed_models.dart';
import 'package:my_reels/features/reels_feed/presentation/reels_feed_notifier.dart';
import 'package:my_reels/features/search/presentation/search_notifier.dart';
import 'package:my_reels/features/smart_collections/domain/smart_collection.dart';
import 'package:my_reels/theme/reel_vault_tokens.dart';

class ReelsTopHeader extends ConsumerStatefulWidget {
  const ReelsTopHeader({super.key});

  @override
  ConsumerState<ReelsTopHeader> createState() => _ReelsTopHeaderState();
}

class _ReelsTopHeaderState extends ConsumerState<ReelsTopHeader> {
  /// The filter row starts hidden so the clip gets the whole screen. The bar
  /// next to the title reveals it and folds it away again.
  bool _filtersVisible = false;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final clipCount = ref.watch(reelsScopeCountProvider);
    final collection = ref.watch(
      reelsFeedNotifierProvider.select((state) => state.collection),
    );

    return DefaultTextStyle.merge(
      style: const TextStyle(
        shadows: [
          Shadow(color: Color(0xCC000000), blurRadius: 7, offset: Offset(0, 1)),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.only(top: ReelVaultTokens.gutterXl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: ReelVaultTokens.gutterLg,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text(
                            'My Reels',
                            style: ReelVaultTypography.headlineMd,
                          ),
                          const SizedBox(width: ReelVaultTokens.gutterSm),
                          Text(
                            formatCount(clipCount),
                            style: ReelVaultTypography.monoSm.copyWith(
                              color: tokens.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(width: ReelVaultTokens.gutterSm),
                      _FilterToggleButton(
                        expanded: _filtersVisible,
                        onTap: () =>
                            setState(() => _filtersVisible = !_filtersVisible),
                      ),
                    ],
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Semantics(
                        button: true,
                        label: 'Search local videos',
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => openSearch(ref),
                          child: Icon(
                            MaterialSymbols.search,
                            size: 26,
                            color: tokens.onSurface,
                          ),
                        ),
                      ),
                      const SizedBox(width: ReelVaultTokens.gutterLg),
                      Semantics(
                        button: true,
                        label: 'Reshuffle feed',
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => ref
                              .read(reelsFeedNotifierProvider.notifier)
                              .reshuffle(),
                          child: Icon(
                            MaterialSymbols.shuffle,
                            size: 26,
                            color: tokens.onSurface,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            AnimatedSize(
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOutCubic,
              alignment: Alignment.topCenter,
              child: _filtersVisible
                  ? Padding(
                      padding: const EdgeInsets.only(
                        top: ReelVaultTokens.gutterMd,
                      ),
                      child: _ReelsSortPills(collection: collection),
                    )
                  : const SizedBox(width: double.infinity, height: 0),
            ),
          ],
        ),
      ),
    );
  }
}

/// The little bar beside the title that opens and closes the filter row.
class _FilterToggleButton extends StatelessWidget {
  const _FilterToggleButton({required this.expanded, required this.onTap});

  final bool expanded;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return Semantics(
      button: true,
      label: expanded ? 'Hide feed filters' : 'Show feed filters',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          width: 30,
          height: 22,
          decoration: BoxDecoration(
            color: expanded
                ? tokens.onSurface
                : tokens.surfaceContainer.withValues(alpha: 0.7),
            borderRadius: BorderRadius.circular(ReelVaultTokens.radiusFull),
            border: Border.all(color: tokens.onSurface.withValues(alpha: 0.3)),
          ),
          child: AnimatedRotation(
            turns: expanded ? 0.5 : 0,
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOutCubic,
            child: Icon(
              MaterialSymbols.keyboardArrowDown,
              size: 16,
              color: expanded ? tokens.surface : tokens.onSurface,
            ),
          ),
        ),
      ),
    );
  }
}

class _ReelsSortPills extends ConsumerWidget {
  const _ReelsSortPills({this.collection});

  final SmartCollection? collection;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedMode = ref.watch(
      reelsFeedNotifierProvider.select((s) => s.sortMode),
    );

    return SizedBox(
      height: 28,
      child: Row(
        children: [
          const SizedBox(width: ReelVaultTokens.gutterLg),
          if (collection != null) ...[
            _ActiveCollectionChip(collection: collection!),
            const SizedBox(width: ReelVaultTokens.gutterSm),
          ],
          _FeedFoldersChip(onTap: () => showFeedFoldersSheet(context, ref)),
          const SizedBox(width: ReelVaultTokens.gutterSm),
          Expanded(
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: ReelsSortMode.values.length,
              separatorBuilder: (_, _) =>
                  const SizedBox(width: ReelVaultTokens.gutterSm),
              itemBuilder: (context, index) {
                final mode = ReelsSortMode.values[index];
                final isSelected = mode == selectedMode;
                return _ReelsSortPillChip(
                  mode: mode,
                  isSelected: isSelected,
                  onTap: () => ref
                      .read(reelsFeedNotifierProvider.notifier)
                      .selectSortMode(mode),
                );
              },
            ),
          ),
          const SizedBox(width: ReelVaultTokens.gutterLg),
        ],
      ),
    );
  }
}

class _ActiveCollectionChip extends ConsumerWidget {
  const _ActiveCollectionChip({required this.collection});

  final SmartCollection collection;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;

    return Semantics(
      button: true,
      label: 'Clear ${collection.label} collection',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () =>
            ref.read(reelsFeedNotifierProvider.notifier).showAllVideos(),
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: ReelVaultTokens.gutterMd,
            vertical: ReelVaultTokens.gutterXs,
          ),
          decoration: BoxDecoration(
            color: tokens.accent,
            borderRadius: BorderRadius.circular(ReelVaultTokens.radiusFull),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                collection.label,
                style: ReelVaultTypography.labelMd.copyWith(
                  color: tokens.onAccent,
                ),
              ),
              const SizedBox(width: ReelVaultTokens.gutterXs),
              Icon(MaterialSymbols.close, size: 14, color: tokens.onAccent),
            ],
          ),
        ),
      ),
    );
  }
}

class _FeedFoldersChip extends ConsumerWidget {
  const _FeedFoldersChip({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final prefs = ref.watch(libraryPrefsProvider);
    final selected = prefs.feedFolderIds;
    final label = selected == null
        ? 'All folders'
        : selected.isEmpty
        ? 'No folders'
        : '${selected.length} ${selected.length == 1 ? 'folder' : 'folders'}';
    final active = selected != null;

    return Semantics(
      button: true,
      label: 'Choose folders for the feed',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: ReelVaultTokens.gutterMd,
            vertical: ReelVaultTokens.gutterXs,
          ),
          decoration: BoxDecoration(
            color: active ? tokens.accent : tokens.surfaceContainerHigh,
            borderRadius: BorderRadius.circular(ReelVaultTokens.radiusFull),
            border: active
                ? null
                : Border.all(
                    color: tokens.outlineVariant.withValues(alpha: 0.5),
                  ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                MaterialSymbols.folderOpen,
                size: 15,
                color: active ? tokens.onAccent : tokens.onSurface,
              ),
              const SizedBox(width: ReelVaultTokens.gutterXs),
              Text(
                label,
                style: ReelVaultTypography.labelMd.copyWith(
                  color: active ? tokens.onAccent : tokens.onSurface,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Future<void> showFeedFoldersSheet(BuildContext context, WidgetRef ref) {
  return showMyReelsSheet<void>(
    context,
    builder: (sheetContext) => Consumer(
      builder: (context, sheetRef, _) {
        final tokens = context.tokens;
        final library = sheetRef.watch(libraryProvider).library;
        final prefs = sheetRef.watch(libraryPrefsProvider);
        final folders =
            library?.folders
                .where((folder) => !folder.isAll && !folder.isLiked)
                .toList() ??
            const <GalleryFolder>[];
        final covers = library == null
            ? const <String, MediaImage>{}
            : resolvedFolderCovers(
                library,
                sheetRef.watch(folderCoverProvider).coverByFolder,
              );

        void toggleFolder(String folderId) {
          sheetRef
              .read(libraryPrefsProvider.notifier)
              .toggleFeedFolder(folderId);
          final nextPrefs = sheetRef.read(libraryPrefsProvider);
          final scope = sheetRef.read(reelsFeedNotifierProvider).folderId;
          if (scope != null &&
              scope != 'all' &&
              scope != 'liked' &&
              scope != 'saved' &&
              scope != 'bookmarked' &&
              !nextPrefs.isInFeed(scope)) {
            sheetRef.read(reelsFeedNotifierProvider.notifier).showAllVideos();
          }
        }

        return MyReelsSheet(
          children: [
            const MyReelsSheetGrabber(),
            MyReelsSheetHeader(
              title: 'Feed folders',
              subtitle: 'Only clips from the folders you pick will play',
              onClose: () => Navigator.of(sheetContext).maybePop(),
            ),
            _AllFoldersRow(
              selected: prefs.feedFolderIds == null,
              onTap: () => sheetRef
                  .read(libraryPrefsProvider.notifier)
                  .showAllFeedFolders(),
            ),
            for (final folder in folders)
              _FeedFolderRow(
                title: folder.name,
                subtitle: formatClipCount(folder.videoCount),
                cover: covers[folder.id] ?? folder.cover?.thumbnail,
                selected: prefs.isInFeed(folder.id),
                onTap: () => toggleFolder(folder.id),
              ),
            if (folders.isEmpty)
              Padding(
                padding: const EdgeInsets.all(ReelVaultTokens.gutterLg),
                child: Text(
                  'No device folders found yet.',
                  style: ReelVaultTypography.bodyMd.copyWith(
                    color: tokens.onSurfaceVariant,
                  ),
                ),
              ),
          ],
        );
      },
    ),
  );
}

/// "All folders" is an action, not a switch: it either confirms the whole
/// library is in the feed or restores it in one tap. A switch here looked
/// stuck because turning it "off" has no meaning.
class _AllFoldersRow extends StatelessWidget {
  const _AllFoldersRow({required this.selected, required this.onTap});

  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(ReelVaultTokens.gutterSm),
        decoration: BoxDecoration(
          color: selected ? tokens.accent.withValues(alpha: 0.12) : null,
          borderRadius: BorderRadius.circular(ReelVaultTokens.radiusLg),
          border: Border.all(
            color: selected
                ? tokens.accent.withValues(alpha: 0.55)
                : tokens.outlineVariant.withValues(alpha: 0.35),
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: tokens.surfaceContainerHigh,
                borderRadius: BorderRadius.circular(ReelVaultTokens.radiusMd),
              ),
              child: Icon(
                MaterialSymbols.folderOpen,
                size: 20,
                color: tokens.accent,
              ),
            ),
            const SizedBox(width: ReelVaultTokens.gutterMd),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('All folders', style: ReelVaultTypography.titleMd),
                  Text(
                    selected
                        ? 'Every visible folder is playing'
                        : 'Tap to play every visible folder',
                    style: ReelVaultTypography.labelSm.copyWith(
                      color: tokens.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              selected
                  ? MaterialSymbols.checkCircleFilled
                  : MaterialSymbols.chevronRight,
              size: 20,
              color: selected ? tokens.accent : tokens.onSurfaceVariant,
            ),
          ],
        ),
      ),
    );
  }
}

class _FeedFolderRow extends StatelessWidget {
  const _FeedFolderRow({
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
    this.cover,
  });

  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;
  final MediaImage? cover;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final cover = this.cover;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: ReelVaultTokens.gutterLg,
          vertical: ReelVaultTokens.gutterSm,
        ),
        child: Row(
          children: [
            if (cover != null)
              ClipRRect(
                borderRadius: BorderRadius.circular(ReelVaultTokens.radiusMd),
                child: MediaThumbnail(
                  image: cover,
                  width: 40,
                  height: 40,
                  decodeSize: 120,
                ),
              )
            else
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: tokens.surfaceContainerHigh,
                  borderRadius: BorderRadius.circular(ReelVaultTokens.radiusMd),
                ),
                child: Icon(
                  MaterialSymbols.videoLibrary,
                  size: 20,
                  color: tokens.accent,
                ),
              ),
            const SizedBox(width: ReelVaultTokens.gutterMd),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    style: ReelVaultTypography.titleMd,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    subtitle,
                    style: ReelVaultTypography.monoSm.copyWith(
                      color: tokens.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            MyReelsSwitch(
              value: selected,
              semanticLabel: 'Include $title in feed',
              onChanged: (_) => onTap(),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReelsSortPillChip extends StatelessWidget {
  const _ReelsSortPillChip({
    required this.mode,
    required this.isSelected,
    required this.onTap,
  });

  final ReelsSortMode mode;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    final Widget content = Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: ReelVaultTokens.gutterMd,
        vertical: ReelVaultTokens.gutterXs,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (mode == ReelsSortMode.shuffle) ...[
            Icon(
              MaterialSymbols.shuffle,
              size: 15,
              color: isSelected ? tokens.surface : tokens.onSurface,
            ),
            const SizedBox(width: ReelVaultTokens.gutterXs),
          ],
          Text(
            mode.label,
            style: ReelVaultTypography.labelMd.copyWith(
              color: isSelected ? tokens.surface : tokens.onSurface,
            ),
          ),
        ],
      ),
    );

    return Semantics(
      button: true,
      selected: isSelected,
      label: mode.label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: isSelected
            ? DecoratedBox(
                decoration: BoxDecoration(
                  color: tokens.onSurface,
                  borderRadius: BorderRadius.circular(
                    ReelVaultTokens.radiusFull,
                  ),
                ),
                child: content,
              )
            : RepaintBoundary(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(
                    ReelVaultTokens.radiusFull,
                  ),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: tokens.surface.withValues(alpha: 0.55),
                        borderRadius: BorderRadius.circular(
                          ReelVaultTokens.radiusFull,
                        ),
                        border: Border.all(
                          color: tokens.onSurface.withValues(alpha: 0.25),
                          width: 1,
                        ),
                      ),
                      child: content,
                    ),
                  ),
                ),
              ),
      ),
    );
  }
}
