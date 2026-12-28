// Starts the emulator bridge (tool/emulator_bridge/run_bridge.py) for the
// integration tests, or connects to bridges that are already running.
//
// Nothing here ships the emulator: it runs from a local directory named by
// OPEN_DSP_EMULATOR_DIR. See doc/emulator_integration.md.

import 'dart:async';
import 'dart:convert';
import 'dart:io';

/// Environment variables understood by the integration tests.
abstract final class EmulatorEnv {
  /// Directory of the locally installed emulator. If unset (and
  /// [hosts] is unset), the integration tests are skipped.
  static const String dir = 'OPEN_DSP_EMULATOR_DIR';

  /// Python interpreter with the emulator's dependencies (default python3).
  static const String python = 'OPEN_DSP_EMULATOR_PYTHON';

  /// Firmware image for the emulator (optional, forwarded by the bridge).
  static const String firmware = 'OPEN_DSP_EMULATOR_FIRMWARE';

  /// Boot snapshot for the emulator (optional).
  static const String snapshot = 'OPEN_DSP_EMULATOR_SNAPSHOT';

  static Map<String, String> get _env => Platform.environment;

  static bool get configured => (_env[dir] ?? '').isNotEmpty;

  static String? get skipReason =>
      configured ? null : 'emulator integration tests need $dir (see doc/emulator_integration.md)';

  /// Directory of the locally installed newer-platform (v119) emulator, the
  /// one with `roundtrip/net.py`. If unset, the v119 tests are skipped.
  static const String v119Dir = 'OPEN_DSP_V119_EMULATOR_DIR';

  static bool get v119Configured => (_env[v119Dir] ?? '').isNotEmpty;

  static String? get v119SkipReason => v119Configured
      ? null
      : 'v119 emulator integration tests need $v119Dir (see doc/emulator_integration.md)';
}

/// A running bridge process with [hosts] emulated amps.
class EmulatorBridge {
  EmulatorBridge._(this._process, this.hosts, this._log);

  final Process _process;

  /// Loopback addresses of the emulated amps, all on the device port.
  final List<String> hosts;
  final List<String> _log;

  /// stderr lines of the bridge (statistics), for diagnostics.
  List<String> get log => List.unmodifiable(_log);

  /// Starts [amps] emulated amps on consecutive loopback addresses from
  /// [firstIp]. [loss] drops datagrams in the bridge, in both directions.
  static Future<EmulatorBridge> start({
    required int amps,
    required String firstIp,
    double loss = 0,
    int seed = 1,
    Duration startTimeout = const Duration(seconds: 60),
  }) async {
    final env = Platform.environment;
    final python = env[EmulatorEnv.python] ?? 'python3';
    final args = [
      '-I',
      'tool/emulator_bridge/run_bridge.py',
      '--emulator-dir',
      env[EmulatorEnv.dir]!,
      '--amps',
      '$amps',
      '--first-ip',
      firstIp,
      '--loss',
      '$loss',
      '--seed',
      '$seed',
      if ((env[EmulatorEnv.firmware] ?? '').isNotEmpty) ...[
        '--firmware',
        env[EmulatorEnv.firmware]!,
      ],
      if ((env[EmulatorEnv.snapshot] ?? '').isNotEmpty) ...[
        '--snapshot',
        env[EmulatorEnv.snapshot]!,
      ],
    ];
    final p = await Process.start(python, args);
    final log = <String>[];
    final ready = Completer<List<String>>();
    p.stdout.transform(utf8.decoder).transform(const LineSplitter()).listen((line) {
      if (line.startsWith('READY ') && !ready.isCompleted) {
        ready.complete([for (final a in line.substring(6).split(' ')) a.split(':').first]);
      }
    });
    p.stderr.transform(utf8.decoder).transform(const LineSplitter()).listen(log.add);
    unawaited(
      p.exitCode.then((code) {
        if (!ready.isCompleted) {
          ready.completeError(StateError('bridge exited with $code:\n${log.join('\n')}'));
        }
      }),
    );
    final hosts = await ready.future.timeout(
      startTimeout,
      onTimeout: () {
        p.kill();
        throw TimeoutException('bridge not ready:\n${log.join('\n')}');
      },
    );
    return EmulatorBridge._(p, hosts, log);
  }

  /// Starts the newer-platform bridge (tool/emulator_bridge/run_bridge_v119.py)
  /// with [amps] emulated amps named [name]. Each amp boots the firmware
  /// first (several seconds).
  static Future<EmulatorBridge> startV119({
    int amps = 1,
    required String firstIp,
    String? name,
    Duration startTimeout = const Duration(minutes: 2),
  }) async {
    final env = Platform.environment;
    final python = env[EmulatorEnv.python] ?? 'python3';
    final p = await Process.start(python, [
      '-I',
      'tool/emulator_bridge/run_bridge_v119.py',
      '--emulator-dir',
      env[EmulatorEnv.v119Dir]!,
      '--amps',
      '$amps',
      '--first-ip',
      firstIp,
      if (name != null) ...['--name', name],
    ]);
    return _await(p, startTimeout);
  }

  static Future<EmulatorBridge> _await(Process p, Duration startTimeout) async {
    final log = <String>[];
    final ready = Completer<List<String>>();
    p.stdout.transform(utf8.decoder).transform(const LineSplitter()).listen((line) {
      if (line.startsWith('READY ') && !ready.isCompleted) {
        ready.complete([for (final a in line.substring(6).split(' ')) a.split(':').first]);
      }
    });
    p.stderr.transform(utf8.decoder).transform(const LineSplitter()).listen(log.add);
    unawaited(
      p.exitCode.then((code) {
        if (!ready.isCompleted) {
          ready.completeError(StateError('bridge exited with $code:\n${log.join('\n')}'));
        }
      }),
    );
    final hosts = await ready.future.timeout(
      startTimeout,
      onTimeout: () {
        p.kill();
        throw TimeoutException('bridge not ready:\n${log.join('\n')}');
      },
    );
    return EmulatorBridge._(p, hosts, log);
  }

  Future<void> stop() async {
    _process.kill();
    await _process.exitCode.timeout(
      const Duration(seconds: 5),
      onTimeout: () {
        _process.kill(ProcessSignal.sigkill);
        return -1;
      },
    );
  }
}
