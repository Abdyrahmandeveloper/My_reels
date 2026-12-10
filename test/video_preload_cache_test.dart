import 'package:flutter_test/flutter_test.dart';
import 'package:my_reels/features/library/domain/gallery_models.dart';
import 'package:my_reels/features/library/presentation/video_preload_cache.dart';
import 'package:photo_manager/photo_manager.dart';

/// These tests protect the video that "does not open": the cache must never
/// keep a clip stuck, and it must never wait forever for a player that is not
/// coming.

GalleryVideo _video(String id, {AssetEntity? entity}) {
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
    entity: entity,
  );
}

void main() {
  final cache = VideoPreloadCache.instance;

  setUp(cache.clear);

  test('an empty cache hands out nothing', () async {
    expect(cache.isReady('cam0'), isFalse);
    expect(cache.take('cam0'), isNull);
    expect(await cache.takeOrWait('cam0'), isNull);
  });

  test('a clip without a file is never cached', () async {
    final demo = _video('demo0');
    expect(demo.isPlayable, isFalse);
    await cache.preload(demo);
    expect(cache.isReady('demo0'), isFalse);
  });

  test('takeOrWait does not wait when nothing is opening the clip', () async {
    final watch = Stopwatch()..start();
    final result = await cache.takeOrWait(
      'unknown',
      timeout: const Duration(milliseconds: 300),
    );
    watch.stop();
    expect(result, isNull);
    expect(watch.elapsedMilliseconds, lessThan(250));
  });

  test('a clip that fails to open is not left in the cache', () async {
    // A device clip needs the gallery plugin. In a test the file cannot be
    // read, so this is the exact "player could not open" path of the app.
    final device = _video(
      'device0',
      entity: AssetEntity(id: 'device0', typeInt: 2, width: 1080, height: 1920),
    );
    expect(device.isPlayable, isTrue);

    await cache.preload(device);
    expect(cache.isReady('device0'), isFalse);

    // The clip must not be stuck "in flight" either: a later page asking for it
    // has to get an answer at once instead of waiting for the timeout.
    final watch = Stopwatch()..start();
    final result = await cache.takeOrWait(
      'device0',
      timeout: const Duration(milliseconds: 300),
    );
    watch.stop();
    expect(result, isNull);
    expect(watch.elapsedMilliseconds, lessThan(250));
  });

  test('forget and clear are safe on unknown clips', () async {
    await cache.forget('nothing');
    await cache.clear();
    await cache.clear();
    expect(cache.isReady('nothing'), isFalse);
  });
}
