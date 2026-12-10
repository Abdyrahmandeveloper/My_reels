import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_reels/features/library/domain/gallery_models.dart';
import 'package:my_reels/features/library/presentation/widgets/gallery_video_view.dart';
import 'package:photo_manager/photo_manager.dart';

/// Covers the "video does not open" paths of the player itself.
///
/// The demo library has no file, and a device clip cannot be read in a test, so
/// these runs are exactly the cases where the app has to stay usable: a poster
/// instead of a dead screen, no retry badge where it cannot be tapped, and no
/// endless retry loop that keeps the phone busy.

GalleryVideo _demoVideo({String id = 'demo-video'}) {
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

GalleryVideo _deviceVideo({String id = 'device-video'}) {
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
    entity: AssetEntity(id: id, typeInt: 2, width: 1080, height: 1920),
  );
}

Widget _host(Widget child) {
  return MaterialApp(
    home: Scaffold(backgroundColor: Colors.black, body: child),
  );
}

void main() {
  testWidgets('a clip without a file falls back to its poster', (tester) async {
    await tester.pumpWidget(
      _host(
        GalleryVideoView(
          video: _demoVideo(),
          alwaysContain: true,
          showRetryBadge: false,
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));

    expect(tester.takeException(), isNull);
    expect(find.text('Tap to retry'), findsNothing);
  });

  testWidgets('the story setup never shows a retry badge', (tester) async {
    await tester.pumpWidget(
      _host(
        GalleryVideoView(
          video: _deviceVideo(),
          active: true,
          paused: false,
          alwaysContain: true,
          showRetryBadge: false,
        ),
      ),
    );
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    expect(find.text('Tap to retry'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('reels can still tap the badge to retry', (tester) async {
    await tester.pumpWidget(
      _host(GalleryVideoView(video: _demoVideo(), fillScreen: true)),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Tap to retry'), findsOneWidget);

    // The badge goes away while the view tries again, then comes back when
    // the clip still cannot open.
    await tester.tap(find.text('Tap to retry'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.takeException(), isNull);
    expect(find.text('Tap to retry'), findsOneWidget);
  });

  testWidgets('a clip that cannot open keeps retrying, then stops when gone', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        GalleryVideoView(
          video: _deviceVideo(),
          alwaysContain: true,
          showRetryBadge: false,
        ),
      ),
    );
    // Long enough for the growing retry delays (0.4 + 0.8 + 1.6 + 3.2 s).
    for (var i = 0; i < 70; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(tester.takeException(), isNull);

    // Leaving the screen must cancel the retries, not leave them running.
    await tester.pumpWidget(_host(const SizedBox.shrink()));
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('switching the clip and going off screen do not throw', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(GalleryVideoView(video: _demoVideo(id: 'first'), active: true)),
    );
    await tester.pump(const Duration(milliseconds: 100));

    await tester.pumpWidget(
      _host(GalleryVideoView(video: _demoVideo(id: 'second'), active: true)),
    );
    await tester.pump(const Duration(milliseconds: 100));

    await tester.pumpWidget(
      _host(
        GalleryVideoView(
          video: _demoVideo(id: 'second'),
          active: false,
          autoLoad: false,
        ),
      ),
    );
    // The idle release runs 2.5 s after the clip left the screen.
    for (var i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 150));
    }
    expect(tester.takeException(), isNull);
  });
}
