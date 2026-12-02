import 'package:flutter/foundation.dart';

@immutable
class ExploreFilterPill {
  const ExploreFilterPill({
    required this.id,
    required this.label,
    this.isHashtag = false,
  });

  final String id;
  final String label;
  final bool isHashtag;

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other is ExploreFilterPill &&
            other.id == id &&
            other.label == label &&
            other.isHashtag == isHashtag);
  }

  @override
  int get hashCode => Object.hash(id, label, isHashtag);
}

@immutable
class ExploreVideoTile {
  const ExploreVideoTile({
    required this.id,
    required this.title,
    required this.thumbnailAsset,
    required this.durationLabel,
    required this.categories,
    this.isTallReel = false,
  });

  final String id;
  final String title;
  final String thumbnailAsset;
  final String durationLabel;
  final List<String> categories;
  final bool isTallReel;

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other is ExploreVideoTile &&
            other.id == id &&
            other.title == title &&
            other.thumbnailAsset == thumbnailAsset &&
            other.durationLabel == durationLabel &&
            listEquals(other.categories, categories) &&
            other.isTallReel == isTallReel);
  }

  @override
  int get hashCode => Object.hash(
        id,
        title,
        thumbnailAsset,
        durationLabel,
        Object.hashAll(categories),
        isTallReel,
      );
}

@immutable
class PlacedExploreTile {
  const PlacedExploreTile({
    required this.tile,
    required this.column,
    required this.row,
    required this.rowSpan,
  });

  final ExploreVideoTile tile;
  final int column;
  final int row;
  final int rowSpan;

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other is PlacedExploreTile &&
            other.tile == tile &&
            other.column == column &&
            other.row == row &&
            other.rowSpan == rowSpan);
  }

  @override
  int get hashCode => Object.hash(tile, column, row, rowSpan);
}

@immutable
class SearchState {
  const SearchState({
    required this.query,
    required this.selectedFilterId,
    required this.pills,
    required this.placedTiles,
    required this.totalRows,
  });

  final String query;
  final String selectedFilterId;
  final List<ExploreFilterPill> pills;
  final List<PlacedExploreTile> placedTiles;
  final int totalRows;

  SearchState copyWith({
    String? query,
    String? selectedFilterId,
    List<ExploreFilterPill>? pills,
    List<PlacedExploreTile>? placedTiles,
    int? totalRows,
  }) {
    return SearchState(
      query: query ?? this.query,
      selectedFilterId: selectedFilterId ?? this.selectedFilterId,
      pills: pills ?? this.pills,
      placedTiles: placedTiles ?? this.placedTiles,
      totalRows: totalRows ?? this.totalRows,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other is SearchState &&
            other.query == query &&
            other.selectedFilterId == selectedFilterId &&
            listEquals(other.pills, pills) &&
            listEquals(other.placedTiles, placedTiles) &&
            other.totalRows == totalRows);
  }

  @override
  int get hashCode => Object.hash(
        query,
        selectedFilterId,
        Object.hashAll(pills),
        Object.hashAll(placedTiles),
        totalRows,
      );
}
