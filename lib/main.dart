import 'package:material_ui/material_ui.dart';

void main() => runApp(const OpenDspControllerApp());

/// Placeholder shell. The UI is built in a later milestone; milestone 1 only
/// contains the control engine in `lib/core/`.
class OpenDspControllerApp extends StatelessWidget {
  const OpenDspControllerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      title: 'Open DSP Controller',
      home: Scaffold(body: Center(child: Text('Open DSP Controller: engine only (milestone 1)'))),
    );
  }
}
