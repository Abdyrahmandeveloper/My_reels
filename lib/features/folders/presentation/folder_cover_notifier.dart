import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:my_reels/core/storage/local_store.dart';
import 'package:my_reels/features/library/domain/gallery_models.dart';

/// Folder covers the user picked by hand, as folder id -> clip id.
///
/// A folder normally shows its newest clip. This store only holds the folders
/// where the user said "show this clip instead", so the automatic cover stays
/// the default.
@immutable
class FolderCoverState {
  const FolderCoverState({this.coverByFolder = const {}});

  final Map<String, String> coverByFolder;

  String? videoIdFor(String folderId) => coverByFolder[folderId];
}

final class FolderCoverNotifier extends Notifier<FolderCoverState> {
  static const String _key = 'prefs.folderCovers';

  @override
  FolderCoverState build() {
    return FolderCoverState(
      coverByFolder: LocalStore.instance.readStringMap(_key),
    );
  }

  void setCover(String folderId, String videoId) {
    if (state.coverByFolder[folderId] == videoId) return;
    final next = {...state.coverByFolder, folderId: videoId};
    state = FolderCoverState(coverByFolder: next);
    LocalStore.instance.write(_key, next);
  }

  /// Back to the automatic cover: the newest clip of the folder.
  void clearCover(String folderId) {
    if (!state.coverByFolder.containsKey(folderId)) return;
    final next = {...state.coverByFolder}..remove(folderId);
    state = FolderCoverState(coverByFolder: next);
    LocalStore.instance.write(_key, next);
  }
}

final folderCoverProvider =
    NotifierProvider<FolderCoverNotifier, FolderCoverState>(
      FolderCoverNotifier.new,
    );

/// Resolves every picked cover to the thumbnail of its clip, as a map of
/// folder id to image. One pass over the library keeps screens that draw many
/// folders cheap, and a clip that is gone is simply left out so the caller
/// falls back to the automatic cover.
Map<String, MediaImage> resolvedFolderCovers(
  GalleryLibrary library,
  Map<String, String> covers,
) {
  if (covers.isEmpty) return const <String, MediaImage>{};
  final videosById = <String, GalleryVideo>{
    for (final video in library.videos) video.id: video,
  };
  final result = <String, MediaImage>{};
  for (final entry in covers.entries) {
    final video = videosById[entry.value];
    if (video != null) result[entry.key] = video.thumbnail;
  }
  return result;
}
