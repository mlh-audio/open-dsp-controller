import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../core/core.dart';

/// One show of the library as the start screen lists it, plus the app-side
/// data that is not part of the show file format: the IPs of amps that
/// never answered yet (they get a [ShowAmp] only once their state is read)
/// and the next-step hints the user dismissed.
@immutable
class ShowEntry {
  const ShowEntry({
    required this.id,
    required this.name,
    required this.modified,
    this.ampCount = 0,
    this.groupCount = 0,
    this.sceneCount = 0,
    this.hosts = const [],
    this.dismissedHints = const {},
    this.offline = false,
    this.pendingSend = const [],
    this.offlineBase = const {},
    this.file,
    this.missing = false,
  });

  final String id;
  final String name;
  final DateTime modified;
  final int ampCount;
  final int groupCount;
  final int sceneCount;

  /// Every IP the show opens, also of amps without a state yet.
  final List<String> hosts;
  final Set<String> dismissedHints;

  /// The show was prepared offline and not connected since (U7): it opens
  /// offline again, so the devices never overwrite the prepared states.
  final bool offline;

  /// Amps whose prepared state still waits for `Send` or `Take` (U7).
  final List<String> pendingSend;

  /// Per amp id the state when offline work began (design v4 11): the
  /// prepared changes are counted against it.
  final Map<String, Uint8List> offlineBase;

  /// File name of the show file in the library folder (named after the
  /// show, design v4 section 1: "Im Finder zeigen" finds a readable name).
  /// Null for entries written before R5a: their file is `<id>.dspshow`.
  /// Kept by the library, not by the show.
  final String? file;

  /// The show file is gone (deleted or moved outside the app): the start
  /// screen shows "Datei fehlt · Suchen …". Not saved.
  final bool missing;

  ShowEntry copyWith({String? id, String? name, DateTime? modified, String? file, bool? missing}) =>
      ShowEntry(
        id: id ?? this.id,
        name: name ?? this.name,
        modified: modified ?? this.modified,
        ampCount: ampCount,
        groupCount: groupCount,
        sceneCount: sceneCount,
        hosts: hosts,
        dismissedHints: dismissedHints,
        offline: offline,
        pendingSend: pendingSend,
        offlineBase: offlineBase,
        file: file ?? this.file,
        missing: missing ?? this.missing,
      );

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'modified': modified.toUtc().toIso8601String(),
    'amps': ampCount,
    'groups': groupCount,
    'scenes': sceneCount,
    'hosts': hosts,
    'dismissedHints': dismissedHints.toList()..sort(),
    if (offline) 'offline': true,
    if (pendingSend.isNotEmpty) 'pendingSend': pendingSend,
    if (offlineBase.isNotEmpty)
      'offlineBase': {for (final e in offlineBase.entries) e.key: base64Encode(e.value)},
    'file': ?file,
  };

  /// Null for an entry that cannot be used (no id); other fields fall back.
  static ShowEntry? fromJson(Object? json) {
    if (json is! Map) return null;
    final id = json['id'];
    if (id is! String || !ShowLibrary.isValidId(id)) return null;
    int count(String k) => json[k] is int ? json[k] as int : 0;
    List<String> strings(String k) => [
      if (json[k] is List)
        for (final v in json[k] as List)
          if (v is String) v,
    ];
    return ShowEntry(
      id: id,
      name: json['name'] is String ? json['name'] as String : id,
      modified:
          DateTime.tryParse(json['modified'] is String ? json['modified'] as String : '') ??
          DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
      ampCount: count('amps'),
      groupCount: count('groups'),
      sceneCount: count('scenes'),
      hosts: strings('hosts'),
      dismissedHints: strings('dismissedHints').toSet(),
      offline: json['offline'] == true,
      pendingSend: strings('pendingSend'),
      offlineBase: _bases(json['offlineBase']),
      file: json['file'] is String && ShowLibrary.isValidFileName(json['file'] as String)
          ? json['file'] as String
          : null,
    );
  }
}

Map<String, Uint8List> _bases(Object? json) {
  if (json is! Map) return const {};
  final out = <String, Uint8List>{};
  for (final e in json.entries) {
    if (e.key is! String || e.value is! String) continue;
    try {
      out[e.key as String] = base64Decode(e.value as String);
    } on FormatException {
      // A damaged base only loses the change count.
    }
  }
  return out;
}

/// An earlier version of a show, kept by the library.
@immutable
class ShowVersion {
  const ShowVersion({
    required this.key,
    required this.saved,
    this.ampCount = 0,
    this.groupCount = 0,
    this.sceneCount = 0,
  });

  /// Names the version within its show: when it was saved, `20261225T193000Z`.
  final String key;
  final DateTime saved;
  final int ampCount;
  final int groupCount;
  final int sceneCount;

