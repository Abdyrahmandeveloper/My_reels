import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:my_reels/features/library/data/gallery_repository.dart';
import 'package:my_reels/features/library/domain/gallery_models.dart';
import 'package:photo_manager/photo_manager.dart';

enum LibraryStatus { idle, loading, ready, permissionDenied, error }

@immutable
class LibraryState {
  const LibraryState({
    required this.status,
    required this.progress,
    this.library,
    this.error,
    this.permission,
  });

  const LibraryState.idle()
    : status = LibraryStatus.idle,
      progress = GalleryScanProgress.idle,
      library = null,
      error = null,
      permission = null;

  final LibraryStatus status;
  final GalleryScanProgress progress;
  final GalleryLibrary? library;
  final Object? error;
  final GalleryPermissionOutcome? permission;

  bool get isLoading => status == LibraryStatus.loading;
  bool get isReady => status == LibraryStatus.ready;
  bool get isDemo => library?.isDemo ?? false;
  bool get isLimited => permission == GalleryPermissionOutcome.limited;

  LibraryState copyWith({
    LibraryStatus? status,
    GalleryScanProgress? progress,
    GalleryLibrary? library,
    Object? error,
    GalleryPermissionOutcome? permission,
  }) {
    return LibraryState(
      status: status ?? this.status,
      progress: progress ?? this.progress,
      library: library ?? this.library,
      error: error ?? this.error,
      permission: permission ?? this.permission,
    );
  }
}

final class LibraryNotifier extends Notifier<LibraryState> {
  final GalleryRepository _repository = GalleryRepository();
  int _loadToken = 0;

  @override
  LibraryState build() => const LibraryState.idle();

  Future<void> load({bool force = false}) async {
    if (state.isLoading) return;
    if (state.isReady && !force) return;

    final token = ++_loadToken;
    // A rescan keeps the clips the app already has. Emptying the library here
    // made every feed blank for a moment, and the Reels feed came back at the
    // first clip after a delete.
    state = LibraryState(
      status: LibraryStatus.loading,
      progress: GalleryScanProgress.idle,
      library: state.library,
      permission: state.permission,
    );

    final result = await _repository.load(
      onProgress: (progress) {
        if (token != _loadToken) return;
        state = state.copyWith(progress: progress);
      },
    );

    if (token != _loadToken) return;

    if (result.library != null) {
      state = LibraryState(
        status: LibraryStatus.ready,
        progress: GalleryScanProgress(
          stage: GalleryScanStage.done,
          label: 'Ready',
          completed: result.library!.videos.length,
          total: result.library!.videos.length,
          folderCount: result.library!.folders.length,
          discoveredFolders: [
            for (final folder in result.library!.folders)
              if (!folder.isAll) folder.name,
          ],
        ),
        library: result.library,
        permission: result.permission,
      );
      return;
    }

    if (result.error != null) {
      state = state.copyWith(status: LibraryStatus.error, error: result.error);
      return;
    }

    state = state.copyWith(
      status: LibraryStatus.permissionDenied,
      permission: result.permission,
    );
  }

  /// Lets the user pick additional albums when only limited access was given.
  Future<void> requestMore() async {
    try {
      await PhotoManager.presentLimited(type: RequestType.video);
    } catch (_) {
      // The platform picker may be unavailable; rescanning still works.
    }
    await load(force: true);
  }

  Future<void> openSettings() async {
    try {
      await PhotoManager.openSetting();
    } catch (_) {
      // Settings are unavailable on desktop; retrying is still possible.
    }
  }
}

final libraryProvider = NotifierProvider<LibraryNotifier, LibraryState>(
  LibraryNotifier.new,
);

/// All videos, newest first. Empty until the device scan finishes.
final galleryVideosProvider = Provider<List<GalleryVideo>>((ref) {
  return ref.watch(libraryProvider.select((s) => s.library?.videos)) ??
      const [];
});

final galleryFoldersProvider = Provider<List<GalleryFolder>>((ref) {
  return ref.watch(libraryProvider.select((s) => s.library?.folders)) ??
      const [];
});
