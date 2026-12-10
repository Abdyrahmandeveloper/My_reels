import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_reels/app.dart';

/// Drives the real story screen: it opens, it moves between clips and folders,
/// it never shows a retry badge over the video, and it stops at the ends.

Future<void> _bootApp(WidgetTester tester) async {
  tester.view.physicalSize = const Size(430, 884);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });

  await tester.pumpWidget(const ProviderScope(child: MyReelsApp()));
  for (var i = 0; i < 30; i++) {
    await tester.pump(const Duration(milliseconds: 150));
  }
  await tester.pumpAndSettle();

  await tester.tap(find.bySemanticsLabel('Home'));
  await tester.pumpAndSettle();
}

Future<void> _openFirstStory(WidgetTester tester) async {
  await tester.tap(find.bySemanticsLabel(RegExp('folder story')).first);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

Future<void> _swipe(WidgetTester tester, double dx) async {
  await tester.dragFrom(const Offset(215, 420), Offset(dx, 0));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

void main() {
  testWidgets('the story opens on the clip and never shows a retry badge', (
    tester,
  ) async {
    await _bootApp(tester);
    await _openFirstStory(tester);

    expect(find.text('1 / 6'), findsOneWidget);
    expect(find.text('Tap to retry'), findsNothing);
    expect(find.text('All Videos'), findsOneWidget);
  });

  testWidgets('a tap moves to the next clip, the left edge goes back', (
    tester,
  ) async {
    await _bootApp(tester);
    await _openFirstStory(tester);

    await tester.tapAt(const Offset(350, 420));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('2 / 6'), findsOneWidget);

    await tester.tapAt(const Offset(80, 420));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('1 / 6'), findsOneWidget);
  });

  testWidgets('a swipe changes the folder, the other way comes back', (
    tester,
  ) async {
    await _bootApp(tester);
    await _openFirstStory(tester);

    await _swipe(tester, -320);
    expect(find.text('1 / 2'), findsOneWidget);
    expect(find.text('Camera'), findsAtLeastNWidgets(1));

    await _swipe(tester, 320);
    expect(find.text('1 / 6'), findsOneWidget);
    expect(find.text('All Videos'), findsAtLeastNWidgets(1));
  });

  testWidgets('swiping past the last folder stays on the last folder', (
    tester,
  ) async {
    await _bootApp(tester);
    await _openFirstStory(tester);

    // Demo library: All Videos, Camera, Trips, Screen Recordings, Downloads.
    for (var i = 0; i < 4; i++) {
      await _swipe(tester, -320);
    }
    expect(find.text('Downloads'), findsAtLeastNWidgets(1));

    await _swipe(tester, -320);
    expect(find.text('Downloads'), findsAtLeastNWidgets(1));
    expect(find.text('1 / 1'), findsOneWidget);

    await _swipe(tester, 320);
    expect(find.text('Screen Recordings'), findsAtLeastNWidgets(1));
  });

  testWidgets('the close button returns to the screen behind the story', (
    tester,
  ) async {
    await _bootApp(tester);
    await _openFirstStory(tester);

    await tester.tap(find.bySemanticsLabel('Close story viewer'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Tap to retry'), findsNothing);
    expect(find.bySemanticsLabel(RegExp('folder story')), findsWidgets);
  });
}
