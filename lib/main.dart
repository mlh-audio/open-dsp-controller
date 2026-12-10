import 'package:material_ui/material_ui.dart';

import 'app/app_controller.dart';
import 'app/licenses.dart';
import 'ui/app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  registerFontLicenses();
  final controller = AppController(fleetFactory: const DefaultFleetFactory());
  runApp(OpenDspApp(controller: controller));
  await controller.start();
}
