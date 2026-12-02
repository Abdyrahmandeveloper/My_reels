import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:my_reels/features/search/domain/search_models.dart';

const List<ExploreFilterPill> _initialPills = [
  ExploreFilterPill(id: 'all', label: 'All'),
  ExploreFilterPill(id: '#bigsur', label: '#bigsur', isHashtag: true),
  ExploreFilterPill(id: '#tokyo', label: '#tokyo', isHashtag: true),
  ExploreFilterPill(id: 'camera', label: 'Camera'),
  ExploreFilterPill(id: 'trips', label: 'Trips'),
  ExploreFilterPill(id: 'screen', label: 'Screen Recordings'),
  ExploreFilterPill(id: 'liked', label: 'Liked'),
  ExploreFilterPill(id: 'downloads', label: 'Downloads'),
];

const List<ExploreVideoTile> _initialTiles = [
  ExploreVideoTile(
    id: 'tile_1',
    title: 'AlpineRidge_Sunset.mp4',
    thumbnailAsset: 'assets/images/folder_camera.png',
    durationLabel: '00:18',
    categories: ['camera', 'liked'],
  ),
  ExploreVideoTile(
    id: 'tile_2',
    title: 'AudioWave_Demo.mp4',
    thumbnailAsset: 'assets/images/folder_screen_rec.png',
    durationLabel: '01:04',
    categories: ['screen'],
  ),
  ExploreVideoTile(
    id: 'tile_3',
    title: 'BigSur_Coast_4K.mp4 #bigsur #ocean',
    thumbnailAsset: 'assets/images/post_bigsur.png',
    durationLabel: '00:24',
    categories: ['camera', 'trips', 'liked', '#bigsur', '#ocean'],
    isTallReel: true,
  ),
  ExploreVideoTile(
    id: 'tile_4',
    title: 'Gallery_Skylight.mp4',
    thumbnailAsset: 'assets/images/folder_downloads.png',
    durationLabel: '00:42',
    categories: ['downloads'],
  ),
  ExploreVideoTile(
    id: 'tile_5',
    title: 'Aegean_Cove_Drone.mp4',
    thumbnailAsset: 'assets/images/folder_trips.png',
    durationLabel: '00:35',
    categories: ['trips', 'liked'],
  ),
  ExploreVideoTile(
    id: 'tile_6',
    title: 'Tokyo_Rain_Night.mp4 #tokyo #night',
    thumbnailAsset: 'assets/images/post_tokyo.png',
    durationLabel: '00:31',
    categories: ['trips', 'liked', '#tokyo', '#night'],
    isTallReel: true,
  ),
  ExploreVideoTile(
    id: 'tile_7',
    title: 'Pine_Trail_Walk.mp4',
    thumbnailAsset: 'assets/images/folder_camera.png',
    durationLabel: '00:15',
    categories: ['camera'],
  ),
  ExploreVideoTile(
    id: 'tile_8',
    title: 'Boat_Anchorage.mp4',
    thumbnailAsset: 'assets/images/folder_trips.png',
    durationLabel: '00:52',
    categories: ['trips'],
  ),
  ExploreVideoTile(
    id: 'tile_9',
    title: 'UI_Motion_Capture.mp4',
    thumbnailAsset: 'assets/images/folder_screen_rec.png',
    durationLabel: '00:27',
    categories: ['screen'],
  ),
  ExploreVideoTile(
    id: 'tile_10',
    title: 'Brutalist_Hall.mp4',
    thumbnailAsset: 'assets/images/folder_downloads.png',
    durationLabel: '00:49',
    categories: ['downloads'],
  ),
];

/// Places filtered tiles using CSS Grid auto-placement (`grid-cols-3`, `row-span-2`).
({List<PlacedExploreTile> placed, int totalRows}) _placeTiles({
  required String query,
  required String selectedFilterId,
}) {
  final normalizedQuery = query.trim().toLowerCase();
  final filtered = [
    for (final tile in _initialTiles)
      if ((selectedFilterId == 'all' ||
              tile.categories.contains(selectedFilterId)) &&
          (normalizedQuery.isEmpty ||
              tile.title.toLowerCase().contains(normalizedQuery)))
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
    final initialLayout = _placeTiles(query: '', selectedFilterId: 'all');
    return SearchState(
      query: '',
      selectedFilterId: 'all',
      pills: _initialPills,
      placedTiles: initialLayout.placed,
      totalRows: initialLayout.totalRows,
    );
  }

  void setQuery(String query) {
    if (state.query == query) return;
    final layout = _placeTiles(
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

final searchNotifierProvider =
    NotifierProvider<SearchNotifier, SearchState>(SearchNotifier.new);
