part of 'show_file.dart';

/// Extension of a file with all shows of a library.
const String showArchiveExtension = 'dspshows';

/// Larger archives are refused unread (a show with FIR is about 50 KB).
const int showArchiveMaxBytes = 128 << 20;

const String _archiveFormat = 'open-dsp-shows';

/// Many shows in one file: the backup of the library, or its move to
/// another computer.
abstract final class ShowArchive {
  static String encode(Iterable<ShowFile> shows, {required DateTime exported}) =>
      const JsonEncoder.withIndent(' ').convert({
        'format': _archiveFormat,
        'formatVersion': 1,
        'exported': exported.toUtc().toIso8601String(),
        'shows': [for (final s in shows) s.toJson()],
      });

  /// The shows of [text]; one that cannot be read is counted in
  /// `unreadable` and does not keep the others out. Throws
  /// [ShowFormatException] when the text is not such a file.
  static ({List<ShowFile> shows, int unreadable}) decode(String text) {
    final Object? json;
    try {
      json = jsonDecode(text);
    } on FormatException catch (e) {
      throw ShowFormatException('not JSON: ${e.message}');
    }
    if (json is! Map || json['format'] != _archiveFormat) {
      throw ShowFormatException('not a file with all shows');
    }
    if (json['formatVersion'] != 1) {
      throw ShowFormatException('written by a newer app (version ${json['formatVersion']})');
    }
    final shows = <ShowFile>[];
    var unreadable = 0;
    for (final s in _listOf(json['shows'], 'shows')) {
      try {
        shows.add(ShowFile.fromJson(s));
      } on ShowFormatException {
        unreadable++;
      }
    }
    return (shows: shows, unreadable: unreadable);
  }
}
