import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../app/event_log.dart';
import '../app/fleet.dart';
import '../core/core.dart';
import '../demo/demo_fleet.dart';
import '../l10n/app_localizations.dart';
import 'problem_texts.dart';

export '../l10n/app_localizations.dart';

extension L10nContext on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this);
}

/// Localised texts for engine enums. The engine stays English; every word
/// the user sees comes from the ARB files (section 14.3).
extension AppLocalizationsX on AppLocalizations {
  String health(FleetHealth h) => switch (h) {
    FleetHealth.inSync => healthInSync,
    FleetHealth.sending => healthSending,
    FleetHealth.deviating => healthDeviating,
    FleetHealth.error => healthError,
    FleetHealth.locked => healthLocked,
    FleetHealth.telemetryStale => healthTelemetryStale,
    FleetHealth.offline => healthOffline,
    FleetHealth.connecting => healthConnecting,
    FleetHealth.noAnswer => healthNoAnswer,
    FleetHealth.unsupported => healthUnsupported,
  };

  /// Input source code (0 analog, 1 network audio, 2 AES, 3 automatic;
  /// order [derived]).
  String source(int code) => switch (code) {
    0 => sourceAnalog,
    1 => sourceNetwork,
    2 => sourceAes,
    3 => sourceAuto,
    _ => sourceUnknown(code),
  };

  /// `In 1` / `Out 1`.
  String channel(ChannelIo io, int index) =>
      io == ChannelIo.input ? channelIn(index + 1) : channelOut(index + 1);

  String parameterState(ParameterSyncState s) => switch (s) {
    ParameterSyncState.unknown => paramUnknown,
    ParameterSyncState.confirmed => paramConfirmed,
    ParameterSyncState.sending => paramSending,
    ParameterSyncState.deviating => paramDeviating,
    ParameterSyncState.unverified => paramUnverified,
    ParameterSyncState.changedOnDevice => paramChangedOnDevice,
  };

  String channelStatus(ChannelStatus s) => switch (s.condition) {
    ChannelCondition.active => condActive,
    ChannelCondition.standby => condStandby,
    ChannelCondition.fault => condFault,
    ChannelCondition.openLoad => condOpenLoad,
    ChannelCondition.warning => condWarning,
    ChannelCondition.shortCircuit => condShortCircuit,
    ChannelCondition.overload => condOverload,
    ChannelCondition.clip => condClip,
    ChannelCondition.dcProtect => condDcProtect,
    ChannelCondition.powerError => condPowerError,
    ChannelCondition.idle => condIdle,
    ChannelCondition.overTemperature => condOverTemperature,
    ChannelCondition.limiting => condLimiting,
    ChannelCondition.sleep => condSleep,
    ChannelCondition.unknown => condUnknown(s.code),
  };

  String platform(PlatformGeneration? g) => switch (g) {
    PlatformGeneration.v118 => platformOlder,
    PlatformGeneration.v119 => platformNewer,
    _ => platformUnknown,
  };

  String scenario(DemoScenario s, PlatformGeneration generation) => switch (s.kind) {
    DemoScenarioKind.normal => scenarioNormal,
    DemoScenarioKind.deviating => scenarioDeviating,
    DemoScenarioKind.unverifiedPeak => scenarioUnverifiedPeak,
    DemoScenarioKind.foreignLock => scenarioForeignLock,
    DemoScenarioKind.telemetryStale => scenarioTelemetryStale,
    DemoScenarioKind.offline => scenarioOffline,
    DemoScenarioKind.channelStatus => scenarioChannelStatus(
      channelStatus(ChannelStatus.decode(generation, s.statusCode!)),
    ),
  };

