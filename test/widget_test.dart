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
    expect(find.textContaining('Preparing your library'), findsOneWidget);

    // Let the demo scan (folders, videos, transition) finish.
    for (var i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 150));
    }
    await tester.pumpAndSettle();

    // The app opens on Reels now, with a plain "My Reels" title. The filter
    // row stays folded away so the clip gets the whole screen; the bar next to
    // the title opens it and folds it back.
    expect(find.text('My Reels'), findsAtLeastNWidgets(1));
    expect(find.text('All folders'), findsNothing);
    await tester.tap(find.bySemanticsLabel('Show feed filters'));
    await tester.pumpAndSettle();
    expect(find.text('All folders'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Hide feed filters'));
    await tester.pumpAndSettle();
    expect(find.text('All folders'), findsNothing);
    await tester.tap(find.bySemanticsLabel('Show feed filters'));
    await tester.pumpAndSettle();
    expect(find.text('All folders'), findsOneWidget);
    expect(find.text('Morning_Swell_1080p.mp4 · Nov 25, 2026'), findsOneWidget);

    // A single tap pauses the clip and the badge offers resume; tapping again
    // resumes it. Taps never change the like state.
    await tester.tapAt(const Offset(215, 360));
    await tester.pump(const Duration(milliseconds: 120));
    expect(find.byIcon(MaterialSymbols.playArrow), findsOneWidget);

    await tester.tapAt(const Offset(215, 360));
    await tester.pump(const Duration(milliseconds: 120));
    expect(find.byIcon(MaterialSymbols.playArrow), findsNothing);
    expect(find.byIcon(MaterialSymbols.favoriteFilled), findsNothing);

    // Liking happens only through the action rail.
    await tester.tap(find.bySemanticsLabel('Like video'));
    await tester.pump(const Duration(milliseconds: 120));
    expect(
      find.byIcon(MaterialSymbols.favoriteFilled),
      findsAtLeastNWidgets(1),
    );

    // The feed keeps its page when the user visits another tab and comes back.
    final pageView = tester.widget<PageView>(find.byType(PageView));
    final pageController = pageView.controller;
    await tester.fling(find.byType(PageView), const Offset(0, -600), 1400);
    await tester.pumpAndSettle();
    final savedPage = pageController?.page;
    expect(savedPage, greaterThan(0));

    // --- Home ---
    await tester.tap(find.bySemanticsLabel('Home'));
    await tester.pumpAndSettle();
    expect(find.text('My Reels'), findsAtLeastNWidgets(1));
    expect(find.text('Camera'), findsAtLeastNWidgets(1));
    expect(find.text('Trips'), findsAtLeastNWidgets(1));
    expect(find.text('Switch'), findsAtLeastNWidgets(1));
    // The caption sits just below the fold on a 430x884 phone.
    expect(
      find.text('Morning_Swell_1080p.mp4', skipOffstage: false),
      findsOneWidget,
    );

    await tester.tap(find.bySemanticsLabel('Reels Feed'));
    await tester.pumpAndSettle();
    expect(pageController?.page, savedPage);
    await tester.tap(find.bySemanticsLabel('Home'));
    await tester.pumpAndSettle();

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

    // The two buttons in the folders header do something: the first swaps the
    // album layout, the second opens the sort sheet.
    await tester.tap(find.bySemanticsLabel('Switch to list view'));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Switch to grid view'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Switch to grid view'));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Switch to list view'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Sort folders'));
    await tester.pumpAndSettle();
    expect(find.text('Choose how your albums are ordered'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Close').last);
    await tester.pumpAndSettle();
    expect(find.text('Choose how your albums are ordered'), findsNothing);

    // Open the Camera album.
    await tester.tap(find.text('Camera'));
    await tester.pumpAndSettle();
    expect(find.text('Play Reels'), findsOneWidget);
    expect(find.text('Shuffle'), findsOneWidget);
    expect(find.text('2'), findsOneWidget); // clip count stat

    // Back from the folder profile returns to the Folders tab it came from.
    await tester.tap(find.bySemanticsLabel('Go back'));
    await tester.pumpAndSettle();
    expect(find.text('Folders'), findsOneWidget);
    expect(find.text('Play Reels'), findsNothing);

    await tester.tap(find.text('Camera'));
    await tester.pumpAndSettle();

    // Folder-only playback: only Camera clips are in the feed.
    await tester.tap(find.text('Play Reels'));
    await tester.pumpAndSettle();
    expect(find.text('Camera'), findsAtLeastNWidgets(1));
    expect(find.text('Morning_Swell_1080p.mp4 · Nov 25, 2026'), findsOneWidget);
    expect(find.text('No videos in this folder'), findsNothing);

    // Opening a profile from Reels and going back returns to Reels, not Folders.
    await tester.tap(find.bySemanticsLabel('Open Camera folder profile').first);
    await tester.pumpAndSettle();
    expect(find.text('Play Reels'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Go back'));
    await tester.pumpAndSettle();
    expect(find.text('Play Reels'), findsNothing);
    expect(find.text('Camera'), findsAtLeastNWidgets(1));

    // Shuffle keeps the folder scope.
    await tester.tap(find.text('Shuffle'));
    await tester.pumpAndSettle();
    expect(find.text('Camera'), findsAtLeastNWidgets(1));
    expect(find.text('All folders'), findsOneWidget);

    // --- Search opens from the folder profile with the keyboard focused ---
    await tester.tap(find.bySemanticsLabel('Open Camera folder profile').first);
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Search in Camera folder'));
    await tester.pumpAndSettle();
    expect(find.text('Search #tags, folders, dates...'), findsOneWidget);
    final searchField = tester.widget<TextField>(find.byType(TextField));
    expect(searchField.focusNode?.hasFocus, isTrue);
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

    // --- The feed can be restricted to hand-picked folders ---
    await tester.tap(find.bySemanticsLabel('Reels Feed'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('All folders'));
    await tester.pumpAndSettle();
    expect(find.text('Feed folders'), findsOneWidget);
    // Target the switch inside the sheet: other tabs kept alive behind it can
    // also render a folder called "Trips".
    await tester.tap(find.bySemanticsLabel('Include Trips in feed'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Close').last);
    await tester.pumpAndSettle();
    expect(find.text('1 folder'), findsOneWidget);
    expect(find.text('Morning_Swell_1080p.mp4 · Nov 25, 2026'), findsNothing);
  });
}
