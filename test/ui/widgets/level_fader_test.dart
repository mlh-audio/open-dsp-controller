// The whole thumb of a fader can be grabbed, also at the end stops.

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:open_dsp_controller/ui/widgets/level_fader.dart';

import '../support/app_harness.dart';

void main() {
  for (final fromTop in [true, false]) {
    for (final grab in [-8.0, 0.0, 8.0]) {
      testApp('thumb at ${fromTop ? 'the top' : 'the bottom'}, grabbed at $grab px', (h) async {
        double? sent;
        await h.tester.pumpWidget(
          MaterialApp(
            theme: h.tester.widget<MaterialApp>(find.byType(MaterialApp).first).theme,
            home: Material(
              child: Center(
                child: ScaleSlider(
                  value: fromTop ? 0 : -100,
                  min: -100,
                  max: 0,
                  marks: const [-100, 0],
                  unit: 'dB',
                  semanticsLabel: 'level',
                  width: 220,
                  onChanged: (v) => sent = v,
                ),
              ),
            ),
          ),
        );
        final box = h.tester.getRect(find.byType(ScaleSlider));
        final from = Offset((fromTop ? box.right - 10 : box.left + 10) + grab, box.top + 13);
        final to = Offset(box.center.dx, box.top + 13);
        final g = await h.tester.startGesture(from);
        for (var i = 1; i <= 10; i++) {
          await g.moveTo(Offset.lerp(from, to, i / 10)!);
        }
        await g.up();
        await h.tester.pump();
        expect(sent, closeTo(-50, 1));
      });
    }
  }
}