  String event(LogEvent e) {
    final text = switch (e.kind) {
      // A coded problem reads as its catalogue title.
      EventKind.problem || EventKind.transportFailed when e.code != null => problemTitle(e.code!),
      EventKind.modeLive => evModeLive,
      EventKind.modeDemo => evModeDemo,
      EventKind.modeOffline => evModeOffline,
      EventKind.hostAdded => evHostAdded,
      EventKind.hostRemoved => evHostRemoved,
      EventKind.transportFailed => evTransportFailed,
      EventKind.deviceConnecting => healthConnecting,
      EventKind.deviceNoAnswer => healthNoAnswer,
      EventKind.deviceOnline => evDeviceOnline,
      EventKind.deviceInSync => healthInSync,
      EventKind.deviceOffline => healthOffline,
      EventKind.deviceError => healthError,
      EventKind.deviceLocked => healthLocked,
      EventKind.deviceDeviating => healthDeviating,
      EventKind.deviceTelemetryStale => healthTelemetryStale,
      EventKind.deviceUnsupported => evDeviceUnsupported,
      EventKind.uiLocked => evUiLocked,
      EventKind.uiUnlocked => evUiUnlocked,
      EventKind.uiOperate => evUiOperate,
      EventKind.muteAllJoined => evMuteAllJoined,
      EventKind.writeConfirmed => evWriteConfirmed,
      EventKind.writeDeviating => evWriteDeviating,
      EventKind.writeFailed => evWriteFailed,
      EventKind.muteAll => evMuteAll,
      EventKind.unmuteAll => evUnmuteAll,
      EventKind.mutesRestored => evMutesRestored,
      EventKind.undone => evUndone,
      EventKind.redone => evRedone,
      EventKind.changedOnDevice => paramChangedOnDevice,
      EventKind.showOpened => evShowOpened,
      EventKind.showOpenFailed => evShowOpenFailed,
      EventKind.showSaveFailed => evShowSaveFailed,
      EventKind.showSaved => evShowSaved,
      EventKind.showSent => evShowSent,
      EventKind.showTaken => evShowTaken,
      EventKind.sceneStored => evSceneStored,
      EventKind.sceneRecalled => evSceneRecalled,
      EventKind.sceneNamesCleared => evSceneNamesCleared,
      EventKind.presetImported => evPresetImported,
      EventKind.presetExported => evPresetExported,
      EventKind.networkChanged => evNetworkChanged,
      EventKind.networkReverted => evNetworkReverted,
      EventKind.networkNotFound => evNetworkNotFound,
      EventKind.hostMoved => evHostMoved,
      EventKind.firLoaded => evFirLoaded,
      EventKind.firRemoved => evFirRemoved,
      EventKind.firFailed => evFirFailed,
      EventKind.speakerPresetApplied => evSpeakerPresetApplied,
      EventKind.speakerPresetUnlocked => evSpeakerPresetUnlocked,
      EventKind.speakerPresetLocked => evSpeakerPresetLocked,
      EventKind.problem => evProblem,
    };
    return e.detail == null ? text : '$text: ${e.detail}';
  }

  String discoveryStatus(DiscoveryStatus s) => switch (s) {
    DiscoveryStatus.normal => discNormal,
    DiscoveryStatus.standby => condStandby,
    DiscoveryStatus.fault => condFault,
    DiscoveryStatus.clip => condClip,
    DiscoveryStatus.temperature => condOverTemperature,
    DiscoveryStatus.sleep => condSleep,
    DiscoveryStatus.unknown => discUnknown,
  };

  String severity(EventSeverity s) => switch (s) {
    EventSeverity.info => severityInfo,
    EventSeverity.warning => severityWarning,
    EventSeverity.error => severityError,
  };
}

/// Numbers in the locale's format (`−3,5` in German) with a real minus sign.
String formatNumber(double value, String locale, {int decimals = 1}) {
  final f = NumberFormat.decimalPatternDigits(locale: locale, decimalDigits: decimals);
  final text = f.format(value.abs());
  return value < 0 && text.replaceAll(RegExp(r'[0.,\s]'), '').isNotEmpty ? '−$text' : text;
}

/// Parses numeric entry: accepts `,` and `.` as decimal separator, a minus
/// or real minus sign, and surrounding spaces. Returns null otherwise.
/// Thousands separators are not accepted (ambiguous between locales).
double? parseNumber(String input) {
  final s = input.trim().replaceAll('−', '-').replaceAll(',', '.');
  if (!RegExp(r'^[+-]?(\d+(\.\d*)?|\.\d+)$').hasMatch(s)) return null;
  return double.tryParse(s);
}
