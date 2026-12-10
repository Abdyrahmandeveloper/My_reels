import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:my_reels/features/folders/domain/folders_models.dart';
import 'package:my_reels/features/folders/presentation/folder_cover_notifier.dart';
import 'package:my_reels/features/library/domain/gallery_models.dart';
import 'package:my_reels/features/library/presentation/interactions_notifier.dart';
import 'package:my_reels/features/library/presentation/library_notifier.dart';
import 'package:my_reels/features/library/presentation/library_prefs_notifier.dart';

final class FoldersNotifier extends Notifier<FoldersState> {
  FolderFilterMode _filter = FolderFilterMode.all;
  String? _openFolderId;

  /// Layout of the album grid; kept in a field so a library rescan does not
  /// throw the user back into grid view.
  bool _gridView = true;

  @override
  FoldersState build() {
    final libraryState = ref.watch(libraryProvider);
    final library = libraryState.library;
    final prefs = ref.watch(libraryPrefsProvider);
    final pickedCovers = ref.watch(folderCoverProvider);

    if (library == null) {
      return FoldersState(
        selectedFilter: _filter,
        totalClipsLabel: libraryState.isLoading ? 'Scanning…' : '0 clips',
        folders: const [],
        gridView: _gridView,
      );
    }

    final interactions = ref.watch(interactionsProvider);
    final folders = <FolderAlbum>[];

    for (final folder in library.folders) {
      if (folder.isLiked) continue;
      if (!folder.isAll && !prefs.isVisible(folder.id)) continue;
      final folderVideos = [
        for (final video in library.videosIn(folder.id))
          if (!interactions.isHidden(video.id)) video,
      ];
      if (folderVideos.isEmpty) continue;
      final bytes = folderVideos.fold<int>(
        0,
        (sum, video) => sum + video.sizeBytes,
      );
      folders.add(
        FolderAlbum(
          id: folder.id,
          name: folder.name,
          statsLabel:
              '${formatClipCount(folderVideos.length)} · ${formatBytes(bytes)}',
          cover:
              pickedCovers.imageFor(folder.id) ??
              _pickedCover(
                folderVideos,
                pickedCovers.videoIdFor(folder.id),
              )?.thumbnail ??
              (folder.cover != null && !interactions.isHidden(folder.cover!.id)
                  ? folder.cover!.thumbnail
                  : folderVideos.first.thumbnail),
          clipCount: folderVideos.length,
          path: folder.path,
          totalBytes: bytes,
          duration: _durationOf(folderVideos),
          updatedAt: folderVideos.first.createdAt,
        ),
      );
    }

    final likedVideos = [
      for (final video in library.videos)
        if (interactions.isLiked(video.id)) video,
    ];
    if (likedVideos.isNotEmpty) {
      final likedBytes = likedVideos.fold<int>(
        0,
        (sum, video) => sum + video.sizeBytes,
      );
      folders.add(
        FolderAlbum(
          id: 'liked',
          name: 'Liked Clips',
          statsLabel:
              '${formatClipCount(likedVideos.length)} · '
              '${formatBytes(likedBytes)}',
          cover:
              pickedCovers.imageFor('liked') ??
              _pickedCover(likedVideos, pickedCovers.videoIdFor('liked'))
                  ?.thumbnail ??
              likedVideos.first.thumbnail,
          clipCount: likedVideos.length,
          path: 'Liked collection',
          totalBytes: likedBytes,
          duration: _durationOf(likedVideos),
          updatedAt: likedVideos.first.createdAt,
          isLikedCollection: true,
        ),
      );
    }

    final visibleVideos = [
      for (final video in library.videos)
        if (!interactions.isHidden(video.id)) video,
    ];

    final sorted = _applySort(folders, _filter);
    final keepOpen =
        _openFolderId != null &&
        sorted.any((folder) => folder.id == _openFolderId);

    return FoldersState(
      selectedFilter: _filter,
      totalClipsLabel: formatClipCount(visibleVideos.length),
      folders: List.unmodifiable(sorted),
      selectedFolderId: keepOpen ? _openFolderId : null,
      gridView: _gridView,
    );
  }

  /// The clip the user picked as this folder's cover, if it is still in the
  /// folder. A deleted or hidden clip falls back to the automatic cover.
  GalleryVideo? _pickedCover(List<GalleryVideo> videos, String? videoId) {
    if (videoId == null) return null;
    for (final video in videos) {
      if (video.id == videoId) return video;
    }
    return null;
  }

  Duration _durationOf(List<GalleryVideo> videos) {
    return videos.fold(Duration.zero, (sum, video) => sum + video.duration);
  }

  List<FolderAlbum> _applySort(
    List<FolderAlbum> folders,
    FolderFilterMode mode,
  ) {
    final all = folders.where((folder) => folder.isAllVideos).toList();
    final liked = folders.where((folder) => folder.isLikedCollection).toList();
    final rest = folders
        .where((folder) => !folder.isAllVideos && !folder.isLikedCollection)
        .toList();

    int byName(FolderAlbum a, FolderAlbum b) =>
        a.name.toLowerCase().compareTo(b.name.toLowerCase());

    switch (mode) {
      case FolderFilterMode.all:
        rest.sort((a, b) {
          final byCount = b.clipCount.compareTo(a.clipCount);
          return byCount != 0 ? byCount : byName(a, b);
        });
      case FolderFilterMode.recent:
        rest.sort((a, b) {
          final byDate = b.updatedAt.compareTo(a.updatedAt);
          return byDate != 0 ? byDate : byName(a, b);
        });
      case FolderFilterMode.largest:
        rest.sort((a, b) {
          final byCount = b.clipCount.compareTo(a.clipCount);
          return byCount != 0 ? byCount : byName(a, b);
        });
    }

    return [...all, ...rest, ...liked];
  }

  void selectFilter(FolderFilterMode mode) {
    if (_filter == mode) return;
    _filter = mode;
    state = state.copyWith(
      selectedFilter: mode,
      folders: List.unmodifiable(_applySort(state.folders, mode)),
    );
  }

  /// Switches the album grid between covers and compact rows.
  void toggleView() {
    _gridView = !_gridView;
    state = state.copyWith(gridView: _gridView);
  }

  void openFolder(String folderId) {
    if (!state.folders.any((folder) => folder.id == folderId)) return;
    _openFolderId = folderId;
    state = state.copyWith(selectedFolderId: folderId);
  }

  void closeFolder() {
    _openFolderId = null;
    if (state.selectedFolderId == null) return;
    state = state.copyWith(selectedFolderId: null);
  }

  /// Opens the folder with [name]. Used by "Switch" pills on Home/Reels.
  bool openFolderByName(String name) {
    final normalized = name.trim().toLowerCase();
    String? folderId = switch (normalized) {
      'all' || 'all videos' => 'all',
      'liked' || 'liked clips' =>
        state.folders
            .where((folder) => folder.isLikedCollection)
            .firstOrNull
            ?.id,
      _ => null,
    };

    folderId =
        folderId ??
        state.folders
            .where((folder) => folder.name.trim().toLowerCase() == normalized)
            .firstOrNull
            ?.id;

    folderId ??= state.folders
        .where(
          (folder) =>
              folder.name.toLowerCase().contains(normalized) ||
              normalized.contains(folder.name.toLowerCase()),
        )
        .firstOrNull
        ?.id;

    if (folderId == null) return false;
    openFolder(folderId);
    return true;
  }
}

final foldersNotifierProvider = NotifierProvider<FoldersNotifier, FoldersState>(
  FoldersNotifier.new,
);
