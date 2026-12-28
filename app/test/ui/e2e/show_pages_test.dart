// Overview, groups, live page, mute all and scenes against the simulated
// amps (demo show). SIMULATED amps: this proves the app, not real hardware.
@Tags(['pages'])
library;

import 'package:flutter_test/flutter_test.dart';

import '../support/app_fonts.dart';
import '../support/app_harness.dart';
import 'dialogs.dart';
import 'show_pages.dart';
import 'stage.dart';

const a1 = '192.0.2.11';
const a2 = '192.0.2.12';
const newer = '192.0.2.14';

void main() {
  // Layout errors count only with the real text widths.
  setUpAll(loadAppFonts);

  for (final (window, size) in [('Mac', TestSizes.desktop), ('iPad', TestSizes.ipad)]) {
    void page(String name, Future<void> Function(Stage s) body) =>
        testApp('$name, $window', (h) => body(Stage.demo(h)), size: size);
    page('overview', (s) => overviewPage(s, [(a1, 1), (newer, 3)]));
    page('group over both platforms', (s) => groupPage(s, [(a1, 0), (a2, 1), (newer, 2)]));
    page('live page', (s) => livePage(s, [(a1, 2), (a1, 3), (newer, 0)]));
    page('mute all and restore', muteAll);
    page('scenes', (s) => scenesPage(s, (a1, 2)));
    page('group members and band conflicts', (s) => groupConflicts(s, a1));
    page('paste into two amps', (s) => pasteChannel(s, a1, 2, [(a1, 1), (a2, 0)]));
    page('speaker preset', (s) => speakerPreset(s, a1, 2, 0));
    page('EQ as FIR', (s) => eqBecomesFir(s, a1, 2));
    page('matrix opens the output', (s) => matrixToOutput(s, a1));
  }
}
