import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:my_reels/core/icons/material_symbols.dart';
import 'package:my_reels/core/widgets/my_reels_sheet.dart';
import 'package:my_reels/core/widgets/pressable_scale.dart';
import 'package:my_reels/features/folders/domain/folders_models.dart';
import 'package:my_reels/features/folders/presentation/folder_cover_notifier.dart';
import 'package:my_reels/features/folders/presentation/folders_notifier.dart';
import 'package:my_reels/features/library/domain/gallery_models.dart';
import 'package:my_reels/features/library/presentation/interactions_notifier.dart';
import 'package:my_reels/features/library/presentation/library_notifier.dart';
import 'package:my_reels/features/library/presentation/widgets/media_thumbnail.dart';
import 'package:my_reels/features/reels_feed/presentation/open_video_as_reel.dart';
import 'package:my_reels/features/search/presentation/search_notifier.dart';
import 'package:my_reels/features/story_viewer/presentation/story_viewer_screen.dart';
import 'package:my_reels/theme/reel_vault_tokens.dart';

enum _FolderSortMode { newest, oldest, shuffle }

class FolderProfileView extends ConsumerStatefulWidget {
  const FolderProfileView({super.key, required this.folder});

  final FolderAlbum folder;

  @override
  ConsumerState<FolderProfileView> createState() => _FolderProfileViewState();
}

class _FolderProfileViewState extends ConsumerState<FolderProfileView> {
  bool _savedOnly = false;
  _FolderSortMode _sortMode = _FolderSortMode.newest;
  int _shuffleSeed = DateTime.now().microsecondsSinceEpoch;

  FolderAlbum get folder => widget.folder;

  String get _scopeId => folder.id;

  List<GalleryVideo> _videosFor(InteractionsState interactions) {
    final library = ref.watch(libraryProvider).library;
    if (library == null) return const [];

    var videos = library.videosIn(
      folder.isLikedCollection ? 'liked' : folder.id,
      likedIds: interactions.likedIds,
      savedIds: interactions.savedIds,
    );
    videos = [
      for (final video in videos)
        if (!interactions.isHidden(video.id)) video,
    ];
    if (_savedOnly) {
      videos = [
        for (final video in videos)
          if (interactions.isSaved(video.id)) video,
      ];
    }

    return switch (_sortMode) {
      _FolderSortMode.newest => sortGalleryVideos(videos, newestFirst: true),
      _FolderSortMode.oldest => sortGalleryVideos(videos, newestFirst: false),
      _FolderSortMode.shuffle => trueShuffle(videos, seed: _shuffleSeed),
    };
  }

  void _openReels({bool shuffle = false}) {
    Navigator.of(context).maybePop();
    playFolderAsReels(ref, _scopeId, shuffle: shuffle);
  }

  void _openSearch() {
    Navigator.of(context).maybePop();
    openSearch(ref);
  }

  void _openStory() {
    StoryViewerScreen.open(ref, context, folderId: folder.id);
  }

