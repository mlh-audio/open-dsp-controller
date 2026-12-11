import '../core/core.dart';
import 'fleet.dart';
import 'show_session.dart';

/// The next-step hint (addendum section 3): one line at the bottom of the
/// work area, never a dialog. Only steps the app can do today; the live
/// page joins with U6 part 2.
enum NextStep {
  /// The show has no amp yet.
  findAmps,

  /// An amp still carries its device name as label.
  nameAmps,

  /// An amp has no location.
  addLocations,

  /// An output has no name on the device.
  nameOutputs,

  /// The show has amps but no group yet (U6).
  buildGroups,
}

/// The first open step of [session], skipping the ones the user dismissed;
/// null when nothing is left. Amps that are not read yet are left out
/// (nothing about them is known).
NextStep? nextStepOf(ShowSession session, Fleet fleet) {
  bool open(NextStep s) => !session.dismissedHints.contains(s.name);
  if (fleet.devices.isEmpty) return open(NextStep.findAmps) ? NextStep.findAmps : null;
  final read = [
    for (final d in fleet.devices)
      if (session.ampOf(d.host) case final amp?) (d, amp),
  ];
  if (open(NextStep.nameAmps) && read.any((e) => e.$2.label == e.$2.deviceName)) {
    return NextStep.nameAmps;
  }
  if (open(NextStep.addLocations) && read.any((e) => e.$2.location.isEmpty)) {
    return NextStep.addLocations;
  }
  if (open(NextStep.nameOutputs) &&
      read.any(
        (e) =>
            [for (var ch = 0; ch < DeviceParameter.channelCount; ch++) e.$1.speakerName(ch)]
                .any((n) => n != null && n.trim().isEmpty),
      )) {
    return NextStep.nameOutputs;
  }
  if (open(NextStep.buildGroups) && read.isNotEmpty && session.show.groups.isEmpty) {
    return NextStep.buildGroups;
  }
  return null;
}
