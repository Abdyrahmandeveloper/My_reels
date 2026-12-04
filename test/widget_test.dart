import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_reels/app.dart';
import 'package:my_reels/core/icons/material_symbols.dart';

void main() {
  testWidgets('Scans the gallery, then browses folders and folder-only reels', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(430, 884);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(const ProviderScope(child: MyReelsApp()));

    // The first frame shows the step-by-step scan UI.
    await tester.pump();
    expect(
      find.textContaining('Preparing your library'),
      findsOneWidget,
    );

    // Let the demo scan (folders, videos, transition) finish.
    for (var i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 150));
    }
    await tester.pumpAndSettle();

    // --- Home ---
    expect(find.text('My Reels'), findsOneWidget);
    expect(find.text('All Videos'), findsAtLeastNWidgets(1));
    expect(find.text('Camera'), findsAtLeastNWidgets(1));
    expect(find.text('Trips'), findsAtLeastNWidgets(1));
    expect(find.text('Switch'), findsAtLeastNWidgets(1));
    // The caption sits just below the fold on a 430x884 phone.
    expect(
      find.text('Morning_Swell_1080p.mp4', skipOffstage: false),
      findsOneWidget,
    );

    await tester.tap(find.bySemanticsLabel('Like video').first);
    await tester.pump();
    expect(find.byIcon(MaterialSymbols.favoriteFilled), findsAtLeastNWidgets(1));

    // --- Saved reflects the real like ---
    await tester.tap(find.bySemanticsLabel('Saved Clips'));
    await tester.pumpAndSettle();
    expect(find.text('Saved'), findsOneWidget);
    expect(find.text('1 clip'), findsOneWidget);
    expect(find.text('00:42'), findsOneWidget);

    // --- Folders ---
    await tester.tap(find.bySemanticsLabel('Folders'));
    await tester.pumpAndSettle();
    expect(find.text('Folders'), findsOneWidget);
    expect(find.text('All Folders'), findsOneWidget);
    expect(find.text('Recently Updated'), findsOneWidget);
    expect(find.text('Most Clips'), findsOneWidget);
    expect(find.text('Camera'), findsOneWidget);
    expect(find.text('Trips'), findsOneWidget);
    expect(find.text('Screen Recordings'), findsOneWidget);
    expect(find.text('Downloads'), findsOneWidget);
    expect(find.text('6 clips'), findsAtLeastNWidgets(1));

    // Open the Camera album.
    await tester.tap(find.text('Camera'));
    await tester.pumpAndSettle();
    expect(find.text('Play Reels'), findsOneWidget);
    expect(find.text('Shuffle'), findsOneWidget);
    expect(find.text('2'), findsOneWidget); // clip count stat

    // Folder-only playback: only Camera clips are in the feed.
    await tester.tap(find.text('Play Reels'));
    await tester.pumpAndSettle();
    expect(find.text('Camera'), findsAtLeastNWidgets(1));
    expect(find.text('All Videos'), findsNothing);
    expect(find.text('Morning_Swell_1080p.mp4 · Nov 25, 2026'), findsOneWidget);
    expect(find.text('No videos in this folder'), findsNothing);

    // Shuffle keeps the folder scope.
    await tester.tap(find.text('Shuffle'));
    await tester.pumpAndSettle();
    expect(find.text('Camera'), findsAtLeastNWidgets(1));
    expect(find.text('All Videos'), findsNothing);

    // --- Search indexes real clips and folders ---
    await tester.tap(find.bySemanticsLabel('Search'));
    await tester.pumpAndSettle();
    expect(find.text('Search #tags, folders, dates...'), findsOneWidget);
    expect(find.text('All'), findsOneWidget);
    expect(find.text('Camera'), findsAtLeastNWidgets(1));
    expect(find.text('00:42'), findsAtLeastNWidgets(1));

    await tester.enterText(find.byType(TextField), 'tokyo');
    await tester.pumpAndSettle();
    expect(find.text('00:31'), findsOneWidget);
    expect(find.text('00:42'), findsNothing);

    await tester.tap(find.bySemanticsLabel('Clear search'));
    await tester.pumpAndSettle();
    expect(find.text('00:42'), findsAtLeastNWidgets(1));
  });
}
