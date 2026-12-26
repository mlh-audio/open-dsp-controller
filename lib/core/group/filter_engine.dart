import '../model/filter_band.dart';
import '../model/filter_response.dart';
import '../model/float32.dart';
import '../model/sd_v118.dart';
import '../model/validation.dart';
import '../problem/problem.dart';
import '../protocol/filter_commands.dart';
import '../protocol/frame.dart';
import '../protocol/function_codes.dart';
import '../session/device_session.dart';

/// One channel EQ (input or output) on one device.
class ChannelRef {
  const ChannelRef(this.session, this.channel, [this.io = ChannelIo.input]);
  final DeviceSession session;
  final int channel;
  final ChannelIo io;

  @override
  String toString() => '${session.address}/ch${channel + 1}/${io.name}';
}

/// Honest per-member outcome of a filter operation.
class MemberResult {
  MemberResult(this.member, this.transaction);
  final ChannelRef member;
  final TransactionResult transaction;
  bool get ok => transaction.ok;
  String? get error => transaction.error;
  AppProblem? get problem => transaction.problem;

  @override
  String toString() => '$member: ${ok ? 'OK' : 'FAILED ($error)'}';
}

class GroupResult {
  GroupResult(this.members);
  final List<MemberResult> members;
  bool get allOk => members.every((m) => m.ok);
  List<MemberResult> get failed => members.where((m) => !m.ok).toList();
}

/// Commands that move [current] to [target] in one slot, sending only the
/// fields that differ (compared at float32 precision).
///
/// If the band gets switched on, its values are written first and the type
/// last; if it gets switched off, the type is written first. That way a band
/// is never briefly active with stale values.
///
/// A shelf rings if its Q is too high for its gain ([FilterDesign.shelfQ]),
/// so a band that turns into a shelf also gets its values first, and Q goes
/// before the gain when it gets lower.
List<Command> planBandDelta({
  required int channel,
  required ChannelIo io,
  required int slot,
  required FilterBand current,
  required BandTarget target,
}) {
  final params = <Command>[];
  bool shelf(int type) => peqSlots.contains(slot) && (PeqType.fromCode(type)?.isShelf ?? false);
  final gain = target.gainDb;
  final freq = target.freqHz;
  final gainChanged = gain != null && toFloat32(gain) != toFloat32(current.gainDb);
  final freqChanged = freq != null && toFloat32(freq) != toFloat32(current.freqHz);
  if (freqChanged && gainChanged) {
    params.add(
      FilterCommands.freqBoost(channel: channel, io: io, slot: slot, freqHz: freq, gainDb: gain),
    );
  } else if (freqChanged) {
    params.add(FilterCommands.freq(channel: channel, io: io, slot: slot, freqHz: freq));
  } else if (gainChanged) {
    params.add(FilterCommands.boost(channel: channel, io: io, slot: slot, gainDb: gain));
  }
  final q = target.q;
  if (q != null && toFloat32(q) != toFloat32(current.q)) {
    final cmd = FilterCommands.q(channel: channel, io: io, slot: slot, q: q);
    q < current.q && shelf(target.type ?? current.type) ? params.insert(0, cmd) : params.add(cmd);
  }

  final rawType = encodeFilterType(
    target.type ?? current.type,
    enabled: target.enabled ?? current.enabled,
  );
  if (rawType == current.rawType) return params;
  final typeCmd = FilterCommands.type(channel: channel, io: io, slot: slot, rawType: rawType);
  final turningOn = rawType >= 0 && !current.enabled;
  final toShelf = rawType >= 0 && shelf(rawType) && !shelf(current.type);
  return turningOn || toShelf ? [...params, typeCmd] : [typeCmd, ...params];
}

/// Verified, non-destructive filter writes.
class FilterEngine {
  const FilterEngine({this.limits = const FilterLimits()});

  final FilterLimits limits;

  /// Group EQ: writes only parametric slots 1-8 on every member.
  ///
  /// High-pass (slot 0) and low-pass (slot 9) are never written, and the
  /// read-back of every member must show them unchanged. All values are
  /// validated before anything is sent. Members run in parallel, each on its
  /// own device session; the result lists every member individually.
  Future<GroupResult> applyGroupEq(List<ChannelRef> members, Map<int, BandTarget> bands) async {
    for (final slot in bands.keys) {
      if (!peqSlots.contains(slot)) {
        throw ValidationException(
          'group EQ may only write PEQ slots ${peqSlots.first}-${peqSlots.last}, not slot $slot',
        );
      }
    }
    _validate(bands);
    final results = await Future.wait(members.map((m) => _setBands(m, bands, label: 'group-eq')));
    return GroupResult(results);
  }

  /// Explicit write to any slots of one channel (including HP/LP).
  /// All slots not named in [bands] must read back unchanged.
  Future<MemberResult> setChannelBands(ChannelRef channel, Map<int, BandTarget> bands) {
    _validate(bands);
    return _setBands(channel, bands, label: 'channel-eq');
  }

  void _validate(Map<int, BandTarget> bands) {
    if (bands.isEmpty) throw ValidationException('no bands given');
    bands.forEach((slot, t) => limits.validate(t, slot: slot));
  }

  Future<MemberResult> _setBands(
    ChannelRef m,
    Map<int, BandTarget> bands, {
    required String label,
  }) async {
    final untouched = [
      for (var s = 0; s < filterSlotCount; s++)
        if (!bands.containsKey(s)) s,
    ];
    final tx = await m.session.transact(
      label: '$label ${m.channel}/${m.io.name} slots ${bands.keys.toList()}',
      plan: (SdImageV118 sd) => [
        for (final e in bands.entries)
          ...planBandDelta(
            channel: m.channel,
            io: m.io,
            slot: e.key,
            current: sd.band(m.channel, m.io, e.key),
            target: e.value,
          ),
      ],
      verify: (before, after) {
        for (final e in bands.entries) {
          final got = after.band(m.channel, m.io, e.key);
          if (!e.value.isSatisfiedBy(got)) return 'slot ${e.key} reads $got, wanted ${e.value}';
        }
        for (final s in untouched) {
          if (before.band(m.channel, m.io, s) != after.band(m.channel, m.io, s)) {
            return 'slot $s changed during $label';
          }
        }
        return null;
      },
    );
    return MemberResult(m, tx);
  }
}