  static String keyOf(DateTime saved) =>
      '${saved.toUtc().toIso8601String().replaceAll(RegExp(r'[-:]|\.\d+'), '').replaceAll('Z', '')}Z';

  static final RegExp _key = RegExp(r'^(\d{4})(\d\d)(\d\d)T(\d\d)(\d\d)(\d\d)Z$');

  static DateTime? timeOf(String key) {
    final m = _key.firstMatch(key);
    if (m == null) return null;
    int n(int i) => int.parse(m.group(i)!);
    return DateTime.utc(n(1), n(2), n(3), n(4), n(5), n(6));
  }

  /// Autosave runs every 30 s; a version is kept at most this often.
  static const Duration every = Duration(minutes: 10);

  /// The newest ones all stay; of the older ones, the last of each day for
  /// [days] days.
  static const int newest = 20;
  static const int days = 30;

  /// The keys of [all] that are no longer kept.
  static List<String> outdated(Iterable<String> all) {
    final list = [
      for (final k in all)
        if (timeOf(k) case final t?) (k, t),
    ]..sort((a, b) => b.$2.compareTo(a.$2));
    if (list.length <= newest) return const [];
    final limit = list.first.$2.subtract(const Duration(days: days));
    final seen = <DateTime>{};
    return [
      for (final (k, t) in list.skip(newest))
        if (t.isBefore(limit) || !seen.add(DateTime.utc(t.year, t.month, t.day))) k,
    ];
  }

  static ShowVersion? read(String key, String text) {
    final saved = timeOf(key);
    if (saved == null) return null;
    try {
      final f = ShowFile.decode(text);
      return ShowVersion(
        key: key,
        saved: saved,
        ampCount: f.amps.length,
        groupCount: f.groups.length,
        sceneCount: f.scenes.length,
      );
    } on ShowFormatException {
      return null;
    }
  }
}

/// Where the shows live (addendum decision 3, Marvin 2026-12-11: an app
/// library; show files are opened and saved with a file dialog, see
/// `show_files.dart`). Every show is a show file
/// (`doc/show-file-format.md`) plus its [ShowEntry].
abstract class ShowLibrary {
  /// Newest first. Entries whose show file is gone are listed with
  /// [ShowEntry.missing] (start screen: "Datei fehlt · Suchen …").
  Future<List<ShowEntry>> entries();

  /// The show file of [id], or null if it is gone or cannot be read.
  Future<ShowFile?> load(String id);

  /// Saves [show]. The content it replaces is kept as a version when the
  /// last one is old enough ([ShowVersion.every]), or always with
  /// [keepVersion].
  Future<void> save(ShowEntry entry, ShowFile show, {bool keepVersion = false});

  /// Earlier versions of [id], newest first; unreadable ones are left out.
  Future<List<ShowVersion>> versions(String id);

  Future<ShowFile?> loadVersion(String id, String key);

  Future<void> delete(String id);

  /// Where the show file of [id] is on disk, for "Im Finder zeigen"; null
  /// when the library keeps no files or the file is gone.
  Future<String?> pathOf(String id);

  static final RegExp _id = RegExp(r'^[a-z0-9-]{1,64}$');
  static bool isValidId(String id) => _id.hasMatch(id);

  /// A plain file name in the library folder (no folders, no `..`).
  static bool isValidFileName(String name) =>
      name.isNotEmpty &&
      name.length <= 200 &&
      !name.contains(RegExp(r'[\\/:*?"<>|\x00-\x1F]')) &&
      !name.startsWith('.') &&
      name.endsWith('.$showFileExtension');

  /// The file name a show named [name] gets: characters file systems do not
  /// take are replaced, the extension added.
  static String fileNameOf(String name, {String extension = showFileExtension}) {
    var base = name.replaceAll(RegExp(r'[\\/:*?"<>|\x00-\x1F]'), '_').trim();
    while (base.startsWith('.')) {
      base = base.substring(1);
    }
    if (base.length > 120) base = base.substring(0, 120).trim();
    if (base.isEmpty) base = 'Show';
    return '$base.$extension';
  }
}

/// Show file extension (`doc/show-file-format.md`).
const String showFileExtension = 'dspshow';

/// Whether the content saved at [modified] is far enough from the versions
/// kept already.
bool _due(Iterable<String> keys, DateTime modified) {
  final times = keys.map(ShowVersion.timeOf).nonNulls;
  return times.every((t) => modified.difference(t) >= ShowVersion.every);
}

/// For tests and the demo: nothing touches the disk.
class MemoryShowLibrary implements ShowLibrary {
  final Map<String, ShowEntry> _entries = {};
  final Map<String, String> _files = {};

