import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:my_reels/features/library/presentation/interactions_notifier.dart';
import 'package:my_reels/features/library/presentation/library_notifier.dart';
import 'package:my_reels/features/library/presentation/library_prefs_notifier.dart';
import 'package:my_reels/features/search/domain/search_models.dart';
import 'package:my_reels/core/navigation/app_nav.dart';

/// Bumped when a search icon asks the Search tab to open with the keyboard.
final searchFocusRequestProvider = StateProvider<int>((ref) => 0);

void openSearch(WidgetRef ref) {
  ref.read(searchFocusRequestProvider.notifier).state++;
  ref.read(appNavTabProvider.notifier).selectTab(AppNavTab.search);
}

/// A tile matches when its file name, folder or one of its tags contains the
/// query. Tags are stored with a leading `#`, but searching "sunset" or
/// "#sunset" both hit the same clip.
bool exploreTileMatches(ExploreVideoTile tile, String normalizedQuery) {
  if (normalizedQuery.isEmpty) return true;
  final query = normalizedQuery.startsWith('#')
      ? normalizedQuery.substring(1)
      : normalizedQuery;
  if (query.isEmpty) return true;
  return tile.title.toLowerCase().contains(query) ||
      tile.folderName.toLowerCase().contains(query) ||
      tile.hashtags.any(
        (tag) => tag.toLowerCase().replaceFirst('#', '').contains(query),
      );
}

/// Places filtered tiles using CSS Grid auto-placement (`grid-cols-3`, `row-span-2`).
({List<PlacedExploreTile> placed, int totalRows}) _placeTiles({
  required List<ExploreVideoTile> tiles,
  required String query,
  required String selectedFilterId,
}) {
  final normalizedQuery = query.trim().toLowerCase();
  final filtered = [
    for (final tile in tiles)
      if ((selectedFilterId == 'all' ||
              tile.categories.contains(selectedFilterId)) &&
          exploreTileMatches(tile, normalizedQuery))
        tile,
  ];

  const columnCount = 3;
  final occupied = <List<bool>>[];
  final placed = <PlacedExploreTile>[];

  void ensureRows(int minRows) {
    while (occupied.length < minRows) {
      occupied.add(List<bool>.filled(columnCount, false));
    }
  }

  var cursorRow = 0;
  var cursorCol = 0;
  var maxRow = 0;

  for (final tile in filtered) {
    final span = tile.isTallReel ? 2 : 1;

    while (true) {
      ensureRows(cursorRow + span);
      final canPlace = span == 1
          ? !occupied[cursorRow][cursorCol]
          : (!occupied[cursorRow][cursorCol] &&
                !occupied[cursorRow + 1][cursorCol]);

      if (canPlace) {
        for (var dr = 0; dr < span; dr++) {
          occupied[cursorRow + dr][cursorCol] = true;
        }
        placed.add(
          PlacedExploreTile(
            tile: tile,
            column: cursorCol,
            row: cursorRow,
            rowSpan: span,
          ),
        );
        if (cursorRow + span > maxRow) {
          maxRow = cursorRow + span;
        }
        cursorCol++;
        if (cursorCol >= columnCount) {
          cursorCol = 0;
          cursorRow++;
        }
        break;
      }

      cursorCol++;
      if (cursorCol >= columnCount) {
        cursorCol = 0;
        cursorRow++;
      }
    }
  }

  return (placed: List.unmodifiable(placed), totalRows: maxRow);
}

final class SearchNotifier extends Notifier<SearchState> {
  @override
  SearchState build() {
    final library = ref.watch(libraryProvider.select((s) => s.library));
    final interactions = ref.watch(interactionsProvider);
    final prefs = ref.watch(libraryPrefsProvider);

    if (library == null) {
      return const SearchState(
        query: '',
        selectedFilterId: 'all',
        pills: [ExploreFilterPill(id: 'all', label: 'All')],
        tiles: [],
        placedTiles: [],
        totalRows: 0,
      );
    }

    final pills = <ExploreFilterPill>[
      const ExploreFilterPill(id: 'all', label: 'All'),
      for (final folder in library.folders)
        if (!folder.isAll &&
            folder.videoCount > 0 &&
            prefs.isVisible(folder.id) &&
            prefs.isInFeed(folder.id))
          ExploreFilterPill(id: folder.id, label: folder.name),
      if (interactions.likedIds.isNotEmpty)
        const ExploreFilterPill(id: 'liked', label: 'Liked'),
    ];

    final tiles = <ExploreVideoTile>[
      for (final video in library.videos)
        if (!interactions.isHidden(video.id) &&
            video.folderIds.any(prefs.isVisible) &&
            video.folderIds.any(prefs.isInFeed))
          ExploreVideoTile(
            id: video.id,
            title: interactions.displayName(video.id, video.fileName),
            thumbnail: video.thumbnail,
            durationLabel: video.durationLabel,
            folderName: video.folderName,
            categories: [
              ...video.folderIds,
              if (interactions.isLiked(video.id)) 'liked',
            ],
            hashtags: List.unmodifiable(interactions.tagsFor(video.id)),
            isTallReel: video.isPortrait,
          ),
    ];

    final layout = _placeTiles(
      tiles: tiles,
      query: '',
      selectedFilterId: 'all',
    );

    return SearchState(
      query: '',
      selectedFilterId: 'all',
      pills: List.unmodifiable(pills),
      tiles: List.unmodifiable(tiles),
      placedTiles: layout.placed,
      totalRows: layout.totalRows,
    );
  }

  void setQuery(String query) {
    if (state.query == query) return;
    final layout = _placeTiles(
      tiles: state.tiles,
      query: query,
      selectedFilterId: state.selectedFilterId,
    );
    state = state.copyWith(
      query: query,
      placedTiles: layout.placed,
      totalRows: layout.totalRows,
    );
  }

  void clearQuery() => setQuery('');

  void selectFilter(String filterId) {
    if (state.selectedFilterId == filterId) return;
    final layout = _placeTiles(
      tiles: state.tiles,
      query: state.query,
      selectedFilterId: filterId,
    );
    state = state.copyWith(
      selectedFilterId: filterId,
      placedTiles: layout.placed,
      totalRows: layout.totalRows,
    );
  }
}

final searchNotifierProvider = NotifierProvider<SearchNotifier, SearchState>(
  SearchNotifier.new,
);
