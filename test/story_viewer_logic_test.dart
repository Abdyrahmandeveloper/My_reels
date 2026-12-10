import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_reels/core/storage/local_store.dart';
import 'package:my_reels/features/folders/presentation/folder_cover_notifier.dart';
import 'package:my_reels/features/library/domain/gallery_models.dart';
import 'package:my_reels/features/library/presentation/interactions_notifier.dart';
import 'package:my_reels/features/library/presentation/library_notifier.dart';
import 'package:my_reels/features/library/presentation/library_prefs_notifier.dart';
import 'package:my_reels/features/story_viewer/presentation/story_viewer_notifier.dart';
import 'package:photo_manager/photo_manager.dart';

/// Checks the story rules without a phone: which clips a folder shows, how the
/// viewer moves between clips and folders, and where it stops at the ends.
///
/// The tests use the built-in demo library, so no device and no gallery plugin
/// is needed. Its folders are Camera, Trips, Screen Recordings and Downloads.
ProviderContainer _container() {
  final container = ProviderContainer();
  addTearDown(container.dispose);
  return container;
}

Future<ProviderContainer> _scannedContainer() async {
  final container = _container();
  await container.read(libraryProvider.notifier).load();
  expect(container.read(libraryProvider).library, isNotNull);
  return container;
}

StoryViewerState _open(ProviderContainer container, String folderId) {
  container.read(storyViewerProvider.notifier).openFolder(folderId);
  return container.read(storyViewerProvider);
}

String _singleClipFolder(ProviderContainer container) {
  final library = container.read(libraryProvider).library!;
  for (final folder in library.folders) {
    if (folder.isAll || folder.isLiked) continue;
    if (library.videosIn(folder.id).length == 1) return folder.id;
  }
  fail('The demo library has no folder with a single clip');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(LocalStore.instance.clear);

  test('an empty library never opens a story', () {
    final container = _container();
    final state = _open(container, 'demo_camera');
    expect(state.sets, isEmpty);
    expect(state.currentSet, isNull);
    expect(state.currentClip, isNull);
  });

  test('the story opens on the folder the user tapped', () async {
    final container = await _scannedContainer();
    final state = _open(container, 'demo_trips');
    expect(state.currentSet?.folderId, 'demo_trips');
    expect(state.currentSet?.title, 'Trips');
    expect(state.clipIndex, 0);
    expect(state.isPaused, isFalse);
  });

  test('an unknown folder id falls back to the first story', () async {
    final container = await _scannedContainer();
    final state = _open(container, 'does-not-exist');
    expect(state.setIndex, 0);
    expect(state.currentSet?.folderId, 'all');
  });

  test('every folder story is newest first and within the clip limit', () async {
    final container = await _scannedContainer();
    final state = _open(container, 'all');
    for (final set in state.sets) {
      expect(set.clips.length, lessThanOrEqualTo(storyClipLimit));
      expect(set.clips, isNotEmpty);
      for (var i = 1; i < set.clips.length; i++) {
        expect(
          set.clips[i - 1].capturedAt.isNotEmpty,
          isTrue,
          reason: 'Every clip needs a date label in the footer',
        );
      }
    }
    final dates = [
      for (final clip in state.sets.first.clips) clip.video!.createdAt,
    ];
    for (var i = 1; i < dates.length; i++) {
      expect(dates[i - 1].isAfter(dates[i]), isTrue);
    }
  });

  test('a hidden folder is not part of the story', () async {
    final container = await _scannedContainer();
    container.read(libraryPrefsProvider.notifier).toggleFolder('demo_trips');
    final state = _open(container, 'demo_trips');
    expect(state.sets.map((set) => set.folderId), isNot(contains('demo_trips')));
    expect(state.currentSet?.folderId, 'all');
  });

  test('a hidden clip is skipped', () async {
    final container = await _scannedContainer();
    final library = container.read(libraryProvider).library!;
    final camera = library.videosIn('demo_camera');
    final hidden = sortGalleryVideos(camera, newestFirst: true).first;
    container.read(interactionsProvider.notifier).hide(hidden.id);

    final state = _open(container, 'demo_camera');
    final ids = state.currentSet!.clips.map((clip) => clip.id);
    expect(ids, isNot(contains(hidden.id)));
    expect(ids.length, camera.length - 1);
  });

  test('nextClip walks every clip, then reports the end once', () async {
    final container = await _scannedContainer();
    final notifier = container.read(storyViewerProvider.notifier);
    final total = _open(container, 'all').sets.fold<int>(
      0,
      (sum, set) => sum + set.clips.length,
    );
    var steps = 0;
    while (!notifier.nextClip()) {
      steps++;
      expect(steps, lessThan(total + 1));
    }
    expect(steps, total - 1);
    // The last clip finishes again: there is still no more story.
    expect(notifier.nextClip(), isTrue);
  });

  test('nextSet does nothing on the last folder', () async {
    final container = await _scannedContainer();
    final notifier = container.read(storyViewerProvider.notifier);
    final opened = _open(container, 'all');
    while (notifier.nextSet()) {
      // Walk to the last folder.
    }
    final last = container.read(storyViewerProvider);
    expect(last.setIndex, last.sets.length - 1);
    expect(opened.sets.isNotEmpty, isTrue);
    expect(notifier.nextSet(), isFalse);
    expect(container.read(storyViewerProvider).setIndex, last.setIndex);
    expect(container.read(storyViewerProvider).clipIndex, 0);
  });

  test('previousSet does nothing on the first folder', () async {
    final container = await _scannedContainer();
    final notifier = container.read(storyViewerProvider.notifier);
    _open(container, 'all');
    expect(notifier.previousSet(), isFalse);
    expect(container.read(storyViewerProvider).setIndex, 0);
  });

  test('previousClip on the very first clip restarts instead of closing', () async {
    final container = await _scannedContainer();
    final notifier = container.read(storyViewerProvider.notifier);
    _open(container, 'all');
    expect(notifier.previousClip(), isFalse);
    final state = container.read(storyViewerProvider);
    expect(state.setIndex, 0);
    expect(state.clipIndex, 0);
  });

  test('deleting the only clip of a folder drops that folder', () async {
    final container = await _scannedContainer();
    final notifier = container.read(storyViewerProvider.notifier);
    final folderId = _singleClipFolder(container);
    final opened = _open(container, folderId);
    expect(opened.currentSet!.clips.length, 1);

    expect(notifier.deleteCurrentClip(), isFalse);
    final state = container.read(storyViewerProvider);
    expect(state.sets.map((set) => set.folderId), isNot(contains(folderId)));
    expect(state.setIndex, lessThan(state.sets.length));
    expect(state.currentSet, isNotNull);
    expect(state.currentClip, isNotNull);
  });

  test('a picked photo becomes the folder avatar', () async {
    final container = await _scannedContainer();
    final photo = AssetEntity(id: 'photo-1', typeInt: 1, width: 400, height: 400);
    container.read(folderCoverProvider.notifier).setImageCover(
      'demo_camera',
      photo,
    );
    final state = _open(container, 'demo_camera');
    expect(state.currentSet!.avatar.entity?.id, 'photo-1');
  });

  test('a picked clip becomes the folder avatar', () async {
    final container = await _scannedContainer();
    final library = container.read(libraryProvider).library!;
    final clip = library.videosIn('demo_camera').first;
    container.read(folderCoverProvider.notifier).setCover('demo_camera', clip.id);
    final state = _open(container, 'demo_camera');
    expect(state.currentSet!.avatar, clip.thumbnail);
  });
}
