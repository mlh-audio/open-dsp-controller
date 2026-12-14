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
      File('${shows.path}/A.dspshow').writeAsStringSync('garbage');
      expect(await lib.load('show-3'), isNull);
    });

    test('show files carry the show name; a rename renames the file', () async {
      final shows = Directory('${dir.path}/shows');
      final lib = FileShowLibrary(shows);
      await lib.save(entry('show-1', 'Stadtfest: 2027', DateTime.utc(2026)), ShowFile(name: 'x'));
      // A second show with the same name gets a numbered file.
      await lib.save(entry('show-2', 'Stadtfest: 2027', DateTime.utc(2026)), ShowFile(name: 'y'));
      List<String> files() => [for (final f in shows.listSync()) f.uri.pathSegments.last]
        ..remove('library.json')
        ..sort();
      expect(files(), ['Stadtfest_ 2027 2.dspshow', 'Stadtfest_ 2027.dspshow']);
      expect(await lib.pathOf('show-1'), endsWith('/Stadtfest_ 2027.dspshow'));
      // Saving again keeps the file; renaming moves it.
      await lib.save(entry('show-1', 'Stadtfest: 2027', DateTime.utc(2026)), ShowFile(name: 'x'));
      expect(files(), ['Stadtfest_ 2027 2.dspshow', 'Stadtfest_ 2027.dspshow']);
      await lib.save(entry('show-2', 'Club', DateTime.utc(2026)), ShowFile(name: 'Club'));
      expect(files(), ['Club.dspshow', 'Stadtfest_ 2027.dspshow']);
      expect((await lib.load('show-2'))!.name, 'Club');
      await lib.delete('show-2');
      expect(files(), ['Stadtfest_ 2027.dspshow']);
    });

    test('a file deleted outside the app is listed as missing', () async {
      final shows = Directory('${dir.path}/shows');
      final lib = FileShowLibrary(shows);
      await lib.save(entry('show-1', 'A', DateTime.utc(2026)), ShowFile(name: 'A'));
      File('${shows.path}/A.dspshow').deleteSync();
      final e = (await lib.entries()).single;
      expect(e.missing, isTrue);
      expect(await lib.pathOf('show-1'), isNull);
      expect(await lib.load('show-1'), isNull);
      // Saving the show again (found file) brings it back.
      await lib.save(e, ShowFile(name: 'A'));
      expect((await lib.entries()).single.missing, isFalse);
    });

    test('entries from before named files move to their name with the next save', () async {
      final old = Directory('${dir.path}/support/shows')..createSync(recursive: true);
      File('${old.path}/show-1.dspshow').writeAsStringSync(ShowFile(name: 'Old').encode());
      File('${old.path}/library.json').writeAsStringSync(
        '{"format":"open-dsp-show-library","shows":[{"id":"show-1","name":"Old",'
        '"modified":"2026-12-01T00:00:00.000Z"}]}',
      );
      // iPad: show files in the documents, the index stays in support.
      final docs = Directory('${dir.path}/docs/Shows');
      final lib = FileShowLibrary(
        docs,
        index: File('${old.path}/library.json'),
        legacyDirectory: old,
      );
      final e = (await lib.entries()).single;
      expect(e.missing, isFalse);
      expect((await lib.load('show-1'))!.name, 'Old');
      await lib.save(e, (await lib.load('show-1'))!);
      expect(File('${docs.path}/Old.dspshow').existsSync(), isTrue);
      expect(File('${old.path}/show-1.dspshow').existsSync(), isFalse);
      expect(File('${docs.path}/library.json').existsSync(), isFalse, reason: 'index stays');
      expect((await lib.load('show-1'))!.name, 'Old');
    });

    test('file names from the index cannot leave the folder', () async {
      expect(ShowEntry.fromJson({'id': 'a', 'name': 'x', 'file': '../x.dspshow'})!.file, isNull);
      expect(ShowEntry.fromJson({'id': 'a', 'name': 'x', 'file': 'x.dspshow'})!.file, 'x.dspshow');
      expect(ShowLibrary.fileNameOf('..hidden'), 'hidden.dspshow');
      expect(ShowLibrary.fileNameOf('  '), 'Show.dspshow');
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
