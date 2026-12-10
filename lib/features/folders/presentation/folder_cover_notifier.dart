import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:my_reels/core/storage/local_store.dart';
import 'package:my_reels/features/library/domain/gallery_models.dart';
import 'package:photo_manager/photo_manager.dart';

/// Stored cover values have a type tag so a folder can use either one of its
/// clips or a photo from the gallery as its avatar.
const String folderCoverVideoPrefix = 'v:';
const String folderCoverImagePrefix = 'i:';

/// Folder covers the user picked by hand, as folder id -> stored cover id.
///
/// A folder normally shows its newest clip. This store only holds the folders
/// where the user said "show this clip instead", so the automatic cover stays
/// the default. An older saved value without a type tag is read as a clip.
@immutable
class FolderCoverState {
  const FolderCoverState({
    this.coverByFolder = const {},
    this.imageByFolder = const {},
  });

  final Map<String, String> coverByFolder;

  /// Resolved gallery photos for the folders whose cover is a photo. Photos
  /// have to be read from the device, so they arrive a moment after start.
  final Map<String, MediaImage> imageByFolder;

  bool hasCover(String folderId) => coverByFolder.containsKey(folderId);

  /// The clip id when this folder's cover is one of its clips.
  String? videoIdFor(String folderId) {
    final raw = coverByFolder[folderId];
    if (raw == null || raw.startsWith(folderCoverImagePrefix)) return null;
    return raw.startsWith(folderCoverVideoPrefix)
        ? raw.substring(folderCoverVideoPrefix.length)
        : raw;
  }

  /// The gallery photo id when this folder's cover is a photo.
  String? imageIdFor(String folderId) {
    final raw = coverByFolder[folderId];
    if (raw == null || !raw.startsWith(folderCoverImagePrefix)) return null;
    return raw.substring(folderCoverImagePrefix.length);
  }

  /// The photo of this folder's cover, once it has been read.
  MediaImage? imageFor(String folderId) => imageByFolder[folderId];

  FolderCoverState copyWith({
    Map<String, String>? coverByFolder,
    Map<String, MediaImage>? imageByFolder,
  }) {
    return FolderCoverState(
      coverByFolder: coverByFolder ?? this.coverByFolder,
      imageByFolder: imageByFolder ?? this.imageByFolder,
    );
  }
}

final class FolderCoverNotifier extends Notifier<FolderCoverState> {
  static const String _key = 'prefs.folderCovers';

  bool _disposed = false;

  @override
  FolderCoverState build() {
    ref.onDispose(() => _disposed = true);
    final stored = LocalStore.instance.readStringMap(_key);
    final state = FolderCoverState(coverByFolder: stored);
    // Photos are device assets: read them now so every screen that draws the
    // folder shows the picked picture a moment after the app opens.
    _resolveStoredImages(state);
    return state;
  }

  void _resolveStoredImages(FolderCoverState state) {
    final pending = <String, String>{};
    for (final folderId in state.coverByFolder.keys) {
      final imageId = state.imageIdFor(folderId);
      if (imageId != null) pending[folderId] = imageId;
    }
    if (pending.isEmpty) return;

    Future<void>(() async {
      final resolved = <String, MediaImage>{};
      for (final entry in pending.entries) {
        try {
          final entity = await AssetEntity.fromId(entry.value);
          if (entity != null) resolved[entry.key] = MediaImage.device(entity);
        } catch (error) {
          debugPrint('FolderCover: could not read photo ${entry.value} ($error)');
        }
      }
      if (_disposed || resolved.isEmpty) return;
      this.state = this.state.copyWith(
        imageByFolder: {...this.state.imageByFolder, ...resolved},
      );
    });
  }

  void setCover(String folderId, String videoId) {
    if (state.videoIdFor(folderId) == videoId) return;
    final next = {
      ...state.coverByFolder,
      folderId: '$folderCoverVideoPrefix$videoId',
    };
    state = state.copyWith(
      coverByFolder: next,
      imageByFolder: {...state.imageByFolder}..remove(folderId),
    );
    LocalStore.instance.write(_key, next);
  }

  /// Uses one photo from the gallery as the folder avatar.
  void setImageCover(String folderId, AssetEntity entity) {
    final next = {
      ...state.coverByFolder,
      folderId: '$folderCoverImagePrefix${entity.id}',
    };
    state = state.copyWith(
      coverByFolder: next,
      imageByFolder: {...state.imageByFolder, folderId: MediaImage.device(entity)},
    );
    LocalStore.instance.write(_key, next);
  }

  /// Back to the automatic cover: the newest clip of the folder.
  void clearCover(String folderId) {
    if (!state.coverByFolder.containsKey(folderId)) return;
    final next = {...state.coverByFolder}..remove(folderId);
    state = state.copyWith(
      coverByFolder: next,
      imageByFolder: {...state.imageByFolder}..remove(folderId),
    );
    LocalStore.instance.write(_key, next);
  }
}

final folderCoverProvider =
    NotifierProvider<FolderCoverNotifier, FolderCoverState>(
      FolderCoverNotifier.new,
    );

/// Resolves every picked cover to an image, as a map of folder id to image.
/// A photo cover wins over a clip cover, and a clip that is gone is simply
/// left out so the caller falls back to the automatic cover.
Map<String, MediaImage> resolvedFolderCovers(
  GalleryLibrary library,
  FolderCoverState covers,
) {
  if (covers.coverByFolder.isEmpty) return const <String, MediaImage>{};
  Map<String, GalleryVideo>? videosById;
  final result = <String, MediaImage>{};
  for (final folderId in covers.coverByFolder.keys) {
    final image = covers.imageFor(folderId);
    if (image != null) {
      result[folderId] = image;
      continue;
    }
    final videoId = covers.videoIdFor(folderId);
    if (videoId == null) continue;
    videosById ??= <String, GalleryVideo>{
      for (final video in library.videos) video.id: video,
    };
    final video = videosById[videoId];
    if (video != null) result[folderId] = video.thumbnail;
  }
  return result;
}
