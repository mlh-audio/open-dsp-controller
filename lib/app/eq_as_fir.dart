import '../core/core.dart';
import 'fleet.dart';
import 'undo_history.dart';

/// How far "EQ as FIR" got.
enum EqAsFirResult {
  done,

  /// Nothing could be sent (offline, locked, another transfer running).
  unavailable,

  /// The read-back did not confirm the FIR; the EQ bands were left alone.
  firFailed,

  /// The FIR is in, but a later part (switch it on, bands off, delays, the
  /// mute) was not confirmed.
  partly,
}

/// "EQ as FIR": loads a FIR computed from EQ bands into an output, switches
/// it on, then switches the bands off that it stands for and delays the
/// amp's other outputs by its latency. Everything is verified and ONE undo
/// step.
abstract final class EqAsFir {
  /// [bandsOff] are the slots the FIR replaces (empty: leave the EQ on).
  /// With [mute] the output is silent from start to end, so the bands never
  /// sound twice.
  static Future<EqAsFirResult> apply(
    Fleet fleet,
    FleetDevice d,
    int ch,
    FirFilter filter, {
    Set<int> bandsOff = const {},
    double delayOthersMs = 0,
    bool mute = true,
  }) async {
    final host = d.host;
    if (!d.controllable) return EqAsFirResult.unavailable;
    final steps = UndoCollector();
    final muteP = DeviceParameter.mute(ch, ChannelIo.output);
    // Muting is part of the transfer, not of the undo step.
    Future<bool> setMute(bool on) async =>
        (await fleet.setChannelValues(host, {muteP: on}, into: UndoCollector()))?.ok ?? false;
    final muted = mute && d.value(muteP) == false && await setMute(true);
    var result = EqAsFirResult.done;
    try {
      final r = await fleet.loadFir(host, ch, filter, mute: mute && !muted, into: steps);
      if (r == null || !r.ok) {
        return result = r == null ? EqAsFirResult.unavailable : EqAsFirResult.firFailed;
      }
      final bypass = DeviceParameter.firBypass(ch);
      if (d.value(bypass) != false) {
        final on = await fleet.setChannelValues(host, {bypass: false}, into: steps);
        // Without the FIR the bands must stay on.
        if (on == null || !on.ok) return result = EqAsFirResult.partly;
      }
      final rest = <DeviceParameter, Object>{
        for (final s in bandsOff)
          if (d.value(DeviceParameter.filterBand(ch, ChannelIo.output, s)) case final FilterBand b
              when b.enabled)
            DeviceParameter.filterBand(ch, ChannelIo.output, s): FilterBand(
              type: b.type,
              enabled: false,
              gainDb: b.gainDb,
              freqHz: b.freqHz,
              q: b.q,
            ),
        if (delayOthersMs > 0)
          for (var o = 0; o < DeviceParameter.channelCount; o++)
            if (o != ch)
              if (d.value(DeviceParameter.delay(o, ChannelIo.output)) case final double ms)
                DeviceParameter.delay(o, ChannelIo.output): ms + delayOthersMs,
      };
      if (rest.isNotEmpty) {
        final w = await fleet.setChannelValues(host, rest, into: steps);
        if (w == null || !w.ok) result = EqAsFirResult.partly;
      }
    } finally {
      if (muted && !await setMute(false)) result = EqAsFirResult.partly;
      fleet.recordCollected(steps, name: d.displayName, what: UndoWhat.eqAsFir);
    }
    return result;
  }

  /// Whether the amp's other outputs can all be delayed by [ms] more.
  static bool canDelayOthers(FleetDevice d, int ch, double ms) {
    final max = d.limits.delayMs(input: false).max;
    for (var o = 0; o < DeviceParameter.channelCount; o++) {
      if (o == ch) continue;
      final now = d.value(DeviceParameter.delay(o, ChannelIo.output));
      if (now is! double || now + ms > max) return false;
    }
    return true;
  }
}
