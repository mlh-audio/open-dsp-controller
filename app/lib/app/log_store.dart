import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'event_log.dart';

/// The event log on disk (F1b): one JSON object per line, one file per
/// app start (and per day), kept for [keep] and at most [maxBytes] in all.
/// The diagnostics export reads it back, so a problem from before the last
/// restart can still be sent to support.
///
/// Files: `<dir>/events-YYYYMMDD-HHMMSS.jsonl`. Nothing here throws: a full
/// or read-only disk only means the history is not kept.
class FileLogStore {
  FileLogStore(
    this.dir, {
    this.keep = const Duration(days: 7),
    this.maxBytes = 5 * 1024 * 1024,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final Directory dir;
  final Duration keep;
  final int maxBytes;
  final DateTime Function() _clock;

  File? _file;
  int _fileBytes = 0;
  Future<void> _chain = Future.value();

  static final RegExp _name = RegExp(r'^events-(\d{8})-(\d{6})(?:-\d+)?\.jsonl$');

  /// Creates the folder and removes old files.
  Future<void> open() async {
    try {
      await dir.create(recursive: true);
      await prune();
    } on Object {
      // Kept in memory only.
    }
  }

  /// Appends [e]. Writes run one after the other in the background.
  void append(LogEvent e) {
    final line = '${jsonEncode(e.toJson())}\n';
    _chain = _chain.then((_) => _write(line, e.time));
  }

  /// Waits for pending writes (tests, before an export).
  Future<void> flush() => _chain;

  Future<void> _write(String line, DateTime time) async {
    try {
      var f = _file;
      final bytes = utf8.encode(line).length;
      if (f == null || !_sameDay(f, time) || _fileBytes + bytes > maxBytes ~/ 2) {
        f = _file = File('${dir.path}/${_fileName(time)}');
        _fileBytes = f.existsSync() ? f.lengthSync() : 0;
        await prune();
      }
      await f.writeAsString(line, mode: FileMode.append, flush: false);
      _fileBytes += bytes;
    } on Object {
      // Disk full or folder gone: the history is not kept.
    }
  }

  String _fileName(DateTime t) {
    String two(int v) => v.toString().padLeft(2, '0');
    final base =
        'events-${t.year}${two(t.month)}${two(t.day)}-${two(t.hour)}${two(t.minute)}${two(t.second)}';
    var name = '$base.jsonl';
    // Called only when a new file starts: an existing name is an older file
    // of the same second (rotation by size).
    for (var i = 2; File('${dir.path}/$name').existsSync(); i++) {
      name = '$base-$i.jsonl';
    }
    return name;
  }

  bool _sameDay(File f, DateTime t) {
    final m = _name.firstMatch(f.uri.pathSegments.last);
    if (m == null) return false;
    String two(int v) => v.toString().padLeft(2, '0');
    return m.group(1) == '${t.year}${two(t.month)}${two(t.day)}';
  }

  /// The log files, oldest first.
  List<File> files() {
    if (!dir.existsSync()) return const [];
    final list = [
      for (final e in dir.listSync())
        if (e is File && _name.hasMatch(e.uri.pathSegments.last)) e,
    ]..sort((a, b) => a.path.compareTo(b.path));
    return list;
  }

  /// Removes files older than [keep], then the oldest until the folder is
  /// under [maxBytes]. The file being written stays.
  Future<void> prune() async {
    try {
      final now = _clock();
      final all = files();
      final active = _file?.path;
      var total = 0;
      final kept = <File>[];
      for (final f in all) {
        final m = _name.firstMatch(f.uri.pathSegments.last)!;
        final d = m.group(1)!;
        final day = DateTime(
          int.parse(d.substring(0, 4)),
          int.parse(d.substring(4, 6)),
          int.parse(d.substring(6, 8)),
        );
        if (f.path != active && now.difference(day) > keep + const Duration(days: 1)) {
          f.deleteSync();
          continue;
        }
        kept.add(f);
        total += f.lengthSync();
      }
      for (final f in kept) {
        if (total <= maxBytes) break;
        if (f.path == active) continue;
        total -= f.lengthSync();
        f.deleteSync();
      }
    } on Object {
      // Nothing to prune, or no access.
    }
  }

  /// The last [maxLines] events from disk, oldest first (diagnostics).
  Future<List<LogEvent>> tail(int maxLines) async {
    await flush();
    final out = <LogEvent>[];
    try {
      for (final f in files().reversed) {
        final lines = await f.readAsLines();
        final events = <LogEvent>[];
        for (final l in lines) {
          try {
            final e = LogEvent.fromJson((jsonDecode(l) as Map).cast<String, Object?>());
            if (e != null) events.add(e);
          } on Object {
            // A line cut by a crash; skip it.
          }
        }
        out.insertAll(0, events);
        if (out.length >= maxLines) break;
      }
    } on Object {
      // Unreadable: export what was read.
    }
    return out.length > maxLines ? out.sublist(out.length - maxLines) : out;
  }
}
