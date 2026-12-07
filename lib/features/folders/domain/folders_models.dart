import 'package:flutter/foundation.dart';
import 'package:my_reels/features/library/domain/gallery_models.dart';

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
    required this.cover,
    required this.clipCount,
    required this.path,
    required this.totalBytes,
    required this.duration,
    required this.updatedAt,
    this.isLikedCollection = false,
  });

  final String id;
  final String name;
  final String statsLabel;
  final MediaImage cover;
  final int clipCount;
  final String path;
  final int totalBytes;
  final Duration duration;
  final DateTime updatedAt;
  final bool isLikedCollection;

  bool get isAllVideos => id == 'all';

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other is FolderAlbum &&
            other.id == id &&
            other.name == name &&
            other.statsLabel == statsLabel &&
            other.cover == cover &&
            other.clipCount == clipCount &&
            other.path == path &&
            other.totalBytes == totalBytes &&
            other.duration == duration &&
            other.updatedAt == updatedAt &&
            other.isLikedCollection == isLikedCollection);
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    statsLabel,
    cover,
    clipCount,
    path,
    totalBytes,
    duration,
    updatedAt,
    isLikedCollection,
  );
}

@immutable
class FoldersState {
  const FoldersState({
    required this.selectedFilter,
    required this.totalClipsLabel,
    required this.folders,
    this.selectedFolderId,
    this.gridView = true,
  });

  static const Object _unset = Object();

  final FolderFilterMode selectedFilter;
  final String totalClipsLabel;
  final List<FolderAlbum> folders;
  final String? selectedFolderId;

  /// Albums as a two-column cover grid (default) or as compact list rows.
  final bool gridView;

  FoldersState copyWith({
    FolderFilterMode? selectedFilter,
    String? totalClipsLabel,
    List<FolderAlbum>? folders,
    Object? selectedFolderId = _unset,
    bool? gridView,
  }) {
    return FoldersState(
      selectedFilter: selectedFilter ?? this.selectedFilter,
      totalClipsLabel: totalClipsLabel ?? this.totalClipsLabel,
      folders: folders ?? this.folders,
      selectedFolderId: identical(selectedFolderId, _unset)
          ? this.selectedFolderId
          : selectedFolderId as String?,
      gridView: gridView ?? this.gridView,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other is FoldersState &&
            other.selectedFilter == selectedFilter &&
            other.totalClipsLabel == totalClipsLabel &&
            other.selectedFolderId == selectedFolderId &&
            other.gridView == gridView &&
            listEquals(other.folders, folders));
  }

  @override
  int get hashCode => Object.hash(
    selectedFilter,
    totalClipsLabel,
    selectedFolderId,
    gridView,
    Object.hashAll(folders),
  );
}
