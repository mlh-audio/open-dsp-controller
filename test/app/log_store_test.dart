import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:open_dsp_controller/app/event_log.dart';
import 'package:open_dsp_controller/app/log_store.dart';
import 'package:open_dsp_controller/core/core.dart';

LogEvent _event(DateTime t, [String detail = 'x']) => LogEvent(
  time: t,
  kind: EventKind.problem,
  severity: EventSeverity.warning,
  device: '10.0.0.5',
  detail: detail,
  code: ProblemCode.writeNoAck,
);

void main() {
  late Directory dir;
  setUp(() async => dir = await Directory.systemTemp.createTemp('logs'));
  tearDown(() => dir.delete(recursive: true));

  test('event JSON roundtrip', () {
    final e = _event(DateTime(2026, 12, 11, 9, 30));
    final back = LogEvent.fromJson(e.toJson())!;
    expect(back.toDiagnosticLine(), e.toDiagnosticLine());
    expect(LogEvent.fromJson({'t': 'nope'}), isNull);
  });

  test('appends, survives a restart and reads back the tail', () async {
    final t = DateTime(2026, 12, 11, 9);
    final a = FileLogStore(dir, clock: () => t);
    await a.open();
    for (var i = 0; i < 5; i++) {
      a.append(_event(t.add(Duration(seconds: i)), 'a$i'));
    }
    await a.flush();
    // A new app start writes a new file; the tail spans both.
    final b = FileLogStore(dir, clock: () => t);
    await b.open();
    b.append(_event(t.add(const Duration(minutes: 1)), 'b0'));
    final tail = await b.tail(3);
    expect(tail.map((e) => e.detail), ['a3', 'a4', 'b0']);
    expect(b.files(), hasLength(2));
  });

  test('skips a damaged line', () async {
    final t = DateTime(2026, 12, 11, 9);
    final s = FileLogStore(dir, clock: () => t);
    await s.open();
    s.append(_event(t));
    await s.flush();
    await s.files().single.writeAsString('{"t": broken\n', mode: FileMode.append);
    s.append(_event(t, 'after'));
    expect((await s.tail(10)).map((e) => e.detail), ['x', 'after']);
  });

  test('removes files older than 7 days and keeps the folder under the cap', () async {
    final now = DateTime(2026, 12, 11, 12);
    File('${dir.path}/events-20261201-080000.jsonl').writeAsStringSync('old\n');
    File('${dir.path}/events-20261209-080000.jsonl').writeAsStringSync('a' * 600);
    File('${dir.path}/events-20261210-080000.jsonl').writeAsStringSync('b' * 600);
    File('${dir.path}/notes.txt').writeAsStringSync('not a log');
    final s = FileLogStore(dir, clock: () => now, maxBytes: 1000);
    await s.open();
    final names = s.files().map((f) => f.uri.pathSegments.last).toList();
    expect(names, ['events-20261210-080000.jsonl']);
    expect(File('${dir.path}/notes.txt').existsSync(), isTrue);
  });

  test('a full file rotates to a new one', () async {
    final t = DateTime(2026, 12, 11, 9);
    final s = FileLogStore(dir, clock: () => t, maxBytes: 2000);
    await s.open();
    for (var i = 0; i < 20; i++) {
      s.append(_event(t, 'x' * 100));
    }
    await s.flush();
    expect(s.files().length, greaterThan(1));
    final total = s.files().fold<int>(0, (a, f) => a + f.lengthSync());
    expect(total, lessThanOrEqualTo(2000 + 1100));
  });
}
