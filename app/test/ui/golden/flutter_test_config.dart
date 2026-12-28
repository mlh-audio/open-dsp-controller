// Loads the bundled fonts and the Material icon font before golden tests,
// so pictures show real text instead of the test font's boxes.

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import '../support/app_fonts.dart';

Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  TestWidgetsFlutterBinding.ensureInitialized();
  await loadAppFonts();
  await testMain();
}
