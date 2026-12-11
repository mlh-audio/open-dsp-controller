import 'package:flutter/foundation.dart';

import '../core/core.dart';
import 'fleet.dart';

/// Where a current problem belongs; the UI jumps there from the list.
enum ProblemPlace { app, network, device, channel, parameter }

/// One problem that is true right now (error catalogue, F1b): a device
/// that is offline, a channel in protection, a value the amp did not take.
/// It leaves the list by itself once the cause is gone; the event log
/// keeps the history.
@immutable
class ActiveProblem {
  const ActiveProblem({
    required this.key,
    required this.problem,
    required this.place,
    required this.since,
    this.host,
    this.deviceName,
    this.io,
    this.channel,
    this.parameter,
    this.dismissible = false,
  });

  /// Stable identity (`dev:<host>:<CODE>` …): the same problem keeps its
  /// key and its [since] time while it lasts.
  final String key;
  final AppProblem problem;
  final ProblemPlace place;

  /// When the app first saw it (wall clock of the event log).
  final DateTime since;
  final String? host;

  /// The amp's name as the user sees it.
  final String? deviceName;
  final ChannelIo? io;
  final int? channel;
  final DeviceParameter? parameter;

  /// A one-off problem (mute all partial, unexpected error) the user
  /// clears; derived problems clear themselves.
  final bool dismissible;

  ProblemCode get code => problem.code;
  ProblemSeverity get severity => problem.effectiveSeverity;

  /// Counts in the top bar: warnings and errors.
  bool get counts => severity == ProblemSeverity.warning || severity == ProblemSeverity.error;

  ActiveProblem _since(DateTime t) => ActiveProblem(
    key: key,
    problem: problem,
    place: place,
    since: t,
    host: host,
    deviceName: deviceName,
    io: io,
    channel: channel,
    parameter: parameter,
    dismissible: dismissible,
  );

  bool _same(ActiveProblem o) => o.key == key && o.problem == problem && o.deviceName == deviceName;
}

/// The input of [ProblemCenter]: what the app knows right now.
abstract interface class ProblemSource implements Listenable {
  Fleet? get fleet;

  /// Live mode could not open the network.
  AppProblem? get transportProblem;
}

/// Collects the problems that are true right now from the fleet (device
/// health, channel status, parameters the amp did not take), the network,
/// and one-off reports. Notifies only when the list changes, so the top bar
/// counter does not rebuild on every heartbeat.
class ProblemCenter extends ChangeNotifier {
  ProblemCenter(this.source, {DateTime Function()? clock}) : _clock = clock ?? DateTime.now {
    source.addListener(_update);
  }

  final ProblemSource source;
  final DateTime Function() _clock;

  List<ActiveProblem> _current = const [];
  final Map<String, ActiveProblem> _reported = {};
  final Map<String, DateTime> _firstSeen = {};

  /// Heartbeat listeners per amp (channel status comes with the heartbeat,
  /// which does not notify the fleet).
  final Map<FleetDevice, VoidCallback> _telemetry = {};
  bool _disposed = false;

  /// Current problems, worst first, then oldest first.
  List<ActiveProblem> get current => _current;

  /// Warnings and errors (the number in the top bar).
  int get count => _current.where((p) => p.counts).length;

  /// Worst severity of the counted problems, or null.
  ProblemSeverity? get worst {
    ProblemSeverity? w;
    for (final p in _current) {
      if (!p.counts) continue;
      if (w == null || p.severity.index > w.index) w = p.severity;
    }
    return w;
  }

  /// Current problems of one amp (its card shows them).
  List<ActiveProblem> ofDevice(String host) => [
    for (final p in _current)
      if (p.host == host) p,
  ];

  /// Adds a one-off problem (mute all partial, unexpected error). It stays
  /// until [dismiss]; a second report with the same code and host
  /// replaces it.
  void report(AppProblem problem, {String? host, String? deviceName}) {
    final key = 'once:${host ?? '-'}:${problem.code.id}';
    _reported[key] = ActiveProblem(
      key: key,
      problem: problem,
      place: host == null ? ProblemPlace.app : ProblemPlace.device,
      since: _clock(),
      host: host,
      deviceName: deviceName,
      dismissible: true,
    );
    _update();
  }

  void dismiss(String key) {
    if (_reported.remove(key) != null) _update();
  }