  void _cycleSort() {
    setState(() {
      _sortMode = _FolderSortMode
          .values[(_sortMode.index + 1) % _FolderSortMode.values.length];
      if (_sortMode == _FolderSortMode.shuffle) {
        _shuffleSeed = DateTime.now().microsecondsSinceEpoch;
      }
    });
    final label = switch (_sortMode) {
      _FolderSortMode.newest => 'Newest first',
      _FolderSortMode.oldest => 'Oldest first',
      _FolderSortMode.shuffle => 'Shuffled',
    };
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
      SnackBar(
        content: Text('Folder sorted: $label'),
        duration: const Duration(milliseconds: 1200),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  /// Picks which clip of this folder is shown as its cover. The choice is
  /// saved on the device, so it survives a restart and shows in the folder
  /// list, the story rings and the folder header.
  Future<void> _pickCover() async {
    final interactions = ref.read(interactionsProvider);
    final library = ref.read(libraryProvider).library;
    if (library == null) return;
    final folderVideos = library.videosIn(
      folder.isLikedCollection ? 'liked' : folder.id,
      likedIds: interactions.likedIds,
      savedIds: interactions.savedIds,
    );
    final candidates = [
      for (final video in sortGalleryVideos(folderVideos, newestFirst: true))
        if (!interactions.isHidden(video.id)) video,
    ];
    if (candidates.isEmpty) return;

    final tokens = context.tokens;
    final currentId = ref.read(folderCoverProvider).videoIdFor(folder.id);
    await showMyReelsSheet<void>(
      context,
      builder: (sheetContext) => MyReelsSheet(
        children: [
          const MyReelsSheetGrabber(),
          MyReelsSheetHeader(
            title: 'Folder cover',
            subtitle: 'Pick the clip that ${folder.name} shows',
            onClose: () => Navigator.of(sheetContext).maybePop(),
          ),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: candidates.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              crossAxisSpacing: ReelVaultTokens.gutterXs,
              mainAxisSpacing: ReelVaultTokens.gutterXs,
              childAspectRatio: 9 / 16,
            ),
            itemBuilder: (context, index) {
              final video = candidates[index];
              return _CoverChoiceTile(
                video: video,
                selected: video.id == currentId,
                onTap: () {
                  ref
                      .read(folderCoverProvider.notifier)
                      .setCover(folder.id, video.id);
                  Navigator.of(sheetContext).maybePop();
                },
              );
            },
          ),
          if (currentId != null)
            PressableScale(
              onTap: () {
                ref.read(folderCoverProvider.notifier).clearCover(folder.id);
                Navigator.of(sheetContext).maybePop();
              },
              semanticLabel: 'Use the newest clip as cover',
              child: Container(
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: tokens.surfaceContainerHigh,
                  borderRadius: BorderRadius.circular(ReelVaultTokens.radiusLg),
                  border: Border.all(
                    color: tokens.outlineVariant.withValues(alpha: 0.5),
                  ),
                ),
                child: Text(
                  'Use the newest clip',
                  style: ReelVaultTypography.labelLg.copyWith(
                    color: tokens.onSurface,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final interactions = ref.watch(interactionsProvider);
    final videos = _videosFor(interactions);

    // This screen is opened with a snapshot of the folder. Reading the folder
    // from the live list keeps the avatar on the cover the user just picked.
    FolderAlbum? liveFolder;
    for (final item in ref.watch(foldersNotifierProvider).folders) {
      if (item.id == folder.id) {
        liveFolder = item;
        break;
      }
    }
    final cover = liveFolder?.cover ?? folder.cover;

    final bytes = videos.fold<int>(0, (sum, video) => sum + video.sizeBytes);
    final duration = videos.fold(
      Duration.zero,
      (sum, video) => sum + video.duration,
    );

    return Column(
      children: [
        _ProfileHeader(
          title: folder.name,
          onBack: () => Navigator.of(context).maybePop(),
          onSearch: _openSearch,
        ),
        Expanded(
          child: CustomScrollView(
            slivers: [
              SliverList(
                delegate: SliverChildListDelegate([
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      ReelVaultTokens.gutterLg,
                      ReelVaultTokens.gutterSm,
                      ReelVaultTokens.gutterLg,
                      ReelVaultTokens.gutterLg,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Semantics(
                              button: true,
                              label: 'Open ${folder.name} story',
                              child: GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: _openStory,
                                child: SizedBox(
                                  width: 80,
                                  height: 80,
                                  child: Stack(
                                    clipBehavior: Clip.none,
                                    children: [
                                      Container(
                                        width: 80,
                                        height: 80,
                                        padding: const EdgeInsets.all(
                                          ReelVaultTokens.gutterXs,
                                        ),
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: tokens.surface,
                                          border: Border.all(
                                            color: tokens.accent,
                                            width: 2,
                                          ),
                                        ),
                                        child: ClipOval(
                                          child: MediaThumbnail(
                                            image: cover,
                                            decodeSize: 240,
                                          ),
                                        ),
                                      ),
                                      Positioned(
                                        right: -2,
                                        bottom: -2,
                                        child: PressableScale(
                                          onTap: _pickCover,
                                          semanticLabel:
                                              'Change ${folder.name} folder cover',
                                          child: Container(
                                            width: 28,
                                            height: 28,
                                            decoration: BoxDecoration(
                                              shape: BoxShape.circle,
                                              color: tokens.accent,
                                              border: Border.all(
                                                color: tokens.surface,
                                                width: 2,
                                              ),
                                            ),
                                            child: Center(
                                              child: Icon(
                                                MaterialSymbols.edit,
                                                size: 14,
                                                color: tokens.onAccent,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: ReelVaultTokens.gutterLg),
                            Expanded(
                              child: Row(
                                children: [
                                  Expanded(
                                    child: _ProfileStat(
                                      value: formatCount(videos.length),
                                      label: 'Clips',
                                    ),
                                  ),
                                  Expanded(
                                    child: _ProfileStat(
                                      value: formatBytes(bytes),
                                      label: 'Storage',
                                    ),
                                  ),
                                  Expanded(
                                    child: _ProfileStat(
                                      value: formatDuration(duration),
                                      label: 'Duration',
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: ReelVaultTokens.gutterMd),
                        Text(folder.name, style: ReelVaultTypography.titleMd),
                        const SizedBox(height: ReelVaultTokens.gutterXs),
                        Text(
                          folder.path,
                          style: ReelVaultTypography.monoSm.copyWith(
                            color: tokens.accent,
                          ),
                        ),
                        Text(
                          'Local device videos · Updated ${relativeDateLabel(folder.updatedAt)}',
                          style: ReelVaultTypography.bodyMd.copyWith(
                            color: tokens.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: ReelVaultTokens.gutterMd),
                        Row(
                          children: [
                            Expanded(
                              child: _ProfileActionButton(
                                label: 'Play Reels',
                                icon: MaterialSymbols.playArrow,
                                background: tokens.accent,
                                foreground: tokens.onAccent,
                                onTap: () => _openReels(),
                              ),
                            ),
                            const SizedBox(width: ReelVaultTokens.gutterSm),
                            Expanded(
                              child: _ProfileActionButton(
                                label: 'Shuffle',
                                icon: MaterialSymbols.shuffle,
                                background: tokens.surfaceContainerHigh,
                                foreground: tokens.onSurface,
                                borderColor: tokens.outlineVariant.withValues(
                                  alpha: 0.5,
                                ),
                                onTap: () => _openReels(shuffle: true),
                              ),
                            ),
                            const SizedBox(width: ReelVaultTokens.gutterSm),
                            PressableScale(
                              onTap: _cycleSort,
                              semanticLabel: 'Sort folder clips',
                              child: Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  color: tokens.surfaceContainerHigh,
                                  borderRadius: BorderRadius.circular(
                                    ReelVaultTokens.radiusLg,
                                  ),
                                  border: Border.all(
                                    color: tokens.outlineVariant.withValues(
                                      alpha: 0.5,
                                    ),
                                  ),
                                ),
                                child: Icon(
                                  _sortMode == _FolderSortMode.shuffle
                                      ? MaterialSymbols.shuffle
                                      : MaterialSymbols.tune,
                                  size: 20,
                                  color: tokens.onSurface,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      border: Border(
                        top: BorderSide(
                          color: tokens.outlineVariant.withValues(alpha: 0.4),
                        ),
                        bottom: BorderSide(
                          color: tokens.outlineVariant.withValues(alpha: 0.4),
                        ),
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: _ProfileTab(
                            icon: MaterialSymbols.movie,
                            selected: !_savedOnly,
                            semanticLabel: 'All folder clips',
                            onTap: () => setState(() => _savedOnly = false),
                          ),
                        ),
                        Expanded(
                          child: _ProfileTab(
                            icon: MaterialSymbols.bookmark,
                            selected: _savedOnly,
                            semanticLabel: 'Bookmarked clips in folder',
                            onTap: () => setState(() => _savedOnly = true),
                          ),
                        ),
                      ],
                    ),
                  ),
                ]),
              ),
              if (videos.isEmpty)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.all(ReelVaultTokens.section),
                    child: Center(
                      child: Text(
                        _savedOnly
                            ? 'No saved clips in this folder yet.'
                            : 'This folder has no videos.',
                        style: ReelVaultTypography.bodyMd.copyWith(
                          color: tokens.onSurfaceVariant,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(
                    ReelVaultTokens.gutterXs,
                    ReelVaultTokens.gutterXs,
                    ReelVaultTokens.gutterXs,
                    ReelVaultTokens.gutterSm,
                  ),
                  sliver: SliverGrid.builder(
                    itemCount: videos.length,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 3,
                          crossAxisSpacing: ReelVaultTokens.gutterXs,
                          mainAxisSpacing: ReelVaultTokens.gutterXs,
                          childAspectRatio: 9 / 16,
                        ),
                    itemBuilder: (context, index) {
                      final video = videos[index];
                      return _ProfileClipTile(
                        video: video,
                        onTap: () {
                          Navigator.of(context).maybePop();
                          openVideoAsReel(
                            ref,
                            videoId: video.id,
                            folderId: _scopeId,
                          );
                        },
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader({
    required this.title,
    required this.onBack,
    required this.onSearch,
  });

  final String title;
  final VoidCallback onBack;
  final VoidCallback onSearch;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        ReelVaultTokens.gutterLg,
        ReelVaultTokens.gutterLg,
        ReelVaultTokens.gutterLg,
        ReelVaultTokens.gutterMd,
      ),
      child: Row(
        children: [
          PressableScale(
            onTap: onBack,
            semanticLabel: 'Go back',
            child: Icon(
              MaterialSymbols.arrowBack,
              size: 24,
              color: tokens.onSurface,
            ),
          ),
          const SizedBox(width: ReelVaultTokens.gutterMd),
          Expanded(
            child: Row(
              children: [
                Flexible(
                  child: Text(
                    title,
                    style: ReelVaultTypography.headlineMd,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: ReelVaultTokens.gutterXs),
                Icon(
                  MaterialSymbols.folderFilled,
                  size: 18,
                  color: tokens.accent,
                ),
              ],
            ),
          ),
          PressableScale(
            onTap: onSearch,
            semanticLabel: 'Search in $title folder',
            child: Icon(
              MaterialSymbols.search,
              size: 24,
              color: tokens.onSurface,
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileStat extends StatelessWidget {
  const _ProfileStat({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          value,
          style: ReelVaultTypography.titleLg,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        Text(
          label,
          style: ReelVaultTypography.labelSm.copyWith(
            color: tokens.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _ProfileActionButton extends StatelessWidget {
  const _ProfileActionButton({
    required this.label,
    required this.icon,
    required this.background,
    required this.foreground,
    required this.onTap,
    this.borderColor,
  });

  final String label;
  final IconData icon;
  final Color background;
  final Color foreground;
  final Color? borderColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return PressableScale(
      onTap: onTap,
      child: Container(
        height: 40,
        padding: const EdgeInsets.symmetric(
          horizontal: ReelVaultTokens.gutterMd,
        ),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(ReelVaultTokens.radiusLg),
          border: borderColor == null ? null : Border.all(color: borderColor!),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 18, color: foreground),
            const SizedBox(width: ReelVaultTokens.gutterXs),
            Flexible(
              child: Text(
                label,
                style: ReelVaultTypography.labelLg.copyWith(color: foreground),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileTab extends StatelessWidget {
  const _ProfileTab({
    required this.icon,
    required this.selected,
    required this.semanticLabel,
    required this.onTap,
  });

  final IconData icon;
  final bool selected;
  final String semanticLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return Semantics(
      button: true,
      selected: selected,
      label: semanticLabel,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(
            vertical: ReelVaultTokens.gutterMd,
          ),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: selected ? tokens.onSurface : Colors.transparent,
                width: 2,
              ),
            ),
          ),
          child: Icon(
            icon,
            size: 22,
            color: selected ? tokens.onSurface : tokens.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}

/// One clip the user can pick as the folder cover.
class _CoverChoiceTile extends StatelessWidget {
  const _CoverChoiceTile({
    required this.video,
    required this.selected,
    required this.onTap,
  });

  final GalleryVideo video;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return Semantics(
      button: true,
      selected: selected,
      label: selected
          ? '${video.fileName}, current cover'
          : 'Use ${video.fileName} as cover',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(ReelVaultTokens.radiusSm),
            border: Border.all(
              color: selected ? tokens.accent : Colors.transparent,
              width: 2,
            ),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(ReelVaultTokens.radiusSm),
            child: Stack(
              fit: StackFit.expand,
              children: [
                ColoredBox(
                  color: tokens.surfaceContainer,
                  child: MediaThumbnail(
                    image: video.thumbnail,
                    decodeSize: 320,
                  ),
                ),
                if (selected)
                  Positioned(
                    top: 6,
                    right: 6,
                    child: Container(
                      width: 22,
                      height: 22,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: tokens.accent,
                      ),
                      child: Icon(
                        MaterialSymbols.checkCircleFilled,
                        size: 16,
                        color: tokens.onAccent,
                      ),
                    ),
                  ),
                Positioned(
                  left: ReelVaultTokens.gutterXs,
                  bottom: ReelVaultTokens.gutterXs,
                  child: Text(
                    video.durationLabel,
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

class _ProfileClipTile extends StatelessWidget {
  const _ProfileClipTile({required this.video, required this.onTap});

  final GalleryVideo video;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return Semantics(
      button: true,
      excludeSemantics: true,
      label: video.fileName,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Stack(
          fit: StackFit.expand,
          children: [
            ColoredBox(
              color: tokens.surfaceContainer,
              child: MediaThumbnail(image: video.thumbnail, decodeSize: 320),
            ),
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
              child: Text(
                video.isPortrait ? '9:16' : '16:9',
                style: ReelVaultTypography.labelSm.copyWith(
                  color: tokens.onSurface,
                ),
              ),
            ),
            Positioned(
              left: ReelVaultTokens.gutterXs,
              bottom: ReelVaultTokens.gutterXs,
              child: Text(
                video.durationLabel,
                style: ReelVaultTypography.monoSm,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
