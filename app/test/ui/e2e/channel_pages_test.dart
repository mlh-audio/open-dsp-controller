// Every control of the channel pages and the amp page against the
// simulated amps (demo show), on both platforms and as Mac and iPad window.
// SIMULATED amps: this proves the app, not real hardware.
@Tags(['pages'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:open_dsp_controller/app/settings.dart';

import '../support/app_fonts.dart';
import '../support/app_harness.dart';
import 'channel_pages.dart';
import 'stage.dart';

const older = '192.0.2.11';
const newer = '192.0.2.14';

void main() {
  // Layout errors count only with the real text widths.
  setUpAll(loadAppFonts);

  for (final (platform, host) in [('older', older), ('newer', newer)]) {
    for (final (window, size) in [('Mac', TestSizes.desktop), ('iPad', TestSizes.ipad)]) {
      void page(String name, Future<void> Function(Stage s) body) => testApp(
        '$name, $platform platform, $window',
        // Undo does not depend on the window: once is enough.
        (h) => body(Stage.demo(h, checkUndo: window == 'Mac')),
        size: size,
        settings: const AppSettings(language: AppLanguage.english, showUnconfirmedFunctions: true),
      );
      page('source page', (s) => sourcePage(s, host, 1));
      page('input channel bar', (s) => channelBar(s, host, input(1)));
      page('output channel bar', (s) => channelBar(s, host, output(2)));
      page('input crossover', (s) => crossoverPage(s, host, input(0)));
      page('output crossover', (s) => crossoverPage(s, host, output(2)));
      page('input PEQ', (s) => peqPage(s, host, input(3)));
      page('output PEQ', (s) => peqPage(s, host, output(1)));
      page('matrix', (s) => matrixPage(s, host));
      page('gate', (s) => gatePage(s, host, 0));
      page('limiter', (s) => limiterPage(s, host, 1));
      page('output', (s) => outputPage(s, host, 2));
      page('amp page', (s) => devicePage(s, host));
      if (host == newer) page('dynamic EQ', (s) => deqPage(s, host, 3));
    }
  }
}
