import '../core/core.dart';
import 'fleet.dart';
import 'undo_history.dart';

/// Why undoing (or redoing) a step can harm a speaker: the same level 3
/// cases that ask for a red hold when the user makes the change by hand
/// (design v4, DECISIONS 14).
enum UndoDangerKind {
  /// A limiter threshold rises above the output's speaker limit.
  limiterRaise,
  limiterOff,
  highPassOff,

  /// All filters of a channel are bypassed while its high-pass is on.
  bypass,

  /// Either direction changes the gain of the output.
  outputMode,

  /// An active FIR is replaced by pass-through or bypassed.
  firOff,
}

/// One danger of a step, on one channel of one amp.
typedef UndoDanger = ({UndoDangerKind kind, FleetDevice device, ChannelIo io, int channel});

/// The dangers of writing the next undo (or redo) step of [fleet], each
/// kind once per channel. Empty: safe to write without asking.
List<UndoDanger> undoDangers(
  Fleet fleet, {
  required bool undo,
  required SpeakerLimit? Function(String host, int ch) limitOf,
}) {
  final step = undo ? fleet.history.nextUndo : fleet.history.nextRedo;
  final out = <UndoDanger>{};
  for (final part in step?.writes ?? const <UndoStep>[]) {
    final d = fleet.device(part.host);
    if (d == null) continue;
    void add(UndoDangerKind kind, ChannelIo io, int ch) =>
        out.add((kind: kind, device: d, io: io, channel: ch));
    for (final MapEntry(key: p, value: next) in (undo ? part.before : part.after).entries) {
      final ch = p.channel;
      final now = d.value(p);
      if (ch == null || now == null || now == next) continue;
      final io = p.io ?? ChannelIo.output;
      switch (p.kind) {
        case ParameterKind.rmsThreshold || ParameterKind.peakThreshold:
          final limit = limitOf(d.host, ch);
          final max = p.kind == ParameterKind.rmsThreshold ? limit?.rmsVrms : limit?.peakVp;
          if (max != null && next is num && now is num && next > now + 0.05 && next > max + 0.05) {
            add(UndoDangerKind.limiterRaise, io, ch);
          }
        case ParameterKind.rmsBypass || ParameterKind.peakBypass:
          if (next == true) add(UndoDangerKind.limiterOff, io, ch);
        case ParameterKind.filterBand when p.index == highPassSlot:
          if (next is FilterBand && !next.enabled && now is FilterBand && now.enabled) {
            if (_reachesSpeaker(d, io, ch)) add(UndoDangerKind.highPassOff, io, ch);
          }
        case ParameterKind.channelBypass:
          final hp = d.value(DeviceParameter.filterBand(ch, io, highPassSlot));
          if (next == true && hp is FilterBand && hp.enabled && _reachesSpeaker(d, io, ch)) {
            add(UndoDangerKind.bypass, io, ch);
          }
        case ParameterKind.outputMode:
          add(UndoDangerKind.outputMode, io, ch);
        case ParameterKind.firBypass:
          if (next == true && !(d.firs[ch]?.filter?.isUnitImpulse ?? false)) {
            add(UndoDangerKind.firOff, io, ch);
          }
        default:
          break;
      }
    }
    for (final e in (undo ? part.firBefore : part.firAfter).entries) {
      final now = d.firs[e.key]?.filter;
      final active = d.value(DeviceParameter.firBypass(e.key)) != true;
      if (active && e.value.isUnitImpulse && !(now?.isUnitImpulse ?? false)) {
        add(UndoDangerKind.firOff, ChannelIo.output, e.key);
      }
    }
  }
  return out.toList();
}

/// An input that feeds no output cannot harm a speaker.
bool _reachesSpeaker(FleetDevice d, ChannelIo io, int ch) =>
    io == ChannelIo.output ||
    [
      for (var o = 0; o < DeviceParameter.channelCount; o++)
        d.value(DeviceParameter.matrixMute(o, ch)),
    ].contains(false);
