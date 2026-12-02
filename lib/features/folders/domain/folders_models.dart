import 'package:flutter/foundation.dart';

enum FolderFilterMode {
  all('All Folders'),
  recent('Recently Updated'),
  largest('Most Clips');

  const FolderFilterMode(this.label);
  final String label;
}

@immutable
class FolderAlbum {
  const FolderAlbum({
    required this.id,
    required this.name,
    required this.statsLabel,
    required this.coverAsset,
    required this.clipCount,
    this.isActive = false,
    this.isLikedCollection = false,
  });

  final String id;
  final String name;
  final String statsLabel;
  final String coverAsset;
  final int clipCount;
  final bool isActive;
  final bool isLikedCollection;

  FolderAlbum copyWith({
    bool? isActive,
  }) {
    return FolderAlbum(
      id: id,
      name: name,
      statsLabel: statsLabel,
      coverAsset: coverAsset,
      clipCount: clipCount,
      isActive: isActive ?? this.isActive,
      isLikedCollection: isLikedCollection,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other is FolderAlbum &&
            other.id == id &&
            other.name == name &&
            other.statsLabel == statsLabel &&
            other.coverAsset == coverAsset &&
            other.clipCount == clipCount &&
            other.isActive == isActive &&
            other.isLikedCollection == isLikedCollection);
  }

  @override
  int get hashCode => Object.hash(
        id,
        name,
        statsLabel,
        coverAsset,
        clipCount,
        isActive,
        isLikedCollection,
      );
}

@immutable
class FoldersState {
  const FoldersState({
    required this.selectedFilter,
    required this.totalClipsLabel,
    required this.folders,
  });

  final FolderFilterMode selectedFilter;
  final String totalClipsLabel;
  final List<FolderAlbum> folders;

  FoldersState copyWith({
    FolderFilterMode? selectedFilter,
    String? totalClipsLabel,
    List<FolderAlbum>? folders,
  }) {
    return FoldersState(
      selectedFilter: selectedFilter ?? this.selectedFilter,
      totalClipsLabel: totalClipsLabel ?? this.totalClipsLabel,
      folders: folders ?? this.folders,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other is FoldersState &&
            other.selectedFilter == selectedFilter &&
            other.totalClipsLabel == totalClipsLabel &&
            listEquals(other.folders, folders));
  }

  @override
  int get hashCode => Object.hash(
        selectedFilter,
        totalClipsLabel,
        Object.hashAll(folders),
      );
}