  /// Recomputes the list now (tests; the center also follows [source]).
  void refresh() => _update();

  void _update() {
    if (_disposed) return;
    final fleet = source.fleet;
    _syncTelemetry(fleet);
    final next = <ActiveProblem>[];
    void add(
      String key,
      AppProblem problem,
      ProblemPlace place, {
      FleetDevice? d,
      ChannelIo? io,
      int? channel,
      DeviceParameter? parameter,
    }) {
      next.add(
        ActiveProblem(
          key: key,
          problem: problem,
          place: place,
          since: _firstSeen[key] ?? _clock(),
          host: d?.host,
          deviceName: d?.displayName,
          io: io,
          channel: channel,
          parameter: parameter,
        ),
      );
    }

    final transport = source.transportProblem;
    if (transport != null) add('net:${transport.code.id}', transport, ProblemPlace.network);
    final network = fleet?.networkProblem;
    if (network != null) add('net:${network.code.id}', network, ProblemPlace.network);

    for (final d in fleet?.devices ?? const <FleetDevice>[]) {
      final h = d.health;
      final host = d.host;
      final facts = {ProblemFact.host: host, ProblemFact.deviceName: d.displayName};
      switch (h) {
        case FleetHealth.unsupported:
          final p =
              d.supportProblem ?? AppProblem(ProblemCode.devUnsupportedFirmware, facts: facts);
          add('dev:$host:${p.code.id}', p, ProblemPlace.device, d: d);
          continue;
        case FleetHealth.noAnswer:
          add(
            'dev:$host:${ProblemCode.devNoAnswer.id}',
            AppProblem(ProblemCode.devNoAnswer, facts: facts),
            ProblemPlace.device,
            d: d,
          );
          continue;
        case FleetHealth.offline:
          add(
            'dev:$host:${ProblemCode.devOffline.id}',
            AppProblem(ProblemCode.devOffline, facts: facts),
            ProblemPlace.device,
            d: d,
          );
          continue;
        case FleetHealth.telemetryStale:
          add(
            'dev:$host:${ProblemCode.devTelemetryStale.id}',
            AppProblem(ProblemCode.devTelemetryStale, facts: facts),
            ProblemPlace.device,
            d: d,
          );
        default:
          break;
      }
      final s = d.state;
      final own = s?.problem;
      if (own != null) add('dev:$host:${own.code.id}', own, ProblemPlace.device, d: d);
      if (s != null && s.foreignLock) {
        add(
          'dev:$host:${ProblemCode.devLockedForeign.id}',
          AppProblem(ProblemCode.devLockedForeign, facts: facts),
          ProblemPlace.device,
          d: d,
        );
      }
      _addParameters(d, add);
      _addFir(d, add);
      if (h != FleetHealth.telemetryStale) _addChannels(d, add);
    }

    next.addAll(_reported.values);
    next.sort((a, b) {
      final s = b.severity.index.compareTo(a.severity.index);
      return s != 0 ? s : a.since.compareTo(b.since);
    });
    // Keep the first-seen time of problems that last; forget the rest.
    _firstSeen
      ..removeWhere((k, _) => !next.any((p) => p.key == k))
      ..addAll({for (final p in next) p.key: _firstSeen[p.key] ?? p.since});
    final fixed = [for (final p in next) p._since(_firstSeen[p.key]!)];
    if (_equal(fixed, _current)) return;
    _current = List.unmodifiable(fixed);
    notifyListeners();
  }

  /// FIR read or transfer that failed; clears with the next good read or
  /// transfer of that output.
  static void _addFir(
    FleetDevice d,
    void Function(
      String key,
      AppProblem problem,
      ProblemPlace place, {
      FleetDevice? d,
      ChannelIo? io,
      int? channel,
      DeviceParameter? parameter,
    })
    add,
  ) {
    final failed = <int, AppProblem>{
      ...d.firReadProblems,
      for (final e in d.firResults.entries)
        if (!e.value.ok && e.value.problem != null) e.key: e.value.problem!,
    };
    for (final e in failed.entries) {
      add(
        'fir:${d.host}:${e.key}:${e.value.code.id}',
        e.value.copyWith(facts: {ProblemFact.host: d.host, ProblemFact.deviceName: d.displayName}),
        ProblemPlace.channel,
        d: d,
        io: ChannelIo.output,
        channel: e.key,
      );
    }
  }

