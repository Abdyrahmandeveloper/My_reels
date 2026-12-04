import 'package:flutter/foundation.dart';
import 'package:my_reels/features/library/domain/gallery_models.dart';

enum StoryRingTone { accent, primary, subtle }

enum HomeSortMode {
  shuffle('Shuffle'),
  newest('Newest First'),
  oldest('Oldest First');

  const HomeSortMode(this.label);
  final String label;
}

@immutable
class FolderStory {
  const FolderStory({
    required this.id,
    required this.label,
    required this.ringTone,
    this.cover,
    this.usesLibraryIcon = false,
    this.clipCount = 0,
  });

  final String id;
  final String label;
  final StoryRingTone ringTone;
  final MediaImage? cover;
  final bool usesLibraryIcon;
  final int clipCount;

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other is FolderStory &&
            other.id == id &&
            other.label == label &&
            other.ringTone == ringTone &&
            other.cover == cover &&
            other.usesLibraryIcon == usesLibraryIcon &&
            other.clipCount == clipCount);
  }

  @override
  int get hashCode =>
      Object.hash(id, label, ringTone, cover, usesLibraryIcon, clipCount);
}

@immutable
class HomeState {
  const HomeState({
    this.selectedStoryId = 'all',
    this.sortMode = HomeSortMode.newest,
    this.likedOnly = false,
    this.hideSaved = false,
    this.shuffleSeed = 1,
  });

  final String selectedStoryId;
  final HomeSortMode sortMode;
  final bool likedOnly;
  final bool hideSaved;
  final int shuffleSeed;

  HomeState copyWith({
    String? selectedStoryId,
    HomeSortMode? sortMode,
    bool? likedOnly,
    bool? hideSaved,
    int? shuffleSeed,
  }) {
    return HomeState(
      selectedStoryId: selectedStoryId ?? this.selectedStoryId,
      sortMode: sortMode ?? this.sortMode,
      likedOnly: likedOnly ?? this.likedOnly,
      hideSaved: hideSaved ?? this.hideSaved,
      shuffleSeed: shuffleSeed ?? this.shuffleSeed,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other is HomeState &&
            other.selectedStoryId == selectedStoryId &&
            other.sortMode == sortMode &&
            other.likedOnly == likedOnly &&
            other.hideSaved == hideSaved &&
            other.shuffleSeed == shuffleSeed);
  }

  @override
  int get hashCode => Object.hash(
    selectedStoryId,
    sortMode,
    likedOnly,
    hideSaved,
    shuffleSeed,
  );
}
