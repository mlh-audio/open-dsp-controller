import 'package:flutter_test/flutter_test.dart';
import 'package:open_dsp_controller/main.dart';

void main() {
  testWidgets('app shell builds', (tester) async {
    await tester.pumpWidget(const OpenDspControllerApp());
    expect(find.textContaining('Open DSP Controller'), findsOneWidget);
  });
}
