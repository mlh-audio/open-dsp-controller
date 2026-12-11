import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:open_dsp_controller/app/settings.dart';
import 'package:open_dsp_controller/app/show_library.dart';
import 'package:open_dsp_controller/core/core.dart';

void main() {
  late Directory dir;
  setUp(() async => dir = await Directory.systemTemp.createTemp('odsp_lib_'));
  tearDown(() async => dir.delete(recursive: true));

  ShowEntry entry(String id, String name, DateTime t, {List<String> hosts = const []}) =>
      ShowEntry(id: id, name: name, modified: t, hosts: hosts, dismissedHints: const {'nameAmps'});

  group('FileShowLibrary', () {
    test('save, list newest first, load, delete', () async {
      final lib = FileShowLibrary(Directory('${dir.path}/shows'));
      expect(await lib.entries(), isEmpty, reason: 'no folder yet');
      await lib.save(
        entry('show-1', 'Old', DateTime.utc(2026, 12, 1), hosts: ['10.0.0.5']),
        ShowFile(name: 'Old'),
      );
      await lib.save(entry('show-2', 'New', DateTime.utc(2026, 12, 9)), ShowFile(name: 'New'));
      final all = await lib.entries();
      expect(all.map((e) => e.name), ['New', 'Old']);
      expect(all.last.hosts, ['10.0.0.5']);
      expect(all.last.dismissedHints, {'nameAmps'});
      expect((await lib.load('show-1'))!.name, 'Old');
      // No temporary files left behind.
      expect(
        Directory('${dir.path}/shows').listSync().where((f) => f.path.endsWith('.tmp')),
        isEmpty,
      );
      await lib.delete('show-1');
      expect((await lib.entries()).map((e) => e.id), ['show-2']);
      expect(await lib.load('show-1'), isNull);
    });

    test('a broken index or show file is skipped, not fatal', () async {
      final shows = Directory('${dir.path}/shows')..createSync();
      File('${shows.path}/library.json').writeAsStringSync('{not json');
      final lib = FileShowLibrary(shows);
      expect(await lib.entries(), isEmpty);
      await lib.save(entry('show-3', 'A', DateTime.utc(2026)), ShowFile(name: 'A'));
      File('${shows.path}/show-3.dspshow').writeAsStringSync('garbage');
      expect(await lib.load('show-3'), isNull);
    });

    test('ids that could leave the folder are refused', () async {
      final lib = FileShowLibrary(dir);
      expect(await lib.load('../x'), isNull);
      expect(ShowLibrary.isValidId('show-1'), isTrue);
      expect(ShowLibrary.isValidId('../etc'), isFalse);
      expect(ShowEntry.fromJson({'id': '../x', 'name': 'x'}), isNull);
    });
  });

  group('FileSettingsStore', () {
    test('round trip; missing or broken file gives the defaults', () async {
      final store = FileSettingsStore(File('${dir.path}/sub/settings.json'));
      expect(await store.load(), const AppSettings());
      const s = AppSettings(
        language: AppLanguage.german,
        theme: AppThemeChoice.light,
        showNextStepHints: false,
      );
      await store.save(s);
      expect(await FileSettingsStore(File('${dir.path}/sub/settings.json')).load(), s);
      File('${dir.path}/sub/settings.json').writeAsStringSync('[1,2');
      expect(await store.load(), const AppSettings());
    });
  });
}