  void _addParameters(
    FleetDevice d,
    void Function(
      String key,
      AppProblem problem,
      ProblemPlace place, {
      FleetDevice? d,
      ChannelIo? io,
      int? channel,
      DeviceParameter? parameter,
    })
    add,
  ) {
    final store = d.parameters?.store;
    if (store == null) return;
    for (final state in const [ParameterSyncState.deviating, ParameterSyncState.unverified]) {
      for (final p in store.inState(state)) {
        final e = store.entry(p);
        final code = state == ParameterSyncState.deviating
            ? ProblemCode.writeDeviating
            : (_peakKinds.contains(p.kind)
                  ? ProblemCode.limPeakUnverified
                  : ProblemCode.writeNoReadback);
        add(
          'par:${d.host}:${p.name}:${code.id}',
          AppProblem(
            code,
            facts: {
              ProblemFact.host: d.host,
              ProblemFact.deviceName: d.displayName,
              ProblemFact.parameter: p.name,
              ProblemFact.channel: p.channel,
              ProblemFact.io: p.io?.name,
              ProblemFact.requested: e.target,
              ProblemFact.deviceValue: e.deviceValue,
            },
            technical: e.note,
          ),
          ProblemPlace.parameter,
          d: d,
          io: p.io,
          channel: p.channel,
          parameter: p,
        );
      }
    }
  }

  void _addChannels(
    FleetDevice d,
    void Function(
      String key,
      AppProblem problem,
      ProblemPlace place, {
      FleetDevice? d,
      ChannelIo? io,
      int? channel,
      DeviceParameter? parameter,
    })
    add,
  ) {
    final t = d.telemetry;
    if (t == null) return;
    for (var i = 0; i < t.channels.length; i++) {
      final status = t.channels[i].status;
      final code = channelProblemCode(status.condition);
      if (code == null) continue;
      add(
        'ch:${d.host}:$i:${code.id}',
        AppProblem(
          code,
          facts: {
            ProblemFact.host: d.host,
            ProblemFact.deviceName: d.displayName,
            ProblemFact.channel: i,
            ProblemFact.io: ChannelIo.output.name,
            ProblemFact.statusCode: status.code,
          },
          technical: status.label,
        ),
        ProblemPlace.channel,
        d: d,
        io: ChannelIo.output,
        channel: i,
      );
    }
  }

  static const _peakKinds = {
    ParameterKind.peakHold,
    ParameterKind.peakDecay,
    ParameterKind.peakThreshold,
    ParameterKind.peakBypass,
  };

  /// The code of a channel status worth listing. Clip and limiting come and
  /// go with the music (the meters show them); they are not listed.
  static ProblemCode? channelProblemCode(ChannelCondition c) => switch (c) {
    ChannelCondition.fault => ProblemCode.chFault,
    ChannelCondition.shortCircuit || ChannelCondition.overload => ProblemCode.chShortOverload,
    ChannelCondition.dcProtect => ProblemCode.chDcProtect,
    ChannelCondition.powerError => ProblemCode.chPowerError,
    ChannelCondition.overTemperature => ProblemCode.chOverTemp,
    ChannelCondition.openLoad => ProblemCode.chOpenLoad,
    ChannelCondition.unknown => ProblemCode.chUnknown,
    _ => null,
  };

  void _syncTelemetry(Fleet? fleet) {
    final devices = fleet?.devices ?? const <FleetDevice>[];
    for (final d in _telemetry.keys.toList()) {
      if (!devices.contains(d)) d.telemetryListenable.removeListener(_telemetry.remove(d)!);
    }
    for (final d in devices) {
      if (_telemetry.containsKey(d)) continue;
      void listener() => _update();
      _telemetry[d] = listener;
      d.telemetryListenable.addListener(listener);
    }
  }

  static bool _equal(List<ActiveProblem> a, List<ActiveProblem> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (!a[i]._same(b[i])) return false;
    }
    return true;
  }

  @override
  void dispose() {
    _disposed = true;
    source.removeListener(_update);
    for (final e in _telemetry.entries) {
      e.key.telemetryListenable.removeListener(e.value);
    }
    _telemetry.clear();
    super.dispose();
  }
}
