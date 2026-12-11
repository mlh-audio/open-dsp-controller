import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

import 'app/app_controller.dart';
import 'app/error_handlers.dart';
import 'app/licenses.dart';
import 'app/log_store.dart';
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
  FileLogStore? logs;
  SpeakerPresetStore? presets;
  try {
    final dir = await getApplicationSupportDirectory();
    settings = FileSettingsStore(File('${dir.path}/settings.json'));
    library = FileShowLibrary(Directory('${dir.path}/shows'));
    presets = FileSpeakerPresetStore(File('${dir.path}/speaker_presets.json'));
    // The event log on disk: 7 days, at most 5 MB (F1b).
    logs = FileLogStore(Directory('${dir.path}/logs'));
    await logs.open();
  } on Object {
    settings = null;
    library = null;
    logs = null;
    presets = null;
  }
  final controller = AppController(
    fleetFactory: const DefaultFleetFactory(),
    settingsStore: settings,
    library: library,
    logStore: logs,
    diagnosticsFolder: _diagnosticsFolder,
    firFiles: const SystemFirFileSource(),
    speakerPresetStore: presets,
  );
  installErrorHandlers(controller);
  runApp(OpenDspApp(controller: controller));
  await controller.start();
}

/// Diagnostic files go to Downloads on macOS and Windows; on iPad to the
/// app's documents, which the Files app shows ("On my iPad").
Future<Directory?> _diagnosticsFolder() async {
  if (Platform.isIOS) return getApplicationDocumentsDirectory();
  return await getDownloadsDirectory() ?? await getApplicationDocumentsDirectory();
}
