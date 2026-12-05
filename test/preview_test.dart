import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:my_reels/app.dart';

/// Renders phone-sized screenshots of the real app into `build/preview/`.
///
/// Run with `flutter test test/preview_test.dart` (or `tool/preview.sh`).
/// The PNGs are written to `build/preview/*.png` and can be opened in the
/// Preview panel or any image viewer to check layout and appearance without a
/// device.
Future<void> _loadAppFonts() async {
  const fonts = <String, List<String>>{
    'Alatsi': ['assets/fonts/Alatsi-Regular.ttf'],
    'InstrumentSans': [
      'assets/fonts/InstrumentSans-Regular.ttf',
      'assets/fonts/InstrumentSans-Medium.ttf',
      'assets/fonts/InstrumentSans-SemiBold.ttf',
      'assets/fonts/InstrumentSans-Bold.ttf',
    ],
    'SplineSansMono': ['assets/fonts/SplineSansMono-Medium.ttf'],
    'MaterialSymbolsOutlined': ['assets/fonts/MaterialSymbolsOutlined-Regular.ttf'],
    'MaterialSymbolsOutlinedFilled': ['assets/fonts/MaterialSymbolsOutlined-Filled.ttf'],
  };

  for (final entry in fonts.entries) {
    final loader = FontLoader(entry.key);
    for (final path in entry.value) {
      loader.addFont(rootBundle.load(path));
    }
    await loader.load();
  }
}

Future<void> _capture(
  WidgetTester tester,
  GlobalKey boundaryKey,
  String name,
) async {
  await tester.runAsync(() async {
    final boundary = boundaryKey.currentContext?.findRenderObject();
    if (boundary is! RenderRepaintBoundary) return;
    final image = await boundary.toImage(pixelRatio: 2.0);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    if (data == null) return;
    final dir = Directory('build/preview')..createSync(recursive: true);
    File('${dir.path}/$name.png')
        .writeAsBytesSync(data.buffer.asUint8List());
    // ignore: avoid_print
    print('preview: ${dir.path}/$name.png');
  });
}

void main() {
  testWidgets('writes phone-sized preview screenshots', (tester) async {
    tester.view.physicalSize = const Size(430, 884);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.runAsync(_loadAppFonts);

    final boundaryKey = GlobalKey();
    await tester.pumpWidget(
      RepaintBoundary(
        key: boundaryKey,
        child: const ProviderScope(child: MyReelsApp()),
      ),
    );

    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 150));
    }
    await tester.pumpAndSettle();

    await _capture(tester, boundaryKey, '01_reels_feed');

    // One tap on the video must only pause (badge shows the resume glyph).
    await tester.tapAt(const Offset(215, 360));
    await tester.pump(const Duration(milliseconds: 200));
    await _capture(tester, boundaryKey, '02_reels_paused');

    await tester.tapAt(const Offset(215, 360));
    await tester.pump(const Duration(milliseconds: 200));

    await tester.tap(find.bySemanticsLabel('Home'));
    await tester.pumpAndSettle();
    await _capture(tester, boundaryKey, '03_home');

    await tester.tap(find.bySemanticsLabel('Saved Clips'));
    await tester.pumpAndSettle();
    await _capture(tester, boundaryKey, '04_saved');
  });
}