  /// How often [save] ran (tests check autosave).
  int saves = 0;

  /// Removes the show file of [id] but keeps its entry, as if the file
  /// was deleted outside the app (tests of "Datei fehlt").
  void dropFile(String id) => _files.remove(id);

  @override
  Future<List<ShowEntry>> entries() async => [
    for (final e in _entries.values.toList()..sort((a, b) => b.modified.compareTo(a.modified)))
      e.copyWith(missing: !_files.containsKey(e.id)),
  ];

  @override
  Future<ShowFile?> load(String id) async {
    final text = _files[id];
    if (text == null) return null;
    try {
      return ShowFile.decode(text);
    } on ShowFormatException {
      return null;
    }
  }

  final Map<String, Map<String, String>> _versions = {};

  @override
  Future<List<ShowVersion>> versions(String id) async => [
    for (final e in (_versions[id] ?? const <String, String>{}).entries)
      ?ShowVersion.read(e.key, e.value),
  ]..sort((a, b) => b.saved.compareTo(a.saved));

  @override
  Future<ShowFile?> loadVersion(String id, String key) async {
    final text = _versions[id]?[key];
    return text == null ? null : ShowFile.decode(text);
  }

  @override
  Future<void> save(ShowEntry entry, ShowFile show, {bool keepVersion = false}) async {
    saves++;
    final before = _files[entry.id];
    final old = _entries[entry.id];
    if (before != null && old != null) {
      final kept = _versions.putIfAbsent(entry.id, () => {});
      if (keepVersion || _due(kept.keys, old.modified)) {
        kept[ShowVersion.keyOf(old.modified)] = before;
        ShowVersion.outdated(kept.keys).forEach(kept.remove);
      }
    }
    _files[entry.id] = show.encode();
    _entries[entry.id] = entry.copyWith(file: ShowLibrary.fileNameOf(entry.name), missing: false);
  }

  @override
  Future<void> delete(String id) async {
    _entries.remove(id);
    _files.remove(id);
    _versions.remove(id);
  }

  /// A made-up path (nothing is on disk); tests check what was revealed.
  @override
  Future<String?> pathOf(String id) async {
    final e = _entries[id];
    if (e == null || !_files.containsKey(id)) return null;
    return '/memory/shows/${e.file}';
  }
}

/// Shows as files in [directory]: one show file per show, named after the
/// show (`Stadtfest 2027.dspshow`), plus the index `library.json` with the
/// entries. The index lives in [index] (default: in [directory]); on iPad
/// the show files sit in the app's documents, which the Files app shows,
/// and the index stays in the app's support folder. Entries written before
/// R5a have no file name: their file is `<id>.dspshow` in [legacyDirectory]
/// (default [directory]) and moves to its new name with the next save.
///
/// Every write goes to a temporary file first and is then renamed, so a
/// crash during autosave leaves the previous version intact.
class FileShowLibrary implements ShowLibrary {
  FileShowLibrary(this.directory, {File? index, Directory? legacyDirectory})
    : index = index ?? File('${directory.path}/library.json'),
      legacyDirectory = legacyDirectory ?? directory;

  final Directory directory;
  final File index;
  final Directory legacyDirectory;

  File _fileOf(ShowEntry e) => e.file != null
      ? File('${directory.path}/${e.file}')
      : File('${legacyDirectory.path}/${e.id}.$showFileExtension');

  Future<Map<String, ShowEntry>> _read() async {
    try {
      final json = jsonDecode(await index.readAsString());
      final list = json is Map ? json['shows'] : null;
      return {
        if (list is List)
          for (final e in list.map(ShowEntry.fromJson).nonNulls) e.id: e,
      };
    } on Object {
      return {};
    }
  }

  Future<void> _write(Map<String, ShowEntry> entries) => _atomic(
    index,
    const JsonEncoder.withIndent('  ').convert({
      'format': 'open-dsp-show-library',
      'shows': [for (final e in entries.values) e.toJson()],
    }),
  );

  static Future<void> _atomic(File file, String text) async {
    await file.parent.create(recursive: true);
    final tmp = File('${file.path}.tmp');
    await tmp.writeAsString(text, flush: true);
    await tmp.rename(file.path);
  }

  @override
  Future<List<ShowEntry>> entries() async {
    final all = (await _read()).values.toList()..sort((a, b) => b.modified.compareTo(a.modified));
    return [for (final e in all) e.copyWith(missing: !await _fileOf(e).exists())];
  }

  @override
  Future<ShowFile?> load(String id) async {
    if (!ShowLibrary.isValidId(id)) return null;
    final e = (await _read())[id];
    if (e == null) return null;
    try {
      return ShowFile.decode(await _fileOf(e).readAsString());
    } on Object {
      return null;
    }
  }

