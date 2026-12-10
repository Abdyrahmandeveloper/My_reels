import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_reels/core/storage/local_store.dart';
import 'package:my_reels/features/folders/presentation/folder_cover_notifier.dart';
import 'package:my_reels/features/library/domain/gallery_models.dart';
import 'package:photo_manager/photo_manager.dart';

/// Protects the folder avatar: stored values from an older app version, a clip
/// that was deleted, and a photo that the device did not return yet must all
/// fall back to the automatic cover instead of a broken or empty avatar.

GalleryVideo _video(String id) {
  return GalleryVideo(
    id: id,
    fileName: '$id.mp4',
    folderIds: const ['cam'],
    folderName: 'Camera',
    folderPath: 'device/cam',
    createdAt: DateTime(2026, 12, 1),
    duration: const Duration(seconds: 10),
    width: 1080,
    height: 1920,
    sizeBytes: 1024,
    assetPath: 'assets/images/post_bigsur.png',
  );
}

GalleryLibrary _library(List<GalleryVideo> videos) {
  return GalleryLibrary(
    folders: [
      GalleryFolder(
        id: 'cam',
        name: 'Camera',
        path: 'device/cam',
        videoCount: videos.length,
        totalBytes: 1024,
        updatedAt: DateTime(2026, 12, 1),
      ),
    ],
    videos: videos,
    scannedAt: DateTime(2026, 12, 10),
  );
}

void main() {
  setUp(LocalStore.instance.clear);

  test('an older saved value without a tag counts as a clip', () {
    const state = FolderCoverState(coverByFolder: {'cam': 'cam1'});
    expect(state.videoIdFor('cam'), 'cam1');
    expect(state.imageIdFor('cam'), isNull);
  });

  test('a photo cover is not read as a clip', () {
    const state = FolderCoverState(coverByFolder: {'cam': 'i:photo-9'});
    expect(state.videoIdFor('cam'), isNull);
    expect(state.imageIdFor('cam'), 'photo-9');
  });

  test('a tagged clip cover is read without the tag', () {
    const state = FolderCoverState(coverByFolder: {'cam': 'v:cam2'});
    expect(state.videoIdFor('cam'), 'cam2');
  });

  test('a deleted clip leaves the folder on its automatic cover', () {
    final library = _library([_video('cam1')]);
    const covers = FolderCoverState(coverByFolder: {'cam': 'v:gone'});
    expect(resolvedFolderCovers(library, covers), isEmpty);
  });

  test('a photo cover wins over a clip cover', () {
    final library = _library([_video('cam1')]);
    final photo = AssetEntity(id: 'photo-1', typeInt: 1, width: 10, height: 10);
    final covers = FolderCoverState(
      coverByFolder: const {'cam': 'i:photo-1'},
      imageByFolder: {'cam': MediaImage.device(photo)},
    );
    expect(resolvedFolderCovers(library, covers)['cam']?.entity?.id, 'photo-1');
  });

  test('a photo that is not read yet falls back to the clip', () {
    final library = _library([_video('cam1')]);
    const covers = FolderCoverState(coverByFolder: {'cam': 'i:photo-1'});
    expect(resolvedFolderCovers(library, covers), isEmpty);
  });

  test('picking and clearing a clip cover is stored and read back', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final notifier = container.read(folderCoverProvider.notifier);
    notifier.setCover('cam', 'cam1');
    expect(container.read(folderCoverProvider).videoIdFor('cam'), 'cam1');

    notifier.clearCover('cam');
    expect(container.read(folderCoverProvider).hasCover('cam'), isFalse);
  });

  test('picking a photo drops the older clip cover of that folder', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final notifier = container.read(folderCoverProvider.notifier);
    notifier.setCover('cam', 'cam1');
    notifier.setImageCover(
      'cam',
      AssetEntity(id: 'photo-1', typeInt: 1, width: 10, height: 10),
    );
    final state = container.read(folderCoverProvider);
    expect(state.videoIdFor('cam'), isNull);
    expect(state.imageIdFor('cam'), 'photo-1');
    expect(state.imageFor('cam')?.entity?.id, 'photo-1');
  });
}
