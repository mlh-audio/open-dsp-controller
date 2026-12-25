// Earlier versions of a show, and all shows in one file.
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:open_dsp_controller/app/app_controller.dart';
import 'package:open_dsp_controller/app/show_library.dart';
import 'package:open_dsp_controller/core/core.dart';
import 'package:open_dsp_controller/ui/keys.dart';

import '../support/app_harness.dart';

ShowFile _show(String name, {String? group}) => ShowFile(
  name: name,
  groups: [if (group != null) ShowGroup(id: 'g', name: group)],
);

Future<MemoryShowLibrary> _library() async {
  final lib = MemoryShowLibrary();
  Future<void> save(String id, ShowFile f, int minute) =>
      lib.save(ShowEntry(id: id, name: f.name, modified: DateTime.utc(2026, 12, 1, 20, minute)), f);
  await save('show-1', _show('Club', group: 'Early'), 0);
  await save('show-1', _show('Club', group: 'Late'), 30);
  await save('show-2', _show('Garden'), 10);
  return lib;
}

void main() {
  late MemoryShowLibrary lib;
  setUp(() async => lib = await _library());

  testApp(
    'an earlier version opens; the one until now is kept',
    (h) async {
      await h.tap(find.byKey(AppKeys.recentShowMenu('show-1')));
      await h.tap(find.byKey(AppKeys.recentShowVersions('show-1')));
      await h.settle();
      expect(find.byKey(AppKeys.showVersionsDialog), findsOneWidget);
      await h.tap(find.byKey(AppKeys.showVersion('20261201T200000Z')));
      await h.tap(find.byKey(AppKeys.showVersionOpen));
      await h.settle(const Duration(seconds: 1));
      final c = h.controller;
      expect(c.show?.id, 'show-1');
      expect(c.groups.groups.single.name, 'Early');
      final kept = await lib.versions('show-1');
      expect(kept.first.key, '20261201T203000Z');
      expect((await lib.loadVersion('show-1', kept.first.key))!.groups.single.name, 'Late');
    },
    mode: null,
    library: () => lib,
  );

  testApp(
    'all shows out and in again: nothing twice, a taken name gets a number',
    (h) async {
      final c = h.controller;
      final files = c.showFiles as MemoryShowFileSource;
      await h.tap(find.byKey(AppKeys.startSettings));
      await h.tester.ensureVisible(find.byKey(AppKeys.settingsShowsExport));
      await h.tap(find.byKey(AppKeys.settingsShowsExport));
      await h.settle();
      expect(find.byKey(AppKeys.settingsShowsResult), findsOneWidget);
      final name = files.saved.keys.single;
      expect(name, 'Shows 2026-12-10.dspshows');
      final read = ShowArchive.decode(files.text(name));
      expect(read.shows.map((s) => s.name), ['Club', 'Garden']);

      files.nextAllShows = PickedFile(name, files.saved[name]!);
      await h.tap(find.byKey(AppKeys.settingsShowsImport));
      await h.settle();
      expect(c.recentShows, hasLength(2), reason: 'both are there already');

      // Another computer's "Club", one more show and one that is broken.
      final json = jsonDecode(files.text(name)) as Map<String, Object?>;
      json['shows'] = [
        _show('Club', group: 'Other').toJson(),
        _show('Beach').toJson(),
        {'format': 'nonsense'},
      ];
      files.nextAllShows = PickedFile(name, utf8.encode(jsonEncode(json)));
      final r = await h.run(c.importAllShows(), 1);
      expect(r, (added: 2, known: 0, renamed: 1, unreadable: 1));
      expect(c.recentShows.map((e) => e.name).toSet(), {'Club', 'Club 2', 'Garden', 'Beach'});

      // A show file is not such a file.
      files.nextAllShows = PickedFile('x', utf8.encode(_show('X').encode()));
      await h.tap(find.byKey(AppKeys.settingsShowsImport));
      await h.settle();
      expect(c.recentShows, hasLength(4));
    },
    mode: null,
    library: () => lib,
  );

  testApp(
    'menu: the open show is closed, restored and opened offline',
    (h) async {
      final c = h.controller;
      await h.run(c.openShow('show-1'), 1);
      expect(await h.run(c.restoreShowVersion('show-1', '20261201T200000Z'), 2), isTrue);
      expect(c.show?.name, 'Club');
      expect(c.groups.groups.single.name, 'Early');
      expect(await h.run(c.restoreShowVersion('show-1', '19990101T000000Z'), 2), isFalse);
    },
    mode: null,
    library: () => lib,
  );
}