  /// The file name for [name]: the one [old] already has when it fits,
  /// otherwise the first of `Name.dspshow`, `Name 2.dspshow`, … that no
  /// other show uses and that is not on disk (names compared without case:
  /// macOS and Windows file systems ignore it).
  Future<String> _fileNameFor(
    String id,
    String name,
    ShowEntry? old,
    Iterable<ShowEntry> all,
  ) async {
    final wanted = ShowLibrary.fileNameOf(name);
    final base = wanted.substring(0, wanted.length - showFileExtension.length - 1);
    final taken = {
      for (final e in all)
        if (e.id != id && e.file != null) e.file!.toLowerCase(),
    };
    bool fits(String f) => RegExp(
      '^${RegExp.escape(base.toLowerCase())}( [0-9]+)?\\.${RegExp.escape(showFileExtension)}\$',
    ).hasMatch(f.toLowerCase());
    final current = old?.file;
    if (current != null && fits(current) && !taken.contains(current.toLowerCase())) return current;
    for (var i = 1; ; i++) {
      final f = i == 1 ? wanted : '$base $i.$showFileExtension';
      if (taken.contains(f.toLowerCase())) continue;
      if (await File('${directory.path}/$f').exists()) continue;
      return f;
    }
  }

  /// The versions of [id], next to the index: `versions/<id>/<key>.dspshow`.
  Directory _versionsOf(String id) => Directory('${index.parent.path}/versions/$id');

  Future<Map<String, File>> _versionFiles(String id) async {
    final dir = _versionsOf(id);
    if (!ShowLibrary.isValidId(id) || !await dir.exists()) return const {};
    const end = '.$showFileExtension';
    return {
      await for (final f in dir.list())
        if (f is File && f.uri.pathSegments.last.endsWith(end))
          f.uri.pathSegments.last.substring(0, f.uri.pathSegments.last.length - end.length): f,
    };
  }

  /// Copies the show file of [old] to its versions before it is replaced.
  /// Never keeps the save itself from happening.
  Future<void> _keepVersion(ShowEntry old, {required bool always}) async {
    try {
      final now = _fileOf(old);
      if (!await now.exists()) return;
      final kept = await _versionFiles(old.id);
      if (!always && !_due(kept.keys, old.modified)) return;
      final key = ShowVersion.keyOf(old.modified);
      final file = File('${_versionsOf(old.id).path}/$key.$showFileExtension');
      await _atomic(file, await now.readAsString());
      for (final k in ShowVersion.outdated({...kept.keys, key})) {
        await kept[k]?.delete();
      }
    } on Object {
      // A full disk or a missing right shows up at the save itself.
    }
  }

  @override
  Future<List<ShowVersion>> versions(String id) async {
    final out = <ShowVersion>[];
    for (final e in (await _versionFiles(id)).entries) {
      try {
        final v = ShowVersion.read(e.key, await e.value.readAsString());
        if (v != null) out.add(v);
      } on Object {
        // Unreadable: left out.
      }
    }
    return out..sort((a, b) => b.saved.compareTo(a.saved));
  }

  @override
  Future<ShowFile?> loadVersion(String id, String key) async {
    try {
      return ShowFile.decode(await (await _versionFiles(id))[key]!.readAsString());
    } on Object {
      return null;
    }
  }

  @override
  Future<void> save(ShowEntry entry, ShowFile show, {bool keepVersion = false}) async {
    final all = await _read();
    final old = all[entry.id];
    if (old != null) await _keepVersion(old, always: keepVersion);
    final name = await _fileNameFor(entry.id, entry.name, old, all.values);
    final saved = entry.copyWith(file: name, missing: false);
    await _atomic(_fileOf(saved), show.encode());
    all[entry.id] = saved;
    await _write(all);
    // Renamed show (or an entry from before R5a): the old file goes once
    // the new one and the index are written.
    if (old != null) {
      final before = _fileOf(old);
      if (before.path != _fileOf(saved).path && await before.exists()) await before.delete();
    }
  }

  @override
  Future<void> delete(String id) async {
    if (!ShowLibrary.isValidId(id)) return;
    final all = await _read();
    final e = all.remove(id);
    await _write(all);
    if (e == null) return;
    final f = _fileOf(e);
    if (await f.exists()) await f.delete();
    final versions = _versionsOf(id);
    if (await versions.exists()) await versions.delete(recursive: true);
  }

  @override
  Future<String?> pathOf(String id) async {
    if (!ShowLibrary.isValidId(id)) return null;
    final e = (await _read())[id];
    if (e == null) return null;
    final f = _fileOf(e);
    return await f.exists() ? f.absolute.path : null;
  }
}
