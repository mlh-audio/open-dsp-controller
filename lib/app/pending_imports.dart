import 'package:flutter/foundation.dart';

import '../core/core.dart';
import 'fleet.dart';

/// Source settings of the older platform waiting to be sent (DECISIONS
/// 3a): source, analog input, failover chain and source matching have no
/// single command there and go to the amp as one full verified import, which
/// can interrupt the sound for about a second. So they are collected per
/// input first and sent together with "An Amp senden" (or dropped with
/// "Verwerfen"). The newer platform applies them at once (single commands),
/// and nothing is collected for it.
///
/// No I/O of its own: [send] goes through [Fleet.setChannelValues] (one
/// verified import, one undo step).
class PendingImports extends ChangeNotifier {
  PendingImports({required this.live});

  /// True while the open show works with amps (real or demo); offline
  /// there is nothing to interrupt, so nothing is collected.
  final bool Function() live;

  final Map<String, Map<DeviceParameter, Object>> _byHost = {};

  /// Counts [clear]: a send that ends later belongs to another show.
  int _shows = 0;

  /// True if a change of [p] on [d] is collected instead of sent at once.
  bool collects(FleetDevice d, DeviceParameter p) =>
      live() &&
      d.generation == PlatformGeneration.v118 &&
      p.writePathOn(PlatformGeneration.v118) == WritePath.stateImport &&
      p.io == ChannelIo.input &&
      _kinds.contains(p.kind);

  static const Set<ParameterKind> _kinds = {
    ParameterKind.source,
    ParameterKind.analogInput,
    ParameterKind.priorityFirst,
    ParameterKind.prioritySecond,
    ParameterKind.priorityBackup,
    ParameterKind.priorityThreshold,
    ParameterKind.gainMatchingLevel,
    ParameterKind.gainMatchingDelay,
  };

  /// The collected value of [p], or null when nothing is waiting.
  Object? valueOf(String host, DeviceParameter p) => _byHost[host]?[p];

  /// The value the page shows: collected, else the amp's read-back.
  Object? shown(FleetDevice d, DeviceParameter p) => valueOf(d.host, p) ?? d.value(p);

  /// Waiting changes of input [input] of [host].
  Map<DeviceParameter, Object> of(String host, int input) => {
    for (final e in (_byHost[host] ?? const <DeviceParameter, Object>{}).entries)
      if (e.key.channel == input) e.key: e.value,
  };

  int count(String host, int input) => of(host, input).length;

  /// Collects [value] for [p]; a value equal to the amp's read-back drops
  /// the entry again.
  void collect(FleetDevice d, DeviceParameter p, Object value) {
    final m = _byHost.putIfAbsent(d.host, () => {});
    if (d.value(p) == value) {
      if (m.remove(p) == null) return;
    } else {
      m[p] = value;
    }
    if (m.isEmpty) _byHost.remove(d.host);
    notifyListeners();
  }

  /// Drops the waiting changes of [input] of [host].
  void discard(String host, int input) {
    final m = _byHost[host];
    if (m == null) return;
    m.removeWhere((p, _) => p.channel == input);
    if (m.isEmpty) _byHost.remove(host);
    notifyListeners();
  }

  /// Sends the waiting changes of [input] of [host] as one verified write.
  /// They leave the list at once: the page shows the amp's values (sending,
  /// then confirmed or deviating) from here on. If nothing was sent (amp
  /// gone or locked), they wait again; newer changes win.
  Future<ParameterWriteResult?> send(Fleet fleet, String host, int input) async {
    final values = of(host, input);
    if (values.isEmpty) return null;
    discard(host, input);
    final show = _shows;
    final r = await fleet.setChannelValues(host, values);
    if (r == null && show == _shows) {
      final m = _byHost.putIfAbsent(host, () => {});
      for (final e in values.entries) {
        m.putIfAbsent(e.key, () => e.value);
      }
      notifyListeners();
    }
    return r;
  }

  /// Everything not sent yet, per host; nothing is left waiting.
  Map<String, Map<DeviceParameter, Object>> takeAll() {
    final all = {for (final e in _byHost.entries) e.key: Map.of(e.value)};
    clear();
    return all;
  }

  /// Forgets everything (show closed).
  void clear() {
    _shows++;
    if (_byHost.isEmpty) return;
    _byHost.clear();
    notifyListeners();
  }
}
