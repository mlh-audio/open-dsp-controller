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
    );
  }
}

/// Where the shows live (addendum decision 3, Marvin 2026-12-11: an app
/// library; opening and saving show files with a file dialog comes with
/// the offline mode in U7). Every show is a show file
/// (`doc/show-file-format.md`) plus its [ShowEntry].
abstract class ShowLibrary {
  /// Newest first.
  Future<List<ShowEntry>> entries();

  /// The show file of [id], or null if it is gone or cannot be read.
  Future<ShowFile?> load(String id);

  Future<void> save(ShowEntry entry, ShowFile show);

  Future<void> delete(String id);

  static final RegExp _id = RegExp(r'^[a-z0-9-]{1,64}$');
  static bool isValidId(String id) => _id.hasMatch(id);
}

/// For tests and the demo: nothing touches the disk.
class MemoryShowLibrary implements ShowLibrary {
  final Map<String, ShowEntry> _entries = {};
  final Map<String, String> _files = {};

  /// How often [save] ran (tests check autosave).
  int saves = 0;

  @override
  Future<List<ShowEntry>> entries() async =>
      _entries.values.toList()..sort((a, b) => b.modified.compareTo(a.modified));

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

  @override
  Future<void> save(ShowEntry entry, ShowFile show) async {
    saves++;
    _files[entry.id] = show.encode();
    _entries[entry.id] = entry;
  }

  @override
  Future<void> delete(String id) async {
    _entries.remove(id);
    _files.remove(id);
  }
}

/// Shows as files in [directory] (the app's support folder):
/// `<id>.dspshow` (show file) and `library.json` (entries). Every
/// write goes to a temporary file first and is then renamed, so a crash
/// during autosave leaves the previous version intact.
class FileShowLibrary implements ShowLibrary {
  FileShowLibrary(this.directory);

  final Directory directory;

  File get _index => File('${directory.path}/library.json');
  File _show(String id) => File('${directory.path}/$id.dspshow');

  Future<Map<String, ShowEntry>> _read() async {
    try {
      final json = jsonDecode(await _index.readAsString());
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
    _index,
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
    return [
      for (final e in all)
        if (await _show(e.id).exists()) e,
    ];
  }

  @override
  Future<ShowFile?> load(String id) async {
    if (!ShowLibrary.isValidId(id)) return null;
    try {
      return ShowFile.decode(await _show(id).readAsString());
    } on Object {
      return null;
    }
  }

  @override
  Future<void> save(ShowEntry entry, ShowFile show) async {
    await _atomic(_show(entry.id), show.encode());
    final all = await _read();
    all[entry.id] = entry;
    await _write(all);
  }

  @override
  Future<void> delete(String id) async {
    if (!ShowLibrary.isValidId(id)) return;
    final all = await _read()
      ..remove(id);
    await _write(all);
    final f = _show(id);
    if (await f.exists()) await f.delete();
  }
}
