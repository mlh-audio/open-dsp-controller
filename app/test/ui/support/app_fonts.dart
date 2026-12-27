// The bundled fonts for tests that depend on real text widths; without them
// the test font draws every character as a box of one em.

import 'dart:io';

import 'package:flutter/services.dart';

/// Loads the bundled fonts and the Material icon font.
Future<void> loadAppFonts() async {
  Future<void> load(String family, List<String> files) async {
    final loader = FontLoader(family);
    for (final f in files) {
      loader.addFont(Future.value(ByteData.sublistView(File(f).readAsBytesSync())));
    }
    await loader.load();
  }

  await load('Inter', [
    'assets/fonts/inter/Inter-Regular.ttf',
    'assets/fonts/inter/Inter-Medium.ttf',
    'assets/fonts/inter/Inter-SemiBold.ttf',
  ]);
  await load('InterDisplay', [
    'assets/fonts/inter/InterDisplay-Medium.ttf',
    'assets/fonts/inter/InterDisplay-SemiBold.ttf',
  ]);
  final flutterRoot = Platform.environment['FLUTTER_ROOT'];
  final icons = File('$flutterRoot/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
  if (flutterRoot != null && icons.existsSync()) {
    await load('MaterialIcons', [icons.path]);
  }
}
