import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

import 'app/app_controller.dart';
import 'app/licenses.dart';
import 'app/settings.dart';
import 'app/show_library.dart';
import 'ui/app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  registerFontLicenses();
  // Settings and the show library live in the app's support folder
  // (sandbox container on macOS/iPadOS, %APPDATA% on Windows). If it is
  // not available the app still runs, with nothing kept after quitting.
  SettingsStore? settings;
  ShowLibrary? library;
  try {
    final dir = await getApplicationSupportDirectory();
    settings = FileSettingsStore(File('${dir.path}/settings.json'));
    library = FileShowLibrary(Directory('${dir.path}/shows'));
  } on Object {
    settings = null;
    library = null;
  }
  final controller = AppController(
    fleetFactory: const DefaultFleetFactory(),
    settingsStore: settings,
    library: library,
  );
  runApp(OpenDspApp(controller: controller));
  await controller.start();
}
