import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:my_reels/features/folders/domain/folders_models.dart';

const List<FolderAlbum> _initialFolders = [
  FolderAlbum(
    id: 'all',
    name: 'All Videos',
    statsLabel: '148 clips · 1.8 GB',
    coverAsset: 'assets/images/post_bigsur.png',
    clipCount: 148,
    isActive: true,
  ),
  FolderAlbum(
    id: 'camera',
    name: 'Camera',
    statsLabel: '64 clips · 920 MB',
    coverAsset: 'assets/images/folder_camera.png',
    clipCount: 64,
  ),
  FolderAlbum(
    id: 'trips',
    name: 'Trips',
    statsLabel: '37 clips · 540 MB',
    coverAsset: 'assets/images/folder_trips.png',
    clipCount: 37,
  ),
  FolderAlbum(
    id: 'screen_rec',
    name: 'Screen Recordings',
    statsLabel: '29 clips · 215 MB',
    coverAsset: 'assets/images/folder_screen_rec.png',
    clipCount: 29,
  ),
  FolderAlbum(
    id: 'downloads',
    name: 'Downloads',
    statsLabel: '18 clips · 165 MB',
    coverAsset: 'assets/images/folder_downloads.png',
    clipCount: 18,
  ),
  FolderAlbum(
    id: 'liked',
    name: 'Liked Clips',
    statsLabel: '12 clips · 142 MB',
    coverAsset: 'assets/images/post_tokyo.png',
    clipCount: 12,
    isLikedCollection: true,
  ),
];

final class FoldersNotifier extends Notifier<FoldersState> {
  @override
  FoldersState build() {
    return const FoldersState(
      selectedFilter: FolderFilterMode.all,
      totalClipsLabel: '148 clips',
      folders: _initialFolders,
    );
  }

  void selectFilter(FolderFilterMode mode) {
    if (state.selectedFilter == mode) return;
    state = state.copyWith(selectedFilter: mode);
  }

  void selectActiveFolder(String folderId) {
    state = state.copyWith(
      folders: [
        for (final folder in state.folders)
          folder.copyWith(isActive: folder.id == folderId),
      ],
    );
  }
}

final foldersNotifierProvider =
    NotifierProvider<FoldersNotifier, FoldersState>(FoldersNotifier.new);
