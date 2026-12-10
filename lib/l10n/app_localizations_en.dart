// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Open DSP Controller';

  @override
  String get navOverview => 'Overview';

  @override
  String get navGroups => 'Groups';

  @override
  String get navPresets => 'Presets & files';

  @override
  String get navSettings => 'Settings';

  @override
  String get modeLive => 'Live';

  @override
  String get modeDemo => 'Demo';

  @override
  String get modeSwitchLabel => 'Mode';

  @override
  String get demoBanner => 'DEMO – no real amp';

  @override
  String get lockUi => 'Lock controls (view only)';

  @override
  String get unlockHold => 'Hold to unlock';

  @override
  String get uiLockedBanner => 'View only – controls are locked';

  @override
  String get moreMenu => 'More';

  @override
  String get about => 'About';

  @override
  String get summaryNoDevices => 'No amps';

  @override
  String summaryAllInSync(int count, int total) {
    return '$count/$total in sync';
  }

  @override
  String summaryWorst(int count, String state) {
    return '$count $state';
  }

  @override
  String get healthInSync => 'in sync';

  @override
  String get healthSending => 'sending';

  @override
  String get healthDeviating => 'deviating';

  @override
  String get healthError => 'error';

  @override
  String get healthLocked => 'locked';

  @override
  String get healthTelemetryStale => 'telemetry stale';

  @override
  String get healthOffline => 'offline';

  @override
  String get healthConnecting => 'connecting…';

  @override
  String get healthNoAnswer => 'no answer';

  @override
  String get healthUnsupported => 'not supported';

  @override
  String get paramUnknown => 'not read yet';

  @override
  String get paramConfirmed => 'confirmed';

  @override
  String get paramSending => 'sending';

  @override
  String get paramDeviating => 'deviating';

  @override
  String get paramUnverified => 'unverified';

  @override
  String get paramChangedOnDevice => 'changed on device';

  @override
  String get unconfirmedFunction => 'Unconfirmed function: not yet checked on a real amp';

  @override
  String get condActive => 'Active';

  @override
  String get condStandby => 'Standby';

  @override
  String get condFault => 'Protect / fault';

  @override
  String get condOpenLoad => 'Open load (hint)';

  @override
  String get condWarning => 'Warning';

  @override
  String get condShortCircuit => 'Short / overload';

  @override
  String get condOverload => 'Overload';

  @override
  String get condClip => 'Clip';

  @override
  String get condDcProtect => 'DC protect';

  @override
  String get condPowerError => 'Power error';

  @override
  String get condIdle => 'Idle';

  @override
  String get condOverTemperature => 'Over temperature';

  @override
  String get condLimiting => 'Limiting';

  @override
  String get condSleep => 'Sleep';

  @override
  String condUnknown(int code) {
    return 'Status $code';
  }

  @override
  String channelOut(int number) {
    return 'Out $number';
  }

  @override
  String get platformOlder => 'Older platform';

  @override
  String get platformNewer => 'Newer platform';

  @override
  String get platformUnknown => 'Platform unknown';

  @override
  String get emptyLiveTitle => 'No amps yet';

  @override
  String get emptyLiveBody => 'Search the network or add an amp by its IP address.';

  @override
  String get emptyLiveTryDemo => 'Try the demo';

  @override
  String get manualIpLabel => 'Manual IP';

  @override
  String get manualIpHint => 'e.g. 192.168.1.20 or 127.0.0.2';

  @override
  String get addHost => 'Add';

  @override
  String get invalidIp => 'Not a valid IPv4 address';

  @override
  String removeHost(String host) {
    return 'Remove $host';
  }

  @override
  String transportFailed(String detail) {
    return 'The network could not be opened: $detail';
  }

  @override
  String get comingLater => 'This area follows in a later version.';

  @override
  String get demoScenario => 'Scenario';

  @override
  String get scenarioNormal => 'Normal';

  @override
  String get scenarioDeviating => 'Deviating values';

  @override
  String get scenarioUnverifiedPeak => 'Peak limiter unverified';

  @override
  String get scenarioForeignLock => 'Import by another controller';

  @override
  String get scenarioTelemetryStale => 'Telemetry stale';

  @override
  String get scenarioOffline => 'Offline';

  @override
  String scenarioChannelStatus(String status) {
    return 'Out 2: $status';
  }

  @override
  String meterSemantics(String channel) {
    return '$channel signal';
  }

  @override
  String get settingsLanguage => 'Language';

  @override
  String get languageSystem => 'System';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageGerman => 'Deutsch';

  @override
  String get settingsTheme => 'Theme';

  @override
  String get themeDark => 'Dark';

  @override
  String get themeLight => 'Light';

  @override
  String get themeSystem => 'Follow system';

  @override
  String get settingsNetwork => 'Network';

  @override
  String get settingsNetworkInterface => 'Network interface for discovery';

  @override
  String get settingsNetworkInterfaceAuto => 'Automatic (selection follows)';

  @override
  String get settingsManualHosts => 'Manual IPs';

  @override
  String get settingsNoManualHosts => 'No manual IPs';

  @override
  String get settingsFunctions => 'Functions';

  @override
  String get settingsShowUnconfirmed => 'Show unconfirmed functions';

  @override
  String get settingsShowUnconfirmedHint => 'For example the dynamic EQ editor. Off by default.';

  @override
  String get settingsOutputLevel => 'Output level column in the overview';

  @override
  String get settingsFirMute => 'Mute channel during FIR load';

  @override
  String get settingsLegacyConversion => 'Older-platform files on the newer platform';

  @override
  String get conversionFirmware => 'Firmware converts';

  @override
  String get conversionLiteral => 'Take values literally';

  @override
  String get settingsKeepAwake => 'Keep screen awake (iPad)';

  @override
  String get settingsUiLockPin => 'PIN for the control lock';

  @override
  String get settingsFollows => 'follows';

  @override
  String get settingsDiagnostics => 'Diagnostics';

  @override
  String get settingsCopyLog => 'Copy event log';

  @override
  String get logCopied => 'Event log copied';

  @override
  String get settingsHardwareCheck => 'Hardware check status';

  @override
  String get settingsAboutLicences => 'About and licences';

  @override
  String get settingsSessionOnly => 'Settings are kept until the app closes; saving them follows.';

  @override
  String get aboutDescription => 'Controller for 4-channel DSP power amplifiers.';

  @override
  String aboutVersion(String version, String build) {
    return 'Version $version (build $build)';
  }

  @override
  String get aboutPreRelease => 'Pre-release';

  @override
  String aboutCopyright(String year, String holder) {
    return '© $year $holder. All rights reserved.';
  }

  @override
  String get aboutLicences => 'Licences';

  @override
  String get eventLogTitle => 'Event log';

  @override
  String get eventLogEmpty => 'No events';

  @override
  String get eventLogOnlyProblems => 'Only problems';

  @override
  String get eventLogClear => 'Clear';

  @override
  String get eventLogShow => 'Show event log';

  @override
  String get eventLogHide => 'Hide event log';

  @override
  String get evModeLive => 'Live mode started';

  @override
  String get evModeDemo => 'Demo mode started';

  @override
  String get evHostAdded => 'Manual IP added';

  @override
  String get evHostRemoved => 'Manual IP removed';

  @override
  String get evTransportFailed => 'Network could not be opened';

  @override
  String get evDeviceOnline => 'Online';

  @override
  String get evDeviceUnsupported => 'Platform not supported, nothing is sent';

  @override
  String get evUiLocked => 'Controls locked';

  @override
  String get evUiUnlocked => 'Controls unlocked';

  @override
  String get severityInfo => 'Info';

  @override
  String get severityWarning => 'Warning';

  @override
  String get severityError => 'Error';

  @override
  String get discoveryTitle => 'Amps on the network';

  @override
  String get discoveryToggle => 'Find amps';

  @override
  String get discoveryScan => 'Scan now';

  @override
  String get discoveryClose => 'Close list';

  @override
  String get discoveryRefreshing => 'Refreshes every 4 s while open';

  @override
  String get discoverySearching => 'Searching…';

  @override
  String get discoveryEmptyTitle => 'No amp answered';

  @override
  String get discoveryEmptySubnet =>
      'Computer and amps in the same subnet (for example 192.168.1.x)';

  @override
  String get discoveryEmptyFirewall =>
      'Firewall lets UDP through; on macOS and iPad this app may use the local network';

  @override
  String get discoveryEmptyCable => 'Network cable and switch connected, amp switched on';

  @override
  String get discoveryEmptyManual => 'Or add the amp by its IP address below';

  @override
  String get discoveryNoMac => 'no MAC';

  @override
  String get discoveryNetOnline => 'network online';

  @override
  String get discoveryNetOffline => 'network offline';

  @override
  String get discoveryIpProblem => 'Check IP configuration';

  @override
  String get discoveryIpProblemHint =>
      'The amp reports a problem with its IP address (for example a link-local address or another subnet). The app still opens it and never changes IP settings.';

  @override
  String discoveryLastSeen(int seconds) {
    return 'seen $seconds s ago';
  }

  @override
  String discoveryNotSeenSince(String time) {
    return 'not seen since $time';
  }

  @override
  String discoveryIpChanged(String host) {
    return 'same amp as $host (IP changed)';
  }

  @override
  String get discoveryOpen => 'Open';

  @override
  String get discoveryOpened => 'Opened';

  @override
  String get discNormal => 'Normal';

  @override
  String get discUnknown => 'Status ?';

  @override
  String get emptyLiveSearch => 'Search the network';

  @override
  String get muteAllHold => 'Hold to mute all outputs';

  @override
  String get unmuteAllHold => 'Hold to unmute all outputs';

  @override
  String muteAllResult(int ok, int total) {
    return 'Mute all: $ok/$total amps confirmed';
  }

  @override
  String unmuteAllResult(int ok, int total) {
    return 'Unmute all: $ok/$total amps confirmed';
  }

  @override
  String muteAllFailed(String names) {
    return 'Not confirmed: $names';
  }

  @override
  String get muteAllNone => 'No amp is online';

  @override
  String get colChannel => 'CH';

  @override
  String get colName => 'Name';

  @override
  String get colSignal => 'Signal';

  @override
  String get colGr => 'GR';

  @override
  String get colVpk => 'Vpk';

  @override
  String get colAmps => 'A';

  @override
  String get colLoad => 'Ω est.';

  @override
  String get colTemp => 'Temp';

  @override
  String get colStatus => 'Status';

  @override
  String get colVolume => 'Vol';

  @override
  String get colMute => 'M';

  @override
  String get loadEstimateHint => 'Load estimate V/A, only above 0.1 A; unconfirmed';

  @override
  String get tempUnitHint => 'Unit not confirmed on hardware';

  @override
  String get grHint => 'Limiter gain reduction in dB (0 = none)';

  @override
  String volumeLabel(String channel) {
    return '$channel volume';
  }

  @override
  String muteSemantics(String channel, String value, String state) {
    return '$channel mute, $value, $state';
  }

  @override
  String get valueOn => 'on';

  @override
  String get valueOff => 'off';

  @override
  String gainClass(int value) {
    return 'Class G$value';
  }

  @override
  String ioLayout(int inputs, int outputs) {
    return '$inputs in / $outputs out';
  }

  @override
  String sceneLabel(String name) {
    return 'Scene “$name”';
  }

  @override
  String psuTemp(String value) {
    return 'PSU $value°';
  }

  @override
  String get standby => 'Standby';

  @override
  String standbySemantics(String amp, String value, String state) {
    return '$amp standby, $value, $state';
  }

  @override
  String standbyConfirmTitle(String amp) {
    return 'Put $amp in standby?';
  }

  @override
  String get standbyConfirmBody =>
      'Outputs of this amp carry signal right now. Standby silences all four outputs.';

  @override
  String get cancel => 'Cancel';

  @override
  String get connectingBody => 'Reading the amp\'s state (read only)…';

  @override
  String offlineSince(String time) {
    return 'offline since $time';
  }

  @override
  String noAnswerBody(String host) {
    return 'No answer from $host. Check IP address, cable and power.';
  }

  @override
  String get retry => 'Retry';

  @override
  String get evWriteConfirmed => 'Confirmed';

  @override
  String get evWriteDeviating => 'Device kept another value';

  @override
  String get evWriteFailed => 'Not confirmed';

  @override
  String get evMuteAll => 'All outputs muted';

  @override
  String get evUnmuteAll => 'All outputs unmuted';

  @override
  String channelIn(int number) {
    return 'In $number';
  }

  @override
  String openChannel(String channel) {
    return 'Open $channel';
  }

  @override
  String get openWorkspace => 'Open channel workspace';

  @override
  String get workspaceBack => 'Overview';

  @override
  String get workspaceUnavailable => 'This amp is no longer open.';

  @override
  String get workspaceChannels => 'Channel';

  @override
  String get tabRouting => 'Input & routing';

  @override
  String get tabMatrix => 'Matrix';

  @override
  String get tabFilters => 'Filters & EQ';

  @override
  String get tabDynamics => 'Dynamics & protection';

  @override
  String get fieldName => 'Name';

  @override
  String get fieldLevel => 'Level';

  @override
  String get fieldMute => 'Mute';

  @override
  String get fieldDelay => 'Delay';

  @override
  String get fieldPolarity => 'Polarity';

  @override
  String get polarityNormal => 'Normal';

  @override
  String get polarityInverted => 'Inverted';

  @override
  String channelField(String channel, String field) {
    return '$channel $field';
  }

  @override
  String delayMetres(String metres) {
    return '≈ $metres m at 343 m/s';
  }

  @override
  String toggleSemantics(String label, String value, String state) {
    return '$label, $value, $state';
  }

  @override
  String nameDialogTitle(String channel) {
    return 'Rename $channel';
  }

  @override
  String nameDialogHint(int max) {
    return 'Up to $max characters: letters, digits, spaces and punctuation without accents (ASCII).';
  }

  @override
  String get save => 'Save';

  @override
  String get close => 'Close';

  @override
  String get sourceLabel => 'Source';

  @override
  String get sourceAnalog => 'Analog';

  @override
  String get sourceNetwork => 'Dante';

  @override
  String get sourceAes => 'AES';

  @override
  String sourceUnknown(int code) {
    return 'Source $code';
  }

  @override
  String sourceNotOffered(String source) {
    return '$source (not offered by this amp)';
  }

  @override
  String get priorityTitle => 'Priority chain';

  @override
  String get priorityFirst => 'First';

  @override
  String get prioritySecond => 'Second';

  @override
  String get priorityBackup => 'Backup';

  @override
  String get priorityThreshold => 'Switch below';

  @override
  String priorityFlow(String first, String second, String backup, String threshold) {
    return '$first → $second → $backup · switch below $threshold dB';
  }

  @override
  String get priorityThresholdHint => 'Unit dB assumed, not confirmed on hardware';

  @override
  String get gainMatchTitle => 'Gain matching per source';

  @override
  String gainMatchSemantics(String source, String field) {
    return '$source $field';
  }

  @override
  String get importHint =>
      'Name, source, priorities and gain matching have no known single command. They are sent as a full verified import (workaround): the amp is locked for about a second, and active peak limiters are marked unverified afterwards.';

  @override
  String get readOnlyPriorities =>
      'This platform does not take the priority chain from an import and no single command is known, so it is shown read only.';

  @override
  String get matrixTitle => 'Matrix 4×4';

  @override
  String get matrixHint => 'Inputs across, outputs down. Tap a cell to change its level and mute.';

  @override
  String matrixCellSemantics(
    String input,
    String output,
    String value,
    String muted,
    String state,
  ) {
    return '$input to $output, $value, $muted, $state';
  }

  @override
  String get matrixMutedWord => 'muted';

  @override
  String get matrixOpenWord => 'open';

  @override
  String matrixCellTitle(String input, String output) {
    return '$input → $output';
  }

  @override
  String stepDown(String step) {
    return '−$step dB';
  }

  @override
  String stepUp(String step) {
    return '+$step dB';
  }

  @override
  String laterMilestone(String area) {
    return '$area follows in a later version of the app.';
  }

  @override
  String get evChannelWrite => 'Channel setting';
}
