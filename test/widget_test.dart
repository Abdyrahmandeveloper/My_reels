import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_reels/app.dart';
import 'package:my_reels/core/icons/material_symbols.dart';

void main() {
  testWidgets('Home, Search, and Folders screens match ReelVault HTML layouts',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(430, 884);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      const ProviderScope(
        child: MyReelsApp(),
      ),
    );
    await tester.pumpAndSettle();

    // --- Home screen checks ---
    expect(find.text('My Reels'), findsOneWidget);
    expect(find.text('All Videos'), findsOneWidget);
    expect(find.text('Camera'), findsAtLeastNWidgets(1));
    expect(find.text('Trips'), findsAtLeastNWidgets(1));
    expect(find.text('Screen Rec'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Downloads'),
      100,
      scrollable: find.byType(Scrollable).at(1),
    );
    expect(find.text('Downloads'), findsOneWidget);

    expect(find.text('DCIM/Camera · Nov 18, 2026'), findsOneWidget);
    expect(find.text('00:24'), findsOneWidget);
    expect(find.text('BigSur_Coast_4K.mp4'), findsOneWidget);
    expect(find.text('4K · 60fps · 48.2 MB'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Movies/Trips · Nov 14, 2026'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Movies/Trips · Nov 14, 2026'), findsOneWidget);
    expect(find.text('00:31'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.bySemanticsLabel('Like video'),
      -200,
      scrollable: find.byType(Scrollable).first,
    );

    await tester.tap(find.bySemanticsLabel('Like video'));
    await tester.pump();
    expect(find.byIcon(MaterialSymbols.favoriteFilled), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Save video'));
    await tester.pump();
    expect(find.byIcon(MaterialSymbols.bookmarkFilled), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Toggle audio'));
    await tester.pump();
    expect(find.byIcon(MaterialSymbols.volumeOff), findsOneWidget);

    // --- Switch to Search screen via bottom nav ---
    await tester.tap(find.bySemanticsLabel('Search'));
    await tester.pumpAndSettle();

    expect(find.text('Search #tags, folders, dates...'), findsOneWidget);
    expect(find.text('All'), findsOneWidget);
    expect(find.text('#bigsur'), findsOneWidget);
    expect(find.text('#tokyo'), findsOneWidget);
    expect(find.text('Camera'), findsOneWidget);
    expect(find.text('Trips'), findsOneWidget);

    // Horizontal pill strip scrolls to reveal remaining pills
    final pillsScrollable = find.descendant(
      of: find.byType(ListView),
      matching: find.byType(Scrollable),
    );
    await tester.scrollUntilVisible(
      find.text('Screen Recordings'),
      120,
      scrollable: pillsScrollable,
    );
    expect(find.text('Screen Recordings'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('All'),
      -120,
      scrollable: pillsScrollable,
    );

    // Verify masonry durations & 2-row tall reel heights
    expect(find.text('00:18'), findsOneWidget);
    expect(find.text('01:04'), findsOneWidget);
    expect(find.text('00:24'), findsOneWidget);
    expect(find.text('00:42'), findsOneWidget);
    expect(find.text('00:35'), findsOneWidget);
    expect(find.text('00:31'), findsOneWidget);
    expect(find.text('00:15'), findsOneWidget);
    expect(find.text('00:52'), findsOneWidget);
    expect(find.text('00:27'), findsOneWidget);
    expect(find.text('00:49'), findsOneWidget);

    final bigSurRect =
        tester.getRect(find.byKey(const ValueKey('tile_3')));
    final tokyoRect =
        tester.getRect(find.byKey(const ValueKey('tile_6')));
    final smallTileRect =
        tester.getRect(find.byKey(const ValueKey('tile_1')));
    expect(smallTileRect.height, 126);
    expect(bigSurRect.height, 256);
    expect(tokyoRect.height, 256);

    // Filter by #bigsur pill
    await tester.tap(find.text('#bigsur'));
    await tester.pumpAndSettle();
    expect(find.text('00:24'), findsOneWidget);
    expect(find.text('00:31'), findsNothing);

    // Reset filter to All
    await tester.tap(find.text('All'));
    await tester.pumpAndSettle();
    expect(find.text('00:31'), findsOneWidget);

    // Filter by search input and clear
    await tester.enterText(find.byType(TextField), 'tokyo');
    await tester.pumpAndSettle();
    expect(find.text('00:31'), findsOneWidget);
    expect(find.text('00:18'), findsNothing);

    await tester.tap(find.bySemanticsLabel('Clear search'));
    await tester.pumpAndSettle();
    expect(find.text('00:18'), findsOneWidget);

    // --- Switch to Folders screen via bottom nav ---
    await tester.tap(find.bySemanticsLabel('Folders'));
    await tester.pumpAndSettle();

    expect(find.text('Folders'), findsOneWidget);
    expect(find.text('148 clips'), findsOneWidget);
    expect(find.text('All Folders'), findsOneWidget);
    expect(find.text('Recently Updated'), findsOneWidget);
    expect(find.text('Most Clips'), findsOneWidget);

    expect(find.text('All Videos'), findsOneWidget);
    expect(find.text('148 clips · 1.8 GB'), findsOneWidget);
    expect(find.text('Active'), findsOneWidget);
    expect(find.text('Camera'), findsOneWidget);
    expect(find.text('64 clips · 920 MB'), findsOneWidget);
    expect(find.text('Trips'), findsOneWidget);
    expect(find.text('37 clips · 540 MB'), findsOneWidget);
    expect(find.text('Screen Recordings'), findsOneWidget);
    expect(find.text('29 clips · 215 MB'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Liked Clips'),
      150,
      scrollable: find.descendant(
        of: find.byType(CustomScrollView),
        matching: find.byType(Scrollable),
      ),
    );
    expect(find.text('Downloads'), findsOneWidget);
    expect(find.text('18 clips · 165 MB'), findsOneWidget);
    expect(find.text('Liked Clips'), findsOneWidget);
    expect(find.text('12 clips · 142 MB'), findsOneWidget);
    expect(find.byIcon(MaterialSymbols.favoriteFilled), findsOneWidget);

    // Tap filter pill
    await tester.tap(find.text('Recently Updated'));
    await tester.pumpAndSettle();

    // Switch back to Home
    await tester.tap(find.bySemanticsLabel('Home'));
    await tester.pumpAndSettle();
    expect(find.text('My Reels'), findsOneWidget);
  });
}
