import 'package:flutter/foundation.dart';
import 'package:my_reels/features/library/domain/gallery_models.dart';

enum SavedFilterMode {
  all('All Saved'),
  bookmarked('Bookmarked'),
  liked('Liked');

  const SavedFilterMode(this.label);
  final String label;

  /// The Reels scope that matches this tab, so tapping a clip keeps playing
  /// the same category instead of jumping to the whole library.
  String get reelsScope => switch (this) {
    SavedFilterMode.all => 'saved',
    SavedFilterMode.bookmarked => 'bookmarked',
    SavedFilterMode.liked => 'liked',
  };
}

enum SavedBadgeKind { bookmark, favorite }

@immutable
class SavedClipTile {
  const SavedClipTile({
    required this.id,
    required this.title,
    required this.thumbnail,
    required this.durationLabel,
    required this.badgeKind,
    required this.isBookmarked,
    required this.isLiked,
  });

  final String id;
  final String title;
  final MediaImage thumbnail;
  final String durationLabel;
  final SavedBadgeKind badgeKind;
  final bool isBookmarked;
  final bool isLiked;

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other is SavedClipTile &&
            other.id == id &&
            other.title == title &&
            other.thumbnail == thumbnail &&
            other.durationLabel == durationLabel &&
            other.badgeKind == badgeKind &&
            other.isBookmarked == isBookmarked &&
            other.isLiked == isLiked);
  }

  @override
  int get hashCode => Object.hash(
    id,
    title,
    thumbnail,
    durationLabel,
    badgeKind,
    isBookmarked,
    isLiked,
  );
}

@immutable
class SavedClipsState {
  const SavedClipsState({
    required this.selectedFilter,
    required this.totalClipsLabel,
    required this.visibleTiles,
  });

  final SavedFilterMode selectedFilter;
  final String totalClipsLabel;
  final List<SavedClipTile> visibleTiles;

  SavedClipsState copyWith({
    SavedFilterMode? selectedFilter,
    String? totalClipsLabel,
    List<SavedClipTile>? visibleTiles,
  }) {
    return SavedClipsState(
      selectedFilter: selectedFilter ?? this.selectedFilter,
      totalClipsLabel: totalClipsLabel ?? this.totalClipsLabel,
      visibleTiles: visibleTiles ?? this.visibleTiles,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other is SavedClipsState &&
            other.selectedFilter == selectedFilter &&
            other.totalClipsLabel == totalClipsLabel &&
            listEquals(other.visibleTiles, visibleTiles));
  }

  @override
  int get hashCode => Object.hash(
    selectedFilter,
    totalClipsLabel,
    Object.hashAll(visibleTiles),
  );
}
