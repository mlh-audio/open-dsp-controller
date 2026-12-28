// Quitting while a scene is still being stored must not raise an error:
// the answers arrive after the controllers are gone.

import 'package:flutter_test/flutter_test.dart';
import 'package:open_dsp_controller/ui/keys.dart';

import '../ui/support/app_harness.dart';

void main() {
  // testApp disposes the app right after the body.
  testApp('while a scene is stored', (h) async {
    await h.tap(find.byKey(AppKeys.navScenes));
    await h.tap(find.byKey(AppKeys.scenesStore));
    await h.settle();
    await h.tester.tap(find.byKey(AppKeys.sceneStoreConfirm));
    await h.tester.pump(const Duration(milliseconds: 20));
  });
}
