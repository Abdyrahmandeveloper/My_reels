import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:my_reels/features/library/domain/gallery_models.dart';
import 'package:my_reels/features/library/presentation/interactions_notifier.dart';
import 'package:my_reels/features/library/presentation/library_notifier.dart';
import 'package:my_reels/features/library/presentation/library_prefs_notifier.dart';
import 'package:my_reels/features/saved_clips/domain/saved_clips_models.dart';

List<SavedClipTile> _filterTiles(
  List<SavedClipTile> tiles,
  SavedFilterMode mode,
) {
  return switch (mode) {
    SavedFilterMode.all => tiles,
    SavedFilterMode.bookmarked => [
      for (final tile in tiles)
        if (tile.isBookmarked) tile,
    ],
    SavedFilterMode.liked => [
      for (final tile in tiles)
        if (tile.isLiked) tile,
    ],
  };
}

final class SavedClipsNotifier extends Notifier<SavedClipsState> {
  List<SavedClipTile> _allTiles = const [];

  @override
  SavedClipsState build() {
    final library = ref.watch(libraryProvider.select((s) => s.library));
    final interactions = ref.watch(interactionsProvider);
    final prefs = ref.watch(libraryPrefsProvider);

    if (library == null) {
      _allTiles = const [];
      return const SavedClipsState(
        selectedFilter: SavedFilterMode.all,
        totalClipsLabel: '0 clips',
        visibleTiles: [],
      );
    }

    final videos = [
      for (final video in library.videos)
        if (!interactions.isHidden(video.id) &&
            video.folderIds.any(prefs.isVisible) &&
            (interactions.isSaved(video.id) || interactions.isLiked(video.id)))
          video,
    ];

    _allTiles = List.unmodifiable([
      for (final video in sortGalleryVideos(videos, newestFirst: true))
        SavedClipTile(
          id: video.id,
          title: video.fileName,
          thumbnail: video.thumbnail,
          durationLabel: video.durationLabel,
          badgeKind: interactions.isSaved(video.id)
              ? SavedBadgeKind.bookmark
              : SavedBadgeKind.favorite,
          isBookmarked: interactions.isSaved(video.id),
          isLiked: interactions.isLiked(video.id),
        ),
    ]);

    return SavedClipsState(
      selectedFilter: SavedFilterMode.all,
      totalClipsLabel: formatClipCount(_allTiles.length),
      visibleTiles: _allTiles,
    );
  }

  void selectFilter(SavedFilterMode mode) {
    if (state.selectedFilter == mode) return;
    state = state.copyWith(
      selectedFilter: mode,
      visibleTiles: List.unmodifiable(_filterTiles(_allTiles, mode)),
    );
  }
}

final savedClipsNotifierProvider =
    NotifierProvider<SavedClipsNotifier, SavedClipsState>(
      SavedClipsNotifier.new,
    );
