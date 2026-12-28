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
  String get navSettings => 'Settings';

  @override
  String get moreMenu => 'More';

  @override
  String get about => 'About';

  @override
  String get summaryNoDevices => 'No amps';

  @override
  String get healthInSync => 'confirmed';

  @override
  String get healthSending => 'sending';

  @override
  String get healthDeviating => 'differs';

  @override
  String get healthError => 'error';

  @override
  String get healthLocked => 'locked';

  @override
  String get healthTelemetryStale => 'live values not current';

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
  String get paramDeviating => 'differs';

  @override
  String get paramUnverified => 'not checked';

  @override
  String get paramChangedOnDevice => 'changed on the amp';

  @override
  String get unconfirmedFunction => 'Not yet checked on an amp';

  @override
  String get condActive => 'Active';

  @override
  String get condStandby => 'Standby';

  @override
  String get condFault => 'Fault';

  @override
  String get condOpenLoad => 'No load';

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
  String get condIdle => 'Ready';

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
  String get platformOlder => 'Firmware 1.18';

  @override
  String get platformNewer => 'Firmware 1.19';

  @override
  String get platformUnknown => 'Firmware unknown';

  @override
  String get emptyLiveTitle => 'No amps yet';

  @override
  String get emptyLiveBody =>
      'Search the network or add an amp by its IP address. When adding, the app only reads; it sends nothing.';

  @override
  String get emptyLiveTryDemo => 'No amp at hand? Try the demo';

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
  String get demoScenario => 'Scenario';

  @override
  String get scenarioNormal => 'Normal';

  @override
  String get scenarioDeviating => 'Deviating values';

  @override
  String get scenarioUnverifiedPeak => 'Peak limiter not checked';

  @override
  String get scenarioForeignLock => 'Other software is transferring';

  @override
  String get scenarioTelemetryStale => 'Live values not current';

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
  String get settingsShowUnconfirmed => 'Show functions not yet checked on an amp';

  @override
  String get settingsShowUnconfirmedHint => 'For example the dynamic EQ editor. Default: off';

  @override
  String get settingsFirMute => 'Mute channel during FIR load';

  @override
  String get settingsDiagnostics => 'Diagnostics';

  @override
  String get logCopied => 'Log copied';

  @override
  String get aboutDescription => 'Controller for 4-channel DSP amps.';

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
  String get eventLogTitle => 'Log';

  @override
  String get eventLogEmpty => 'No events';

  @override
  String get eventLogOnlyProblems => 'Only problems';

  @override
  String get eventLogClear => 'Clear view';

  @override
  String get eventLogShow => 'Open log';

  @override
  String get eventLogHide => 'Close log';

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
  String get evDeviceOnline => 'Back online, state read again';

  @override
  String get evDeviceUnsupported => 'Firmware not supported, nothing is sent';

  @override
  String get evUiLocked => 'Operating lock: Locked (view only)';

  @override
  String get evUiUnlocked => 'Operating lock: Edit';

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
  String get discoveryIpStatic => 'static IP';

  @override
  String get discoveryIpDhcp => 'DHCP';

  @override
  String get discoveryIpProblem => 'Check IP configuration';

  @override
  String get discoveryIpProblemHint =>
      'The amp reports a problem with its IP address (for example a link-local address or another subnet). The app still tries to open it; an amp with firmware 1.19 can get a new setup with “Set up network”.';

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
  String get muteAllHold => 'Hold 1 s to mute all outputs';

  @override
  String get unmuteAllHold => 'Hold 2 s: all loud again';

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
  String get colSignal => 'Signal';

  @override
  String get colGr => 'GR';

  @override
  String get colVpk => 'Vp';

  @override
  String get colAmps => 'A';

  @override
  String get colTemp => '°C';

  @override
  String get colMute => 'M';

  @override
  String get loadEstimateHint =>
      'Load estimated from voltage and current, only above 0.1 A. Not yet checked on an amp.';

  @override
  String get tempUnitHint => 'Unit not yet checked on an amp';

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
  String offlineSince(String time) {
    return 'offline since $time';
  }

  @override
  String get retry => 'Retry';

  @override
  String evWriteConfirmed(String what) {
    return '$what confirmed by the amp';
  }

  @override
  String evWriteDeviating(String what) {
    return '$what: value differs';
  }

  @override
  String evWriteFailed(String what) {
    return '$what: not confirmed';
  }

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
  String get openWorkspace => 'Open amp page';

  @override
  String get workspaceBack => 'Overview';

  @override
  String get workspaceUnavailable => 'This amp is no longer open.';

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
  String get priorityFirst => '1st source';

  @override
  String get prioritySecond => '2nd source';

  @override
  String get priorityBackup => 'Backup';

  @override
  String get priorityThreshold => 'Threshold';

  @override
  String get priorityBackupHint =>
      'On/off as the amp stores it. What it changes on signal loss is not yet checked on an amp.';

  @override
  String priorityFlow(String first, String second) {
    return '$first → $second';
  }

  @override
  String get priorityThresholdHint => 'Unit dB assumed, not yet checked on an amp.';

  @override
  String get gainMatchTitle => 'Source matching';

  @override
  String gainMatchSemantics(String source, String field) {
    return '$source $field';
  }

  @override
  String get matrixHint =>
      'Select a cell to adjust it. A double click or long press switches the route on or off.';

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
  String matrixCellTitle(String input, String output) {
    return '$input → $output';
  }

  @override
  String get navLivePage => 'Live page';

  @override
  String get navScenes => 'Scenes';

  @override
  String get sidebarAmps => 'Amps';

  @override
  String get sidebarNoAmps => 'No amp in this show yet';

  @override
  String get sidebarNoGroups => 'No groups yet';

  @override
  String get sidebarOpen => 'Show sidebar';

  @override
  String ampsInShow(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count amps',
      one: '1 amp',
      zero: 'No amps',
    );
    return '$_temp0';
  }

  @override
  String get connectionDemo => 'Demo show';

  @override
  String get menuOpenDemo => 'Open demo show';

  @override
  String get menuLeaveDemo => 'Leave demo show';

  @override
  String get inspectorToggle => 'Show or hide the inspector';

  @override
  String get inspectorEmpty => 'Select a channel to see its details here.';

  @override
  String get signalFlow => 'Signal flow';

  @override
  String get liveValues => 'Live values';

  @override
  String faderSemantics(String channel) {
    return '$channel level fader';
  }

  @override
  String get muteAllShort => 'Mute all';

  @override
  String get unmuteRestoreHold => 'Hold 2 s: restore';

  @override
  String get evMutesRestored => 'Mute states restored';

  @override
  String get evUndone => 'Undone';

  @override
  String get evRedone => 'Redone';

  @override
  String get undoNothing => 'Nothing to undo';

  @override
  String get redoNothing => 'Nothing to redo';

  @override
  String undoTooltip(String what) {
    return 'Undo: $what';
  }

  @override
  String redoTooltip(String what) {
    return 'Redo: $what';
  }

  @override
  String get undoConflictTitle => 'Changed on the amp';

  @override
  String undoConflictBody(String fields) {
    return '$fields changed outside this app since. Write the earlier value anyway?';
  }

  @override
  String get undoConflictOverwrite => 'Write anyway';

  @override
  String get undoRefused =>
      'Step skipped: a value is outside the range of this app. Nothing was sent.';

  @override
  String get undoFailed => 'Undo was not confirmed by the amp';

  @override
  String get blockSource => 'Source';

  @override
  String get blockMatrix => 'Matrix';

  @override
  String get blockHpLp => 'Crossover';

  @override
  String get blockPeq => 'PEQ';

  @override
  String get blockFir => 'FIR';

  @override
  String get blockLimiter => 'Limiter';

  @override
  String get blockOutput => 'Output';

  @override
  String blockSemantics(String block, String summary, String state) {
    return '$block, $summary, $state';
  }

  @override
  String get chainNoRoute => 'no route';

  @override
  String chainHpLp(String hp, String lp) {
    return 'HP $hp · LP $lp';
  }

  @override
  String chainPeq(int on, int total) {
    return '$on of $total on';
  }

  @override
  String get chainFirActive => 'on';

  @override
  String get chainFirBypassed => 'off';

  @override
  String chainLimiter(String rms, String peak) {
    return 'RMS $rms · Peak $peak';
  }

  @override
  String get outputModeLowZ => 'Low-Z';

  @override
  String get filterHighPass => 'High-pass';

  @override
  String get filterLowPass => 'Low-pass';

  @override
  String filterBand(int n) {
    return 'Band $n';
  }

  @override
  String get limiterRms => 'RMS limiter';

  @override
  String get limiterPeak => 'Peak limiter';

  @override
  String get untitledShow => 'Untitled show';

  @override
  String get newShow => 'New show';

  @override
  String get findAmps => 'Find amps';

  @override
  String get recentShows => 'Recently opened';

  @override
  String groupsInShow(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count groups',
      one: '1 group',
      zero: 'no groups',
    );
    return '$_temp0';
  }

  @override
  String scenesInShow(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count scenes',
      one: '1 scene',
      zero: 'no scenes',
    );
    return '$_temp0';
  }

  @override
  String get deleteShow => 'Delete show';

  @override
  String deleteShowTitle(String name) {
    return 'Delete “$name”?';
  }

  @override
  String get deleteShowBody =>
      'The show is removed from this computer. The amps keep their settings.';

  @override
  String get menuCloseShow => 'Close show';

  @override
  String get showDemoNotSaved => 'Not saved';

  @override
  String get showAutosave => 'Saved automatically';

  @override
  String showSavedAt(String time) {
    return 'Saved $time';
  }

  @override
  String showNameSemantics(String name) {
    return 'Show name, $name. Double-click or long press to rename.';
  }

  @override
  String ampNameSemantics(String name) {
    return 'Amp name, $name. Double-click or long press to rename.';
  }

  @override
  String get addLocation => 'Add location';

  @override
  String get nextStep => 'Next step';

  @override
  String nextStepSemantics(String text) {
    return 'Next step: $text';
  }

  @override
  String get nextStepDismiss => 'Hide this hint';

  @override
  String get hintFindAmps => 'Add the amps of this show.';

  @override
  String get hintNameAmps => 'Give your amps names. Double-click a name to rename it.';

  @override
  String get hintAddLocations =>
      'Enter where each amp stands: menu “…” on the amp, then “Change location…”.';

  @override
  String get hintNameOutputs =>
      'Name the outputs, for example “Sub L”: double-click the channel name.';

  @override
  String get settingsNextStepHints => 'Next-step hints';

  @override
  String get evShowOpened => 'Show opened';

  @override
  String get evShowOpenFailed => 'Show could not be opened';

  @override
  String get evShowSaveFailed => 'Show could not be saved';

  @override
  String get evProblem => 'Problem';

  @override
  String get problemNetPortInUseTitle => 'Network port in use';

  @override
  String get problemNetPortInUseCause =>
      'Another program on this computer already uses the control port, often the manufacturer\'s software or a second copy of this app.';

  @override
  String get problemNetPortInUseAction => 'Quit the other program, then choose “Try again”.';

  @override
  String get problemNetBindFailedTitle => 'Network could not be opened';

  @override
  String get problemNetBindFailedCause =>
      'The operating system refused to open the network connection for the amps.';

  @override
  String get problemNetBindFailedAction =>
      'Check that a network is connected, then choose “Try again”. If it keeps happening, save a diagnostic file and send it to support.';

  @override
  String get problemNetNoInterfaceTitle => 'No network connected';

  @override
  String get problemNetNoInterfaceCause =>
      'This computer has no active network connection (cable or Wi-Fi) the amps could be reached on.';

  @override
  String get problemNetNoInterfaceAction =>
      'Connect the computer to the amps\' network, then search again.';

  @override
  String get problemNetPermissionDeniedTitle => 'Local network access not allowed';

  @override
  String get problemNetPermissionDeniedCause =>
      'The operating system blocks this app from the local network.';

  @override
  String get problemNetPermissionDeniedAction =>
      'Allow local network access for this app in the system settings (Privacy, Local Network), then restart the app.';

  @override
  String get problemNetSendFailedTitle => 'Message could not be sent';

  @override
  String get problemNetSendFailedCause =>
      'The operating system refused to send a message to this amp, for example because the network was just disconnected.';

  @override
  String get problemNetSendFailedAction =>
      'Check the network connection. The app tries again with the next change.';

  @override
  String get problemNetSocketLostTitle => 'Network connection lost';

  @override
  String get problemNetSocketLostCause =>
      'The app\'s network connection to the amps was closed by the operating system, for example after sleep or a network change.';

  @override
  String get problemNetSocketLostAction =>
      'Choose “Try again” to reopen the network. Your show stays open.';

  @override
  String get problemDiscNothingFoundTitle => 'No amps found';

  @override
  String get problemDiscNothingFoundCause =>
      'The search got no answer. Amps answer only in the same network segment, and only when they are switched on.';

  @override
  String get problemDiscNothingFoundAction =>
      'Check power, cable and that the computer is in the same network. Or add an amp by its IP address.';

  @override
  String get problemDiscMultiNicTitle => 'Several networks connected';

  @override
  String get problemDiscMultiNicCause =>
      'This computer is connected to more than one network. The search may not reach all of them.';

  @override
  String get problemDiscMultiNicAction =>
      'If an amp is missing, add it by its IP address or disconnect the network you do not need.';

  @override
  String get problemDiscIpProblemTitle => 'Amp reports an IP problem';

  @override
  String get problemDiscIpProblemCause =>
      'The amp itself reports that its network address does not fit the network.';

  @override
  String get problemDiscIpProblemAction =>
      'Give the amp an address that fits the network: on its amp page (Network) or, if it cannot be opened, with “Set up network” in the search (firmware 1.19).';

  @override
  String get problemDiscDuplicateIpTitle => 'Two amps with the same IP address';

  @override
  String get problemDiscDuplicateIpCause =>
      'Two devices answer with the same IP address. Messages may reach the wrong amp.';

  @override
  String get problemDiscDuplicateIpAction =>
      'Give each amp its own IP address before you change any settings.';

  @override
  String get problemDiscInvalidIpTitle => 'Not a valid IP address';

  @override
  String get problemDiscInvalidIpCause =>
      'The address you entered is not an IPv4 address such as 192.168.1.20.';

  @override
  String get problemDiscInvalidIpAction => 'Enter four numbers from 0 to 255, separated by dots.';

  @override
  String get problemDevNoAnswerTitle => 'Amp does not answer';

  @override
  String get problemDevNoAnswerCause =>
      'The amp at this address did not answer. It may be off, on another network, or have another IP address.';

  @override
  String get problemDevNoAnswerAction =>
      'Check power, cable and IP address, then choose “Reconnect”.';

  @override
  String get problemDevConnectSlowTitle => 'Connecting takes long';

  @override
  String get problemDevConnectSlowCause =>
      'The amp answers, but reading its state takes longer than usual. The network may be busy or lose messages.';

  @override
  String get problemDevConnectSlowAction =>
      'Wait a moment. If it stays like this, check the cable and switches between computer and amp.';

  @override
  String get problemDevOfflineTitle => 'Amp offline';

  @override
  String get problemDevOfflineCause =>
      'The amp stopped answering. It was switched off, unplugged, or the network between you was interrupted.';

  @override
  String get problemDevOfflineAction =>
      'Check power and cable. The app reconnects by itself and reads the state again, without sending anything.';

  @override
  String get problemDevBackOnlineTitle => 'Amp back online';

  @override
  String get problemDevBackOnlineCause =>
      'The amp answers again. Its state was read again; values changed meanwhile are marked as changed on the amp.';

  @override
  String get problemDevBackOnlineAction => 'Nothing to do.';

  @override
  String get problemDevTelemetryStaleTitle => 'Live values not current';

  @override
  String get problemDevTelemetryStaleCause =>
      'The amp answers, but its live values (meters, temperature) have not been updated for more than a second.';

  @override
  String get problemDevTelemetryStaleAction =>
      'Usually this clears by itself. If it stays, check the network load and the cable.';

  @override
  String get problemDevHeartbeatFailedTitle => 'Live value request failed';

  @override
  String get problemDevHeartbeatFailedCause =>
      'One request for live values got no answer. Single losses are normal on a busy network.';

  @override
  String get problemDevHeartbeatFailedAction => 'Nothing to do unless the amp goes offline.';

  @override
  String get problemDevHeartbeatMalformedTitle => 'Live values unreadable';

  @override
  String get problemDevHeartbeatMalformedCause =>
      'The amp sends live values in a form this app cannot read. Meters and channel status are not shown.';

  @override
  String get problemDevHeartbeatMalformedAction =>
      'Settings still work. Save a diagnostic file and send it to support, together with the amp\'s firmware version.';

  @override
  String get problemDevUnsupportedFirmwareTitle => 'Firmware not supported';

  @override
  String get problemDevUnsupportedFirmwareCause =>
      'This amp runs a firmware this app does not know. To protect the amp, the app sends nothing to it.';

  @override
  String get problemDevUnsupportedFirmwareAction =>
      'Use the manufacturer\'s software for this amp, or send a diagnostic file so support can check the firmware.';

  @override
  String get problemDevUnsupportedLayoutTitle => 'Amp model not supported';

  @override
  String get problemDevUnsupportedLayoutCause =>
      'The amp reports a channel layout or model this app does not support. To protect the amp, the app sends nothing to it.';

  @override
  String get problemDevUnsupportedLayoutAction =>
      'Use the manufacturer\'s software for this amp, or send a diagnostic file to support.';

  @override
  String get problemDevClassMismatchTitle => 'Amp power does not match';

  @override
  String get problemDevClassMismatchCause =>
      'The amp\'s power (maximum output voltage) differs from the one stored in the show or preset. Limiter and level values may not fit.';

  @override
  String get problemDevClassMismatchAction =>
      'Check that the right amp is at this address, then check the limiter settings.';

  @override
  String get problemDevLockedForeignTitle => 'In use by another controller';

  @override
  String get problemDevLockedForeignCause =>
      'Another computer is transferring a preset or FIR filter to this amp. Changes from here are held back meanwhile.';

  @override
  String get problemDevLockedForeignAction =>
      'Wait until the other transfer is finished. The lock ends by itself.';

  @override
  String get problemDevLockedOwnTitle => 'Transfer running';

  @override
  String get problemDevLockedOwnCause =>
      'This app is transferring a preset or FIR filter to the amp. Other changes wait until it is done.';

  @override
  String get problemDevLockedOwnAction => 'Wait until the transfer is finished.';

  @override
  String get problemDevChangedOnDeviceTitle => 'Changed on the amp';

  @override
  String get problemDevChangedOnDeviceCause =>
      'This value was changed outside this app, on the amp itself or by another controller. The app shows the amp\'s value.';

  @override
  String get problemDevChangedOnDeviceAction =>
      'Nothing to do. Set the value again here if you want your old value back.';

  @override
  String get problemDevCommErrorTitle => 'Communication problem';

  @override
  String get problemDevCommErrorCause =>
      'Several changes in a row got no answer, although the amp still reports live values. Messages are getting lost on the way.';

  @override
  String get problemDevCommErrorAction =>
      'Check cable and switches, and that no other program talks to the amp. The message clears with the next confirmed change.';

  @override
  String get problemDevStateUndecodableTitle => 'Amp state unreadable';

  @override
  String get problemDevStateUndecodableCause =>
      'The state the amp sent could not be read completely. The app does not change anything it could not read.';

  @override
  String get problemDevStateUndecodableAction =>
      'Wait a moment. If it stays, save a diagnostic file and send it to support.';

  @override
  String get problemDevResumedTitle => 'App resumed';

  @override
  String get problemDevResumedCause =>
      'The app was in the background. The amps\' states were read again to catch changes made meanwhile.';

  @override
  String get problemDevResumedAction => 'Nothing to do.';

  @override
  String get problemWriteNoAckTitle => 'Change not confirmed';

  @override
  String get problemWriteNoAckCause =>
      'The amp did not confirm the change, even after several tries. It may not have arrived.';

  @override
  String get problemWriteNoAckAction =>
      'Check the connection, then set the value again. The field shows what the amp really has.';

  @override
  String get problemWriteNoReadbackTitle => 'Value could not be read back';

  @override
  String get problemWriteNoReadbackCause =>
      'The change was sent, but reading it back from the amp failed. It is not known whether the amp took it.';

  @override
  String get problemWriteNoReadbackAction =>
      'Set the value again or wait for the next automatic read.';

  @override
  String get problemWriteDeviatingTitle => 'Value differs';

  @override
  String get problemWriteDeviatingCause =>
      'The app sent the value and read it back afterwards. The amp reports a different value. The amp works with its own value.';

  @override
  String get problemWriteDeviatingAction =>
      'Use the amp\'s value if it fits: then the app shows it as confirmed. Or send the value again. Raising above the speaker limit asks first, as on the limiter page.';

  @override
  String get problemWriteOutOfRangeTitle => 'Value out of range';

  @override
  String get problemWriteOutOfRangeCause =>
      'The value is outside the range this amp accepts. Nothing was sent.';

  @override
  String get problemWriteOutOfRangeAction => 'Enter a value within the range shown below.';

  @override
  String get problemWriteInvalidTitle => 'Value not accepted';

  @override
  String get problemWriteInvalidCause =>
      'The app refused this value before sending it, because it does not fit this parameter. Nothing was sent.';

  @override
  String get problemWriteInvalidAction =>
      'Check the value. If it looks right, save a diagnostic file and send it to support.';

  @override
  String get problemWriteNameInvalidTitle => 'Name not possible';

  @override
  String get problemWriteNameInvalidCause =>
      'The name is too long or has characters the amp cannot store. Nothing was sent.';

  @override
  String get problemWriteNameInvalidAction =>
      'Use a shorter name with letters, digits and simple punctuation only.';

  @override
  String get problemWriteBlockedPlatformTitle => 'Not available on this amp';

  @override
  String get problemWriteBlockedPlatformCause =>
      'This setting exists only on the other firmware (1.18 or 1.19).';

  @override
  String get problemWriteBlockedPlatformAction => 'Nothing to do.';

  @override
  String get problemWriteNotTakenByImportTitle => 'Read only on this amp';

  @override
  String get problemWriteNotTakenByImportCause =>
      'On this firmware the app cannot send this setting; no command for it is known yet. The app shows the value but cannot change it.';

  @override
  String get problemWriteNotTakenByImportAction =>
      'Change it on the amp itself or with the manufacturer\'s software.';

  @override
  String get problemWriteNotNowTitle => 'Not possible right now';

  @override
  String get problemWriteNotNowCause =>
      'The amp is offline, still connecting, or busy with a transfer, so changes are held back.';

  @override
  String get problemWriteNotNowAction => 'Wait until the amp shows in sync, then try again.';

  @override
  String get problemWriteViaImportTitle => 'Sent as full transfer';

  @override
  String get problemWriteViaImportCause =>
      'This setting has no direct command, so the app sends the amp\'s complete state and checks it afterwards. This takes a few seconds.';

  @override
  String get problemWriteViaImportAction =>
      'Nothing to do. Do not switch off the amp during the transfer.';

  @override
  String get problemMuteAllPartialTitle => 'Not all amps were muted';

  @override
  String get problemMuteAllPartialCause =>
      'Mute all did not reach every amp. The amps listed below may still play.';

  @override
  String get problemMuteAllPartialAction =>
      'Mute those amps by hand or check their connection right away.';

  @override
  String get problemLimPeakUnverifiedTitle => 'Peak limiter not checked';

  @override
  String get problemLimPeakUnverifiedCause =>
      'Known limitation of firmware 1.18: a peak limiter change cannot be read back, so the app cannot confirm it took effect.';

  @override
  String get problemLimPeakUnverifiedAction =>
      'Choose “Write again” on the channel to send the limiter again. Check the output on the amp if it matters.';

  @override
  String get problemLimAboveClassMaxTitle => 'Limiter above amp maximum';

  @override
  String get problemLimAboveClassMaxCause =>
      'The limiter value is above what this amp\'s power allows. Nothing was sent.';

  @override
  String get problemLimAboveClassMaxAction => 'Enter a value up to the maximum shown below.';

  @override
  String get problemOutModeKeptTitle => 'Output mode not changed';

  @override
  String get problemOutModeKeptCause => 'The amp kept its previous output mode after the change.';

  @override
  String get problemOutModeKeptAction =>
      'Check the mode on the amp and try again. If it stays, save a diagnostic file and send it to support.';

  @override
  String get problemChFaultTitle => 'Channel protection';

  @override
  String get problemChFaultCause =>
      'The amp reports that it switched this output off for protection. Usually the load is too low, a cable is shorted or the output was overdriven for too long.';

  @override
  String get problemChFaultAction =>
      'Check speakers and cable on this output. The amp switches the output back on by itself once the cause is gone. The app sends nothing for that.';

  @override
  String get problemChShortOverloadTitle => 'Short circuit or overload';

  @override
  String get problemChShortOverloadCause =>
      'The amp detects a short circuit or too low an impedance on this output.';

  @override
  String get problemChShortOverloadAction =>
      'Check the speaker cable for a short and the total impedance of the connected speakers.';

  @override
  String get problemChDcProtectTitle => 'DC protection';

  @override
  String get problemChDcProtectCause =>
      'The amp detected DC voltage on this output and switched it off to protect the speakers.';

  @override
  String get problemChDcProtectAction =>
      'Disconnect the speaker and have the amp checked if this does not clear.';

  @override
  String get problemChPowerErrorTitle => 'Power supply fault';

  @override
  String get problemChPowerErrorCause => 'The amp reports a power supply problem on this channel.';

  @override
  String get problemChPowerErrorAction =>
      'Check the mains supply. If it stays, switch the amp off and have it checked.';

  @override
  String get problemChOverTempTitle => 'Over temperature';

  @override
  String get problemChOverTempCause =>
      'This channel is too hot and the amp has reduced or stopped its output.';

  @override
  String get problemChOverTempAction =>
      'Check ventilation and air flow, and lower the level. The channel returns when it has cooled down.';

  @override
  String get problemChOpenLoadTitle => 'No load detected';

  @override
  String get problemChOpenLoadCause =>
      'The amp sees no load on this output: no speaker connected, or a broken cable.';

  @override
  String get problemChOpenLoadAction =>
      'If a speaker should be connected here, check plug and cable.';

  @override
  String get problemChClipTitle => 'Clipping';

  @override
  String get problemChClipCause => 'The signal on this channel is too loud and is being clipped.';

  @override
  String get problemChClipAction => 'Lower the input level or the channel gain.';

  @override
  String get problemChLimitingTitle => 'Limiter active';

  @override
  String get problemChLimitingCause => 'The limiter on this channel is reducing the level, as set.';

  @override
  String get problemChLimitingAction =>
      'Nothing to do, unless it limits all the time; then lower the level.';

  @override
  String get problemChUnknownTitle => 'Unknown channel status';

  @override
  String get problemChUnknownCause => 'The amp reports a channel status this app does not know.';

  @override
  String get problemChUnknownAction =>
      'Check the amp\'s display. Send a diagnostic file so support can add this status.';

  @override
  String get problemImportPlatformMismatchTitle => 'Preset is for the other firmware';

  @override
  String get problemImportPlatformMismatchCause =>
      'This preset file was made for the other firmware (1.18 or 1.19). Nothing was sent.';

  @override
  String get problemImportPlatformMismatchAction => 'Open a preset made for this amp\'s firmware.';

  @override
  String get problemImportV119AsV118Title => 'Preset too new for this amp';

  @override
  String get problemImportV119AsV118Cause =>
      'This preset is for firmware 1.19 and cannot be converted for 1.18. Nothing was sent.';

  @override
  String get problemImportV119AsV118Action => 'Use a preset for firmware 1.18.';

  @override
  String get problemImportPresetInvalidTitle => 'Preset contains invalid values';

  @override
  String get problemImportPresetInvalidCause =>
      'Some values in the preset are outside what the amp accepts. Nothing was sent.';

  @override
  String get problemImportPresetInvalidAction =>
      'Check the fields listed below in the preset, or use another preset.';

  @override
  String get problemImportReadFailedTitle => 'Amp state could not be read';

  @override
  String get problemImportReadFailedCause =>
      'Before or after the transfer the amp\'s state could not be read, so the transfer cannot be checked.';

  @override
  String get problemImportReadFailedAction => 'Check the connection and try again.';

  @override
  String get problemImportReadbackDiffersTitle => 'Transfer not taken completely';

  @override
  String get problemImportReadbackDiffersCause =>
      'After the transfer the amp reports other values than sent for the fields listed below.';

  @override
  String get problemImportReadbackDiffersAction =>
      'Try the transfer again. If the same fields differ, save a diagnostic file and send it to support.';

  @override
  String get problemImportFieldsIgnoredTitle => 'Some fields are not transferred';

  @override
  String get problemImportFieldsIgnoredCause =>
      'This firmware does not take some fields of a preset transfer (known limitation). They keep their current value on the amp.';

  @override
  String get problemImportFieldsIgnoredAction =>
      'Nothing to do. Set those fields on the amp if needed.';

  @override
  String get problemImportConvertedTitle => 'Preset was converted';

  @override
  String get problemImportConvertedCause =>
      'The preset is for firmware 1.18 and was adapted for this amp. The amp may adjust some levels while it takes the preset.';

  @override
  String get problemImportConvertedAction => 'Check levels and limiters after the transfer.';

  @override
  String get problemSceneDirUnreadableTitle => 'Memory slots unreadable';

  @override
  String get problemSceneDirUnreadableCause =>
      'The list of memory slots in the amp could not be read.';

  @override
  String get problemSceneDirUnreadableAction => 'Check the connection and try again.';

  @override
  String get problemSceneSlotEmptyTitle => 'Memory slot is empty';

  @override
  String get problemSceneSlotEmptyCause =>
      'Nothing is stored in this memory slot on the amp. Nothing was recalled.';

  @override
  String get problemSceneSlotEmptyAction => 'Choose a memory slot that holds something.';

  @override
  String get problemSceneSlotErasedRestoredTitle => 'Empty memory slot, state restored';

  @override
  String get problemSceneSlotErasedRestoredCause =>
      'The memory slot was erased and would have cleared the amp\'s limiters. The app restored the previous state.';

  @override
  String get problemSceneSlotErasedRestoredAction =>
      'Check the amp\'s limiters, then save a valid state to this memory slot.';

  @override
  String get problemSceneSlotErasedNotRestoredTitle => 'Empty memory slot, limiters may be off';

  @override
  String get problemSceneSlotErasedNotRestoredCause =>
      'The memory slot was erased and restoring the previous state failed. The amp\'s limiters may be cleared.';

  @override
  String get problemSceneSlotErasedNotRestoredAction =>
      'Mute the amp now and check its limiters before playing again.';

  @override
  String get problemSceneSaveUnconfirmedTitle => 'Scene not confirmed as saved';

  @override
  String get problemSceneSaveUnconfirmedCause =>
      'The amp did not confirm that the scene was saved.';

  @override
  String get problemSceneSaveUnconfirmedAction =>
      'Save the scene again and check the memory slots in the amp.';

  @override
  String get problemFirFileInvalidTitle => 'FIR file not usable';

  @override
  String get problemFirFileInvalidCause =>
      'The file is not a valid FIR filter for this amp (wrong format or number of taps).';

  @override
  String get problemFirFileInvalidAction =>
      'Export the filter again with the expected number of taps and try again.';

  @override
  String get problemFirNoReadbackTitle => 'FIR filter not verified';

  @override
  String get problemFirNoReadbackCause =>
      'The FIR filter was sent, but reading it back failed. It is not known whether the amp uses it.';

  @override
  String get problemFirNoReadbackAction =>
      'Send the filter again. Keep the channel muted until it is verified.';

  @override
  String get problemFirReadbackDiffersTitle => 'FIR filter differs on the amp';

  @override
  String get problemFirReadbackDiffersCause =>
      'The FIR filter read back from the amp differs from the one sent.';

  @override
  String get problemFirReadbackDiffersAction =>
      'Send the filter again. If it still differs, save a diagnostic file and send it to support.';

  @override
  String get problemFileSdInvalidTitle => 'Preset file not readable';

  @override
  String get problemFileSdInvalidCause =>
      'The file is not a preset file this app can read, or it is damaged.';

  @override
  String get problemFileSdInvalidAction =>
      'Check that you picked the right file, or export it again.';

  @override
  String get problemFileShowInvalidTitle => 'Show file damaged';

  @override
  String get problemFileShowInvalidCause =>
      'The show file could not be read. It may be damaged or incomplete.';

  @override
  String get problemFileShowInvalidAction =>
      'Open another show. Send a diagnostic file to support if the show is important.';

  @override
  String get problemFileShowNewerTitle => 'Show from a newer app version';

  @override
  String get problemFileShowNewerCause =>
      'This show was saved by a newer version of the app. Some settings may be missing here.';

  @override
  String get problemFileShowNewerAction => 'Update the app to open the show completely.';

  @override
  String get problemFileIoTitle => 'File could not be read or saved';

  @override
  String get problemFileIoCause =>
      'The operating system refused to read or write the file, for example because the disk is full or access is denied.';

  @override
  String get problemFileIoAction => 'Check free disk space and access rights, then try again.';

  @override
  String get problemAppUnexpectedTitle => 'Unexpected error in the app';

  @override
  String get problemAppUnexpectedCause =>
      'Something in the app went wrong that it did not expect. The amps keep their current settings.';

  @override
  String get problemAppUnexpectedAction =>
      'Save a diagnostic file and send it to support. If the app behaves oddly, save your show and restart the app.';

  @override
  String get problemAppCrashNativeTitle => 'App closed unexpectedly';

  @override
  String get problemAppCrashNativeCause =>
      'The app was closed unexpectedly last time. The amps kept their settings.';

  @override
  String get problemAppCrashNativeAction => 'Save a diagnostic file and send it to support.';

  @override
  String get problemAppSettingsResetTitle => 'Settings reset';

  @override
  String get problemAppSettingsResetCause =>
      'The app settings could not be read and were reset to the defaults. Your shows are not affected.';

  @override
  String get problemAppSettingsResetAction => 'Check language, theme and other settings.';

  @override
  String get problemAppAutosaveRecoveredTitle => 'Show recovered';

  @override
  String get problemAppAutosaveRecoveredCause =>
      'The show was not closed normally. The app opened the last automatically saved version.';

  @override
  String get problemAppAutosaveRecoveredAction => 'Check the latest changes of the show.';

  @override
  String get problemAppUiPinWrongTitle => 'Wrong PIN';

  @override
  String get problemAppUiPinWrongCause => 'The PIN for unlocking the app was not correct.';

  @override
  String get problemAppUiPinWrongAction => 'Enter the PIN again.';

  @override
  String get problemGroupMemberFailedTitle => 'Group change not complete';

  @override
  String get problemGroupMemberFailedCause =>
      'A change for a group did not reach every amp of the group. The amps listed below have other values.';

  @override
  String get problemGroupMemberFailedAction =>
      'Check the connection of those amps and set the value again.';

  @override
  String get problemGroupBandConflictTitle => 'Group filter conflict';

  @override
  String get problemGroupBandConflictCause =>
      'The group filter cannot be placed because the needed filter band is already in use on one channel.';

  @override
  String get problemGroupBandConflictAction =>
      'Free a filter band on that channel or remove it from the group.';

  @override
  String get problemShowAmpMissingTitle => 'Amp of the show missing';

  @override
  String get problemShowAmpMissingCause =>
      'An amp stored in the show does not answer at its address.';

  @override
  String get problemShowAmpMissingAction =>
      'Check that the amp is on and has the same IP address. Remove it from the show if it is no longer used.';

  @override
  String get problemShowSendPartialTitle => 'Show not sent to all amps';

  @override
  String get problemShowSendPartialCause =>
      'Sending the show did not succeed on every amp. The amps listed below still have their old settings.';

  @override
  String get problemShowSendPartialAction => 'Check those amps and send the show again.';

  @override
  String get problemShowMacDuplicateTitle => 'Amp twice in the show';

  @override
  String get problemShowMacDuplicateCause =>
      'The same amp (same hardware address) is stored twice in the show, under two IP addresses.';

  @override
  String get problemShowMacDuplicateAction => 'Remove the old entry from the show.';

  @override
  String get problemReportQueuedTitle => 'Report waiting to be sent';

  @override
  String get problemReportQueuedCause =>
      'The problem report is stored and will be sent when there is an internet connection.';

  @override
  String get problemReportQueuedAction => 'Nothing to do.';

  @override
  String get problemReportSentTitle => 'Report sent';

  @override
  String get problemReportSentCause => 'The problem report was sent. Thank you.';

  @override
  String get problemReportSentAction => 'Nothing to do.';

  @override
  String get problemReportFailedTitle => 'Report could not be sent';

  @override
  String get problemReportFailedCause => 'The problem report could not be sent.';

  @override
  String get problemReportFailedAction =>
      'Save a diagnostic file and send it to support by e-mail.';

  @override
  String problemsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count problems',
      one: '1 problem',
    );
    return '$_temp0';
  }

  @override
  String get problemsTitle => 'Problems';

  @override
  String get problemsEmpty => 'No problems';

  @override
  String get problemsFullLog => 'Open log';

  @override
  String problemSince(String time) {
    return 'since $time';
  }

  @override
  String get problemHelp => 'Help';

  @override
  String get problemDismiss => 'Clear';

  @override
  String get problemWhatHappened => 'What happened';

  @override
  String get problemWhatToDo => 'What you can do';

  @override
  String get problemDetails => 'Details';

  @override
  String get problemTechnical => 'For support';

  @override
  String get problemCopy => 'Copy';

  @override
  String get problemRetry => 'Try again';

  @override
  String get problemShowMe => 'Show me';

  @override
  String get problemAcceptDevice => 'Use amp value';

  @override
  String get problemSetAgain => 'Send again';

  @override
  String get diagSave => 'Save diagnostic file …';

  @override
  String diagSaved(String path) {
    return 'Diagnostic file saved: $path';
  }

  @override
  String get diagCopied => 'No folder to save to. The diagnostics were copied to the clipboard.';

  @override
  String get factIp => 'IP address';

  @override
  String get factParameter => 'Setting';

  @override
  String get factRequested => 'Sent';

  @override
  String get factDeviceValue => 'Amp reports';

  @override
  String get factRange => 'Allowed';

  @override
  String get factAttempts => 'Attempts';

  @override
  String get factFirmware => 'Firmware';

  @override
  String get factFields => 'Fields';

  @override
  String get factSlot => 'Memory slot';

  @override
  String get factCount => 'Count';

  @override
  String get factAmps => 'Amps';

  @override
  String get factStatusCode => 'Status code';

  @override
  String get factOn => 'on';

  @override
  String get factOff => 'off';

  @override
  String get eqComputed => 'computed, not measured · 48 kHz';

  @override
  String get eqComputedShort => 'computed';

  @override
  String get eqViewPhase => 'Phase';

  @override
  String get eqViewGroupDelay => 'Group delay';

  @override
  String get eqBypass => 'Bypass filters';

  @override
  String eqRange(int db) {
    return 'Range ±$db dB';
  }

  @override
  String get eqZoomReset => 'Reset zoom';

  @override
  String get eqHpShort => 'HP';

  @override
  String get eqLpShort => 'LP';

  @override
  String get eqType => 'Type';

  @override
  String get eqFreq => 'Frequency';

  @override
  String get eqGain => 'Gain';

  @override
  String get eqQ => 'Q';

  @override
  String get eqNotInModel =>
      'No effect in the computed curve for this type (effect in the amp not yet checked)';

  @override
  String get eqFamilyButterworth => 'Butterworth';

  @override
  String get eqFamilyBessel => 'Bessel';

  @override
  String get eqFamilyLr => 'Linkwitz-Riley';

  @override
  String eqPassName(String family, int slope) {
    return '$family $slope dB/oct';
  }

  @override
  String eqPassShort(String family, int slope) {
    return '$family $slope';
  }

  @override
  String get eqPeqPeaking => 'Peaking';

  @override
  String get eqPeqLowShelf => 'Low shelf';

  @override
  String get eqPeqHighShelf => 'High shelf';

  @override
  String get eqPeqAllpass1 => 'Allpass 1st order';

  @override
  String get eqPeqAllpass2 => 'Allpass 2nd order';

  @override
  String get eqPeqGenericLow => 'Low-pass (Q)';

  @override
  String get eqPeqGenericHigh => 'High-pass (Q)';

  @override
  String get eqPeqBwLow => 'Butterworth low-pass';

  @override
  String get eqPeqBwHigh => 'Butterworth high-pass';

  @override
  String get eqPeqBesselLow => 'Bessel low-pass';

  @override
  String get eqPeqBesselHigh => 'Bessel high-pass';

  @override
  String eqDeviating(String set, String amp) {
    return 'Sent $set · amp keeps $amp';
  }

  @override
  String get eqUnknown => 'not read yet';

  @override
  String get eqAb => 'A/B';

  @override
  String get eqAbStartTip => 'Compare two band sets: B starts as a copy of A';

  @override
  String eqAbSwitch(String name) {
    return 'Switch to $name';
  }

  @override
  String eqAbKeep(String name) {
    return 'Keep $name';
  }

  @override
  String eqAbHint(String name) {
    return '$name is on the amp. Switching writes the bands one after the other and reads them back; it is not click-free.';
  }

  @override
  String get eqCopy => 'Copy EQ';

  @override
  String get eqPaste => 'Paste EQ';

  @override
  String eqCopied(String source) {
    return 'EQ of $source copied';
  }

  @override
  String eqPasteTitle(String source) {
    return 'Paste EQ from $source?';
  }

  @override
  String eqPasteBody(int count, String target) {
    return '$count bands of $target will be written and read back.';
  }

  @override
  String get eqPasteHpLp => 'Include crossover (high-pass and low-pass)';

  @override
  String get eqPasteNothing => 'The bands are already the same.';

  @override
  String get eqPasteConfirm => 'Paste';

  @override
  String get eqEditValues => 'Enter values';

  @override
  String eqGraphSemantics(String channel, int count) {
    return 'EQ curve of $channel, computed, $count bands active';
  }

  @override
  String eqHandleSemantics(String band, String value, String state) {
    return '$band, $value, $state';
  }

  @override
  String get eqResponse => 'Frequency response';

  @override
  String get blockNoiseGate => 'Gate';

  @override
  String get blockDynamicEq => 'Dyn. EQ';

  @override
  String get rangesPlaceholder => 'Value ranges not yet checked on an amp.';

  @override
  String get limiterActive => 'on';

  @override
  String get limiterBypassed => 'off';

  @override
  String get limiterThresholdVrms => 'Threshold';

  @override
  String get limiterThresholdVp => 'Threshold';

  @override
  String get limiterAuto => 'Auto';

  @override
  String get limiterAttack => 'Attack';

  @override
  String get limiterRelease => 'Release';

  @override
  String get limiterHold => 'Hold';

  @override
  String get limiterDecay => 'Decay';

  @override
  String limiterAutoNote(int attack, int release) {
    return 'Auto sets attack $attack ms and release $release × attack; both are locked while auto is on.';
  }

  @override
  String get limiterPeakOvershoot =>
      'May let through up to about 2 dB more than set (not yet checked on an amp). Use the RMS limiter as the main protection.';

  @override
  String get peakUnverifiedText =>
      'The amp cannot prove that this peak threshold is live in the DSP (after a scene recall, import or power-up). Write it again, or confirm after measuring.';

  @override
  String get peakWriteAgain => 'Write again';

  @override
  String get peakMeasured => 'Measured, fine';

  @override
  String get limiterReduction => 'Gain reduction';

  @override
  String limiterReductionSemantics(String value, String state) {
    return 'Gain reduction, $value, $state';
  }

  @override
  String get limiting => 'limiting';

  @override
  String get notLimiting => 'not limiting';

  @override
  String limiterReducing(String value) {
    return 'Limiter reducing · $value';
  }

  @override
  String get noiseGateThreshold => 'Threshold';

  @override
  String get noiseGateFixed =>
      'Threshold and times are fixed in the amp, threshold about −84 dBFS (not yet checked on an amp). Cannot be set on this amp.';

  @override
  String get outputMode => 'Output mode';

  @override
  String get outputLoad => 'Nominal impedance';

  @override
  String get outputModeDone => 'Output mode set and read back';

  @override
  String outputModeFailed(String reason) {
    return 'Output mode not confirmed: $reason';
  }

  @override
  String deqBand(int n) {
    return 'Band $n';
  }

  @override
  String get deqUnconfirmed =>
      'Not yet checked on an amp: the amp stores these values, but what they do is unknown. Points and crossovers are shown raw.';

  @override
  String get deqPoints => 'Points';

  @override
  String get deqCrossovers => 'Crossovers (read only)';

  @override
  String get deqRelease => 'Release';

  @override
  String get deqKnee => 'Knee';

  @override
  String get deviceSegment => 'Amp';

  @override
  String get rotaryLock => 'Rotary lock';

  @override
  String ampField(String amp, String field) {
    return '$amp $field';
  }

  @override
  String get deviceNotControllable =>
      'The amp cannot be changed right now (offline, locked or still connecting).';

  @override
  String get identifyTitle => 'Identify';

  @override
  String get identifyStart => 'Let the amp blink';

  @override
  String get identifyStop => 'Stop blinking';

  @override
  String get identifyOn => 'blinking';

  @override
  String identifyOnFor(int seconds) {
    return 'blinking · off after $seconds s';
  }

  @override
  String identifySemantics(String amp, String status) {
    return 'Identify $amp, $status';
  }

  @override
  String get identifyFailed => 'The amp did not confirm identify.';

  @override
  String get deviceInfoTitle => 'Amp info';

  @override
  String get deviceSerial => 'Serial number';

  @override
  String get deviceSerialUnset => 'not set';

  @override
  String get deviceRunTime => 'Operating hours';

  @override
  String get deviceMac => 'MAC';

  @override
  String get readAgain => 'Read again';

  @override
  String get deviceInfoFailed => 'Amp info could not be read.';

  @override
  String get evFirLoaded => 'FIR loaded';

  @override
  String get evFirRemoved => 'FIR removed';

  @override
  String get evFirFailed => 'FIR transfer failed';

  @override
  String get firNone => 'No FIR (pass-through)';

  @override
  String get firUnknown => 'Not read yet';

  @override
  String firTaps(int taps, String ms) {
    return '$taps taps · $ms ms at 48 kHz (assumed)';
  }

  @override
  String get firBypassedHint => 'Off: the loaded FIR has no effect until you switch it on.';

  @override
  String get firLoadFile => 'Load file…';

  @override
  String get firRemove => 'Remove';

  @override
  String get firReadBack => 'Read back';

  @override
  String firRestore(String name) {
    return 'Load previous: $name';
  }

  @override
  String get firReading => 'Reading the FIR from the amp…';

  @override
  String get firLoading => 'Sending the FIR, then reading it back…';

  @override
  String get firRemoving => 'Resetting to pass-through, then reading it back…';

  @override
  String get firMutedDuring => 'output muted during the transfer';

  @override
  String get firResultRemoved => 'Removed and read back: pass-through.';

  @override
  String get firResend => 'Send again';

  @override
  String get firFileHelp =>
      'Text or CSV: one coefficient per line or separated by commas, up to 512 values.';

  @override
  String firFileError(String file) {
    return '$file cannot be loaded';
  }

  @override
  String firFileDetail(String reason) {
    return 'Details: $reason';
  }

  @override
  String get firExcelHint =>
      'Excel files cannot be read yet. Save the sheet as CSV (one column of coefficients) and load that file.';

  @override
  String firConfirmTitle(String channel) {
    return 'Load FIR into $channel?';
  }

  @override
  String firConfirmBody(String device, String channel) {
    return '$device · $channel. The FIR in the amp is replaced; scenes do not change it.';
  }

  @override
  String get firNameInvalid => 'Letters, digits and plain characters only, at most 32';

  @override
  String firValues(int count) {
    return '$count values';
  }

  @override
  String firPadded(int count) {
    return '$count values, filled up to 512 with zeros';
  }

  @override
  String get firMuteDuring => 'Mute the output during the transfer';

  @override
  String get firConfirmLoad => 'Load';

  @override
  String firRemoveTitle(String channel) {
    return 'Remove FIR from $channel?';
  }

  @override
  String firRemoveBody(String device, String channel) {
    return '$device · $channel. The output is reset to pass-through (no FIR).';
  }

  @override
  String firRestoreTitle(String channel) {
    return 'Load previous FIR into $channel?';
  }

  @override
  String get firComputed => 'Computed, not measured';

  @override
  String get firStillBypassed => 'The FIR is still off. Switch it on to hear it.';

  @override
  String get networkTitle => 'Network';

  @override
  String get networkModeLabel => 'Address mode';

  @override
  String get networkModeDhcp => 'DHCP (automatic)';

  @override
  String get networkModeStatic => 'Static';

  @override
  String networkModeUnknown(int code) {
    return 'Unknown ($code)';
  }

  @override
  String get networkIp => 'IP address';

  @override
  String get networkMask => 'Subnet mask';

  @override
  String get networkGateway => 'Gateway';

  @override
  String get networkEdit => 'Change network …';

  @override
  String get networkReadFailed =>
      'The network setup could not be read. Changing it needs the current setup as the way back.';

  @override
  String get networkIpProblemNote =>
      'The amp reports an IP problem: its address does not fit the network.';

  @override
  String networkDialogTitle(String amp) {
    return 'Network setup · $amp';
  }

  @override
  String get networkDhcpNote =>
      'The DHCP server of the network assigns the address. Without one the amp may be at 169.254.x.x (not yet checked on an amp).';

  @override
  String get networkGatewayHint => '0.0.0.0 = no gateway';

  @override
  String get networkErrInvalid => 'Not an IPv4 address (four numbers 0–255)';

  @override
  String get networkErrMask => 'Not a usable subnet mask';

  @override
  String get networkErrNetOrBroadcast => 'Network or broadcast address of this subnet';

  @override
  String get networkErrReserved => 'This address cannot be used for a device';

  @override
  String get networkErrGatewayOutside => 'The gateway is outside the subnet';

  @override
  String get networkErrGatewaySelf => 'The gateway is the amp\'s own address';

  @override
  String networkErrInUse(String amp) {
    return 'Already used by $amp';
  }

  @override
  String get networkSubnetWarning =>
      'This computer has no address in this subnet. The app may not reach the amp afterwards; it then sends the current setup back.';

  @override
  String get networkUnchanged => 'This is the current setup.';

  @override
  String get networkNext => 'Next';

  @override
  String get networkBack => 'Back';

  @override
  String networkConfirmTitle(String amp) {
    return 'Change the network of $amp?';
  }

  @override
  String get networkNow => 'Now';

  @override
  String get networkNew => 'New';

  @override
  String get networkUnknown => 'current setup unknown';

  @override
  String get networkConfirmLoss =>
      'The connection to the amp drops for a moment. The app then opens it at its new address.';

  @override
  String get networkConfirmOthers =>
      'Other control software has to find the amp at its new address.';

  @override
  String networkConfirmWayBack(int seconds) {
    return 'If the amp does not answer there within $seconds s, the app sends the old setup back.';
  }

  @override
  String get networkConfirmUnconfirmed =>
      'Not yet checked on an amp: whether it takes the setup at once or only after a restart.';

  @override
  String get networkNoWayBack =>
      'The current setup is not known, so the app cannot go back to it automatically.';

  @override
  String get networkDhcpLater =>
      'With DHCP the amp may get another address later; the discovery list then shows it under the new address.';

  @override
  String get networkApply => 'Change network';

  @override
  String get networkNewAddress => 'its new address';

  @override
  String networkPhaseWaiting(String address) {
    return 'Sent. Waiting for the amp at $address …';
  }

  @override
  String get networkPhaseVerifying => 'Found. Reading the setup back …';

  @override
  String get networkPhaseReverting =>
      'Not found at the new address. Sending the previous setup back …';

  @override
  String get networkPhaseSearching => 'Looking for the amp …';

  @override
  String get networkAppliedTitle => 'Network changed';

  @override
  String networkAppliedBody(String host) {
    return 'The amp answers at $host and reports the new setup.';
  }

  @override
  String get networkUnverifiedTitle => 'Network changed, not read back';

  @override
  String networkUnverifiedBody(String host) {
    return 'The amp answers at $host, but its setup could not be read back or differs. Check it on the amp page.';
  }

  @override
  String get networkFoundTitle => 'Amp found at its new address';

  @override
  String networkFoundBody(String host) {
    return 'The amp answers at $host. Open it to work with it.';
  }

  @override
  String get networkRevertedTitle => 'Previous setup sent back';

  @override
  String networkRevertedBody(String host) {
    return 'The amp did not answer at the new address. The app sent the previous setup back; the amp answers at $host again.';
  }

  @override
  String get networkNotFoundTitle => 'Amp not found';

  @override
  String get networkNotFoundBody =>
      'The amp answers neither at the new nor at the old address. It may take a setup only after a restart (not yet checked on an amp). Restart the amp, then search again.';

  @override
  String get networkNotFoundNoWayBack =>
      'The amp does not answer at the new address. It may take a setup only after a restart (not yet checked on an amp). Restart the amp, then search again.';

  @override
  String get networkFailedTitle => 'Nothing sent';

  @override
  String get networkSearchAgain => 'Search again';

  @override
  String get networkOpenAmp => 'Open amp';

  @override
  String get discoverySetupNetwork => 'Set up network …';

  @override
  String get evNetworkChanged => 'Network setup changed';

  @override
  String get evNetworkReverted => 'Previous network setup sent back';

  @override
  String get evNetworkNotFound => 'Amp not found after network change';

  @override
  String get evHostMoved => 'Amp moved to another address';

  @override
  String groupTagSemantics(String name) {
    return 'Group $name';
  }

  @override
  String get memberConfirmed => 'confirmed';

  @override
  String get memberSending => 'sending';

  @override
  String memberDeviatingValues(String set, String device) {
    return 'differs · sent $set / amp $device dB';
  }

  @override
  String get memberDeviating => 'deviating';

  @override
  String get memberFailed => 'not reached';

  @override
  String get memberOffline => 'offline · nothing sent';

  @override
  String get memberClamped => 'at range end';

  @override
  String get groupNewTitle => 'New group';

  @override
  String get groupNameLabel => 'Name';

  @override
  String get groupCreate => 'Create';

  @override
  String get groupMoveTitle => 'Move channels to this group?';

  @override
  String groupMoveBody(String list) {
    return 'A channel can be in one group only. These channels leave their group: $list.';
  }

  @override
  String get groupMove => 'Move';

  @override
  String groupDefaultName(int n) {
    return 'Group $n';
  }

  @override
  String get groupsEmptyTitle => 'No groups yet';

  @override
  String get groupsEmptyBody =>
      'Groups move several channels together, across amps. Select channels on the overview or take a suggestion below.';

  @override
  String groupMembersOnAmps(int count, int amps) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count channels',
      one: '1 channel',
      zero: 'no channels',
    );
    String _temp1 = intl.Intl.pluralLogic(
      amps,
      locale: localeName,
      other: '$amps amps',
      one: '1 amp',
      zero: 'no amp',
    );
    return '$_temp0 on $_temp1';
  }

  @override
  String get groupsSelectOnOverview => 'Select channels on the overview';

  @override
  String get groupNewEmpty => 'New empty group';

  @override
  String get groupsSuggested => 'Suggested from channel names';

  @override
  String get groupDelete => 'Delete group';

  @override
  String groupDeleteTitle(String name) {
    return 'Delete group “$name”?';
  }

  @override
  String groupDeleteBody(String names) {
    return '$names keep their current values on the amp, including level and the group EQ bands. Only the shared control goes away.';
  }

  @override
  String get groupLevel => 'Group level';

  @override
  String groupLevelSemantics(String name) {
    return '$name group level, relative';
  }

  @override
  String groupMuteSemantics(String name) {
    return '$name group mute';
  }

  @override
  String groupFaderSemantics(String name) {
    return '$name group fader, relative';
  }

  @override
  String groupClamped(String list) {
    return 'At the end of its level range, difference not kept: $list';
  }

  @override
  String get groupMuteMixed => 'some muted';

  @override
  String groupRetryAll(int count) {
    return 'Retry all ($count)';
  }

  @override
  String get groupRetry => 'Retry';

  @override
  String get groupNoMembers => 'No channels yet. “Add channels …” picks them on the overview.';

  @override
  String get groupNoMembersShort => 'No channels yet.';

  @override
  String groupMemberRemove(String name) {
    return 'Remove $name from the group';
  }

  @override
  String get groupAddChannels => 'Add channels …';

  @override
  String get groupEq => 'Group EQ';

  @override
  String get groupEqReserve => 'Choose bands';

  @override
  String groupConflictInUse(String name, int slot, String value) {
    return '$name: band $slot is in use ($value).';
  }

  @override
  String groupConflictOtherGroup(String name, int slot, String group) {
    return '$name: band $slot belongs to group “$group”.';
  }

  @override
  String get groupTakeOver => 'Take over';

  @override
  String get groupTakeOverTitle => 'Take over band for the group?';

  @override
  String groupTakeOverBody(String name, int slot, String value, String group) {
    return 'Band $slot of $name is now: $value. The group “$group” will write its own value there; the old value is overwritten.';
  }

  @override
  String get groupLeaveOut => 'Leave out of group EQ';

  @override
  String get groupTakeBackIn => 'Take back in';

  @override
  String get groupChooseTitle => 'Bands for the group EQ';

  @override
  String groupChooseBody(int count) {
    return 'Choose 1 to $count bands. Bands in use stay untouched on those channels until you take them over.';
  }

  @override
  String get groupSlotFree => 'free on every channel';

  @override
  String groupSlotUsed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'in use on $count channels',
      one: 'in use on 1 channel',
    );
    return '$_temp0';
  }

  @override
  String get groupChooseApply => 'Use these bands';

  @override
  String groupTagCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Group · $count channels',
      one: 'Group · 1 channel',
    );
    return '$_temp0';
  }

  @override
  String get groupOpen => 'Open group';

  @override
  String groupOffsetRelative(String value) {
    return '$value dB relative';
  }

  @override
  String get selectDone => 'Done';

  @override
  String get selectChannels => 'Select';

  @override
  String channelsSelected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count channels selected',
      one: '1 channel selected',
      zero: 'No channels selected',
    );
    return '$_temp0';
  }

  @override
  String get groupFromSelection => 'Group from selection';

  @override
  String get addToGroup => 'Add to group';

  @override
  String get colGroup => 'Group';

  @override
  String selectChannelSemantics(String name) {
    return 'Select $name';
  }

  @override
  String get hintBuildGroups =>
      'Build groups: select channels on the overview, then choose “Group from selection”.';

  @override
  String get groupSuggestionFill => 'Add';

  @override
  String get templateTopSub => 'Top/Sub';

  @override
  String get templateMonitor => 'Monitor';

  @override
  String get templateGroupSubs => 'Subs';

  @override
  String get templateGroupTops => 'Tops';

  @override
  String get templateGroupWedges => 'Wedges';

  @override
  String get templateGroupSidefills => 'Sidefills';

  @override
  String get livePrevPage => 'Previous groups';

  @override
  String get liveNextPage => 'Next groups';

  @override
  String livePage(int page, int pages) {
    return '$page / $pages';
  }

  @override
  String get liveNoAmps => 'No amps in this show yet';

  @override
  String liveAllAmpsOk(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'all $count amps ok',
      one: 'amp ok',
    );
    return '$_temp0';
  }

  @override
  String liveUngrouped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count channels without a group',
      one: '1 channel without a group',
    );
    return '$_temp0';
  }

  @override
  String get liveCreateGroup => 'Show';

  @override
  String get liveEmptyTitle => 'The live page is built from your groups';

  @override
  String get liveEmptyBody =>
      'Group channels, for example all subs. Every group gets a fader here.';

  @override
  String get liveNoChannels => 'No channels yet';

  @override
  String liveColumnSemantics(String name) {
    return 'Group $name';
  }

  @override
  String liveFailed(int count) {
    return '$count not confirmed';
  }

  @override
  String liveDeviating(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count differ',
      one: '1 differs',
    );
    return '$_temp0';
  }

  @override
  String liveOffline(int count) {
    return '$count offline';
  }

  @override
  String liveLimiting(String names) {
    return 'Limiter: $names';
  }

  @override
  String eqGroupBanner(int count, String list, String group) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Bands $list of this channel belong to group $group.',
      one: 'Band $list of this channel belongs to group $group.',
    );
    return '$_temp0 A change there applies to the whole group.';
  }

  @override
  String get eqGroupOpen => 'Open group';

  @override
  String eqGroupAskTitle(int slot, String group) {
    return 'Band $slot belongs to group $group';
  }

  @override
  String eqGroupAskBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Change it for all $count channels of the group, or leave this channel out of the group EQ and change it here only?',
      one: 'Change it for the group (1 channel), or leave this channel out of the group EQ and change it here only?',
    );
    return '$_temp0';
  }

  @override
  String get eqGroupAskGroup => 'Whole group';

  @override
  String get eqGroupAskDetach => 'Only this channel';

  @override
  String eqGroupExcluded(String group) {
    return 'This channel is left out of the EQ of group $group.';
  }

  @override
  String eqGroupAskBulkTitle(String group) {
    return 'Bands of this channel belong to group $group';
  }

  @override
  String get eqGroupAskBulkBody =>
      'Paste and A/B change every band. Leave this channel out of the group EQ first and change it here only?';

  @override
  String get scenesIntro =>
      'A scene saves levels, filters, limiters and groups of every amp, in the show and in a memory slot of every amp. It does not change FIR filters. Scenes from other software stay untouched.';

  @override
  String get scenesStore => 'Save current state as new scene';

  @override
  String get scenesEmptyTitle => 'No scenes yet';

  @override
  String get scenesEmptyBody =>
      'Set the amps, then save that state as a scene. You recall it later in one step.';

  @override
  String sceneDefaultName(int number) {
    return 'Scene $number';
  }

  @override
  String get sceneStoreTitle => 'Save scene';

  @override
  String get sceneNameLabel => 'Name';

  @override
  String sceneStoreWhere(int slot, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count amps',
      one: '1 amp',
    );
    return 'Saved in the show and in slot $slot of $_temp0.';
  }

  @override
  String get sceneStoreShowOnly => 'No amp is connected: the scene is saved in the show only.';

  @override
  String get sceneOverwrites => 'This overwrites scenes that were saved with other software:';

  @override
  String sceneOverwriteItem(String amp, String name) {
    return '$amp: “$name”';
  }

  @override
  String get scenePowerWarning => 'Do not switch the amps off while saving.';

  @override
  String get sceneSave => 'Save';

  @override
  String sceneUpdateTitle(String name) {
    return 'Overwrite “$name” with the current state?';
  }

  @override
  String get sceneUpdateBody =>
      'The scene takes the current state, in the show and in its slot on every connected amp.';

  @override
  String get sceneUpdate => 'Update';

  @override
  String get sceneRename => 'Rename';

  @override
  String get sceneRenameTitle => 'Rename scene';

  @override
  String get sceneDelete => 'Delete';

  @override
  String sceneDeleteTitle(String name) {
    return 'Delete “$name”?';
  }

  @override
  String get sceneDeleteBody =>
      'The scene leaves the show. The amps keep their memory slot as it is (they cannot delete a single slot); the next new scene uses the slot.';

  @override
  String get sceneMore => 'More for this scene';

  @override
  String get sceneRecall => 'Recall …';

  @override
  String get sceneActive => 'active';

  @override
  String sceneRecallTitle(String name) {
    return 'Recall scene “$name”?';
  }

  @override
  String get sceneGroupMuted => 'muted';

  @override
  String get sceneGroupUnmuted => 'not muted';

  @override
  String get sceneGroupEq => 'group EQ differs';

  @override
  String get sceneSignalNote =>
      'Signal is present. Whether recall briefly interrupts audio is not yet checked on an amp.';

  @override
  String get sceneRecallNoAmp => 'No connected amp: nothing can be recalled now.';

  @override
  String get sceneBusySaving => 'Saving scene … do not switch the amps off.';

  @override
  String get sceneBusyRecalling => 'Recalling scene … the amps are locked meanwhile.';

  @override
  String get sceneBusyRestoring => 'Restoring the previous state …';

  @override
  String sceneResultStored(String name, int slot, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count amps',
      one: '1 amp',
      zero: 'no amp',
    );
    return '“$name” saved in slot $slot of $_temp0';
  }

  @override
  String sceneResultShowOnly(String name) {
    return '“$name” saved in the show (no amp connected)';
  }

  @override
  String sceneResultNoSlot(String name) {
    return 'Every memory slot is used by scenes of this show: “$name” is saved in the show only.';
  }

  @override
  String sceneResultRestored(String name) {
    return 'State before “$name” restored';
  }

  @override
  String sceneResultFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count amps',
      one: '1 amp',
    );
    return '$_temp0 not done';
  }

  @override
  String sceneAmpRemaining(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count values differ',
      one: '1 value differs',
    );
    return '$_temp0';
  }

  @override
  String get sceneAmpFailed => 'failed';

  @override
  String scenePeaks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count outputs',
      one: '1 output',
    );
    return 'The amps wrote the peak limiters of $_temp0 themselves: not verified.';
  }

  @override
  String get sceneRewritePeaks => 'Write peak limiters again';

  @override
  String get sceneRestorePrevious => 'Back to previous state';

  @override
  String get evModeOffline => 'Offline mode: nothing is sent';

  @override
  String get evShowSaved => 'Show file saved';

  @override
  String get evShowSent => 'Prepared show sent';

  @override
  String get evShowTaken => 'Show took the amp\'s state';

  @override
  String get evSceneStored => 'Scene saved';

  @override
  String get evSceneRecalled => 'Scene recalled';

  @override
  String get offlineConnect => 'Connect to amps …';

  @override
  String get connectionOffline => 'Offline';

  @override
  String get menuWorkOffline => 'Work offline';

  @override
  String get menuSaveShowFile => 'Save show file …';

  @override
  String get menuOpenShowFile => 'Open show file …';

  @override
  String showFileSaved(String where) {
    return 'Show file saved: $where';
  }

  @override
  String get showFileInvalid => 'This file is not a show file this app can read.';

  @override
  String get showFileNewer => 'This show file was written by a newer version of the app.';

  @override
  String syncBanner(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count amps have',
      one: '1 amp has',
    );
    return '$_temp0 different values than the show. Nothing was sent.';
  }

  @override
  String get syncReview => 'View …';

  @override
  String get syncTitle => 'Show and amps differ';

  @override
  String get syncIntro => 'Which state counts? Nothing has been sent yet.';

  @override
  String get syncSend => 'Send to amp';

  @override
  String get syncTake => 'Take from amp';

  @override
  String get syncSending => 'Sending …';

  @override
  String get syncAllDone => 'Every amp holds the show\'s state.';

  @override
  String get sceneStoreOffline =>
      'Offline: the scene is saved in the show only. It reaches the amps\' slots when it is updated or recalled while connected.';

  @override
  String get evSceneNamesCleared => 'All memory slot names cleared';

  @override
  String get evPresetImported => 'Preset file imported';

  @override
  String get evPresetExported => 'Preset file exported';

  @override
  String get toolsSlots => 'Amp slots …';

  @override
  String get toolsExport => 'Export .sd …';

  @override
  String get toolsImport => 'Import .sd …';

  @override
  String get toolsOffline => 'Not available offline: nothing is sent to amps.';

  @override
  String get slotsReading => 'Reading slots …';

  @override
  String get slotsReadFailed => 'The slot list could not be read.';

  @override
  String get slotEmpty => 'empty';

  @override
  String slotShowTag(String name) {
    return 'Show scene: $name';
  }

  @override
  String get slotRecall => 'Recall';

  @override
  String get slotSave => 'Save here …';

  @override
  String get slotClearAll => 'Clear all names …';

  @override
  String slotRecallTitle(int slot, String name) {
    return 'Recall slot $slot \"$name\"?';
  }

  @override
  String get slotClearConfirm => 'Clear all names';

  @override
  String get slotBusyRecall => 'Recalling … amp locked';

  @override
  String get slotBusyClear => 'Clearing names …';

  @override
  String slotResultRecalled(int slot) {
    return 'Slot $slot recalled and checked.';
  }

  @override
  String slotResultErased(int slot) {
    return 'Slot $slot was empty: the previous state was restored.';
  }

  @override
  String slotResultFailed(String reason) {
    return 'Not done: $reason';
  }

  @override
  String get exportConfirm => 'Export';

  @override
  String get exportBusy => 'Reading the amp …';

  @override
  String exportDone(String where) {
    return 'Preset file saved: $where';
  }

  @override
  String importInvalid(String file) {
    return '$file is not a preset file of a known form. Nothing was sent.';
  }

  @override
  String importClassDiffers(int file, int amp) {
    return 'Class $file in the file, this amp is class $amp: limiter voltages would not fit.';
  }

  @override
  String get importConfirm => 'Import';

  @override
  String get importBusy => 'Importing … amp locked';

  @override
  String importDiffers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count values differ',
      one: '1 value differs',
    );
    return '$_temp0 after the import.';
  }

  @override
  String get importFirFailed => 'The FIR filters were not loaded correctly.';

  @override
  String importFailed(String reason) {
    return 'Import failed: $reason';
  }

  @override
  String get channelCopy => 'Copy channel';

  @override
  String get channelCopyTip =>
      'Copy crossover, PEQ, level, delay, polarity, gate and limiters of this channel';

  @override
  String channelCopied(String source) {
    return 'Settings of $source copied';
  }

  @override
  String get channelCopyUnknown =>
      'Not all values of this channel are read yet. Try again in a moment.';

  @override
  String get channelPaste => 'Paste';

  @override
  String channelPasteTip(String source) {
    return 'Paste the settings of $source';
  }

  @override
  String channelPasteTitle(String source) {
    return 'Paste settings of $source?';
  }

  @override
  String get channelPasteWhat => 'What';

  @override
  String get channelPasteWhere => 'Into';

  @override
  String get channelPasteSectionEq => 'Crossover and PEQ (all 10 filters)';

  @override
  String get channelPasteSectionLevel => 'Level';

  @override
  String get channelPasteSectionDelay => 'Delay';

  @override
  String get channelPasteSectionPolarity => 'Polarity';

  @override
  String get channelPasteSectionNoiseGate => 'Gate';

  @override
  String get channelPasteSectionLimiters => 'Limiters RMS and peak';

  @override
  String get channelPastePreview => 'Changes';

  @override
  String get channelPasteNothing => 'Nothing to change: the selected parts are already the same.';

  @override
  String get channelPasteNoTarget => 'Choose at least one channel.';

  @override
  String channelPasteCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count values',
      one: '1 value',
    );
    return '$_temp0';
  }

  @override
  String channelPasteBands(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count filters',
      one: '1 filter',
    );
    return '$_temp0';
  }

  @override
  String channelPasteGroupBands(String channel) {
    return 'Bands that a group writes on $channel stay as they are.';
  }

  @override
  String channelPasteNotOnPlatform(String channel) {
    return '$channel: this amp has no gate threshold or RMS auto; those values are left out.';
  }

  @override
  String get channelPasteHint =>
      'Undo works in one step afterwards. Mute, names and matrix are never pasted.';

  @override
  String channelPasteConfirm(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Paste into $count channels',
      one: 'Paste into 1 channel',
    );
    return '$_temp0';
  }

  @override
  String channelPasteDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Pasted into $count channels',
      one: 'Pasted into 1 channel',
    );
    return '$_temp0';
  }

  @override
  String channelPasteFailed(String channels) {
    return 'Paste on $channels not confirmed. See the channel for details.';
  }

  @override
  String channelPasteFromTo(String from, String to) {
    return '$from → $to';
  }

  @override
  String get eqCompare => 'Compare';

  @override
  String get eqCompareTip =>
      'Show the curve of another output, for example the sub under the top, and their sum';

  @override
  String get eqCompareNone => 'No comparison';

  @override
  String get eqCompareSum => 'Sum';

  @override
  String eqCompareLegend(String channel) {
    return '– – $channel (computed)';
  }

  @override
  String classMaxValue(String rms, String peak) {
    return '$rms Vrms · $peak Vp';
  }

  @override
  String get classRated => 'Per data sheet';

  @override
  String get classRatedInvalid => 'Enter a voltage between 10 and 400 V.';

  @override
  String get classMatches => 'Fits the class the amp works with.';

  @override
  String classMismatch(String max, String rated, String set, String real) {
    return 'The class in the amp name does not fit the rated voltage ($max V instead of $rated V). Every limiter then acts at a different voltage than set: $set V set ≈ $real V real (estimate). Have the amp name corrected and measure the limiters with a meter.';
  }

  @override
  String get classNoMax => 'The amp reports no limiter maximum.';

  @override
  String get bridgeOff => 'off (stereo)';

  @override
  String limiterClassMax(String rms, String peak) {
    return 'Amp maximum $rms Vrms · $peak Vp; the amp refuses higher thresholds. It reports this itself, not yet checked on an amp.';
  }

  @override
  String get limiterClassMaxUnknown =>
      'The amp reports no usable maximum for this output; thresholds are only checked against the app\'s ranges.';

  @override
  String limiterRealEstimate(String rms, String peak) {
    return 'Class does not fit the rated voltage: real ≈ $rms Vrms · $peak Vp (estimate, measure it).';
  }

  @override
  String limiterBridged(int a, int b, String rms) {
    return 'Out $a+$b bridged: the speaker sees up to twice the channel voltage, ≈ $rms Vrms (computed).';
  }

  @override
  String get evSpeakerPresetApplied => 'Speaker preset applied';

  @override
  String get evSpeakerPresetUnlocked => 'Speaker preset unlocked';

  @override
  String get evSpeakerPresetLocked => 'Speaker preset locked';

  @override
  String get presetLockedShort => 'locked by speaker preset';

  @override
  String presetBlockLocked(String name) {
    return 'Locked by speaker preset \"$name\". Unlock it in the preset bar to change it.';
  }

  @override
  String presetEqLocked(String name) {
    return 'Bands of speaker preset \"$name\" are locked.';
  }

  @override
  String presetFirLocked(String name) {
    return 'The FIR belongs to speaker preset \"$name\" and is locked.';
  }

  @override
  String presetLimiterLocked(String name) {
    return 'The limiters belong to speaker preset \"$name\" and are locked.';
  }

  @override
  String get presetBarTitle => 'Speaker preset';

  @override
  String get presetNone => 'none';

  @override
  String get presetStateLocked => 'locked';

  @override
  String get presetStateUnlocked => 'unlocked';

  @override
  String presetDiffers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count values differ from the preset',
      one: '1 value differs from the preset',
    );
    return '$_temp0';
  }

  @override
  String get presetReapply => 'Apply again';

  @override
  String get presetLoad => 'Load preset …';

  @override
  String get presetSave => 'Save as preset …';

  @override
  String get presetUnlock => 'Unlock';

  @override
  String get presetLock => 'Lock';

  @override
  String get presetDetach => 'Detach';

  @override
  String get presetDetachTip => 'Removes the preset from this output. The values stay on the amp.';

  @override
  String presetLibraryTitle(String channel) {
    return 'Load speaker preset into $channel';
  }

  @override
  String get presetLibraryEmpty =>
      'No presets yet. Set up an output and save it with \"Save as preset …\".';

  @override
  String presetSumCrossover(String hp, String lp) {
    return 'HP $hp · LP $lp';
  }

  @override
  String presetSumPeq(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'PEQ: $count bands on',
      one: 'PEQ: 1 band on',
    );
    return '$_temp0';
  }

  @override
  String get presetSumNoPeq => 'PEQ not included';

  @override
  String presetSumFir(String name) {
    return 'FIR: $name';
  }

  @override
  String get presetSumNoFir => 'FIR not included';

  @override
  String presetSumLimiter(String rms, String peak) {
    return 'Limiter $rms Vrms / $peak Vp';
  }

  @override
  String get presetApply => 'Apply and lock';

  @override
  String get presetApplyNote =>
      'Sends the values, checks them afterwards and locks them on this output. Limiter thresholds are volts at the amp output.';

  @override
  String get presetDelete => 'Delete';

  @override
  String presetDeleteConfirm(String name) {
    return 'Delete \"$name\" from the library? Shows that use it keep their own copy.';
  }

  @override
  String presetSaveTitle(String channel) {
    return 'Save $channel as speaker preset';
  }

  @override
  String get presetName => 'Name';

  @override
  String get presetWithPeq => 'Include PEQ bands';

  @override
  String get presetWithPeqHint =>
      'Off: the preset holds crossover and limiters, the PEQ stays free for room tuning.';

  @override
  String get presetWithFir => 'Include FIR';

  @override
  String get presetSaveUnknown =>
      'Not all values of this output are known yet. Read the amp first.';

  @override
  String presetSaved(String name) {
    return 'Saved \"$name\" in the library';
  }

  @override
  String presetApplied(String name) {
    return '\"$name\" applied and confirmed';
  }

  @override
  String presetApplyFailed(String name) {
    return '\"$name\" not fully confirmed. Check the values and apply it again.';
  }

  @override
  String get presetNeedsShow => 'Speaker presets need an open show and a connected amp.';

  @override
  String presetPasteLocked(String where) {
    return '$where: parts locked by a speaker preset are skipped';
  }

  @override
  String get badgeDemo => 'DEMO';

  @override
  String get badgeOffline => 'OFFLINE';

  @override
  String get offlineBarTitle => 'Offline';

  @override
  String get offlineBarText =>
      'Nothing is sent. Changes only go into the show. The amps keep playing as before.';

  @override
  String get offlineBarShort => 'Nothing is sent.';

  @override
  String statusBarAmps(int total, int inSync) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$total amps',
      one: '1 amp',
    );
    return '$_temp0 · $inSync confirmed';
  }

  @override
  String statusBarOfflineAmps(int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$total amps in the show',
      one: '1 amp in the show',
    );
    return '$_temp0 · not connected';
  }

  @override
  String get statusBarOfflineMode => 'Offline mode: nothing is sent';

  @override
  String get problemsNoneShort => 'No problems';

  @override
  String confirmedAt(String time) {
    return 'Confirmed by the amp · $time';
  }

  @override
  String get confirmedPlain => 'Confirmed by the amp';

  @override
  String get confirmSending => 'Sending …';

  @override
  String get confirmDeviating => 'Values differ from the amp';

  @override
  String get confirmShowOnly => 'Only in the show';

  @override
  String sidebarGroupCount(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count channels',
      one: '1 channel',
    );
    return '$name, $_temp0';
  }

  @override
  String overviewSubtitle(int amps, int channels) {
    String _temp0 = intl.Intl.pluralLogic(
      amps,
      locale: localeName,
      other: '$amps amps',
      one: '1 amp',
    );
    String _temp1 = intl.Intl.pluralLogic(
      channels,
      locale: localeName,
      other: '$channels channels',
      one: '1 channel',
    );
    return '$_temp0 · $_temp1';
  }

  @override
  String get evUiOperate => 'Operating lock: Operate (only level, mute, scene recall)';

  @override
  String get evMuteAllJoined => 'Muted on reconnect (mute all is active)';

  @override
  String muteAllHintTitle(int outputs, int amps) {
    String _temp0 = intl.Intl.pluralLogic(
      outputs,
      locale: localeName,
      other: '$outputs outputs',
      one: '1 output',
    );
    String _temp1 = intl.Intl.pluralLogic(
      amps,
      locale: localeName,
      other: '$amps amps',
      one: '1 amp',
    );
    return 'Mute all $_temp0 in $_temp1';
  }

  @override
  String get muteAllHintHold => 'Hold 1 s until the bar is full. Letting go cancels.';

  @override
  String get muteAllHintMemory => 'The app remembers which outputs were muted before.';

  @override
  String muteAllHintOffline(int count, String names) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$names are offline and cannot be muted.',
      one: '$names is offline and cannot be muted.',
    );
    return '$_temp0';
  }

  @override
  String get muteAllHintReturn => 'An amp that comes back while all is muted is muted at once.';

  @override
  String get muteAllDialogTitle => 'Mute all outputs?';

  @override
  String get muteBarTitle => 'All outputs muted';

  @override
  String muteBarSince(String time) {
    return 'since $time';
  }

  @override
  String muteBarConfirmed(int ok, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$total reachable amps',
      one: '1 reachable amp',
    );
    return '$ok of $_temp0 confirmed';
  }

  @override
  String muteBarLoud(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count outputs loud again',
      one: '1 output loud again',
    );
    return '$_temp0';
  }

  @override
  String muteBarOffline(String names) {
    return '$names offline';
  }

  @override
  String get muteBarUnknown => 'previous state not known';

  @override
  String get muteBarPartialTitle => 'Not all amps muted';

  @override
  String muteBarPartial(int count, String names) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$names have not confirmed and may still be playing',
      one: '$names has not confirmed and may still be playing',
    );
    return '$_temp0';
  }

  @override
  String get muteBarRetry => 'Try again';

  @override
  String restorePreviewTitle(String time) {
    return 'Restore: back to the state of $time';
  }

  @override
  String restorePreviewLoud(int outputs, int amps) {
    String _temp0 = intl.Intl.pluralLogic(
      outputs,
      locale: localeName,
      other: '$outputs outputs',
      one: '1 output',
    );
    String _temp1 = intl.Intl.pluralLogic(
      amps,
      locale: localeName,
      other: '$amps amps',
      one: '1 amp',
    );
    return 'Get loud again: $_temp0 in $_temp1.';
  }

  @override
  String restorePreviewStay(String list) {
    return 'Stay muted because they were muted before: $list.';
  }

  @override
  String get restorePreviewKept => 'Levels and all other values were not changed.';

  @override
  String unmuteAllPreviewTitle(int outputs, int amps) {
    String _temp0 = intl.Intl.pluralLogic(
      outputs,
      locale: localeName,
      other: '$outputs outputs',
      one: '1 output',
    );
    String _temp1 = intl.Intl.pluralLogic(
      amps,
      locale: localeName,
      other: '$amps amps',
      one: '1 amp',
    );
    return 'All loud again: $_temp0 in $_temp1';
  }

  @override
  String get unmuteAllPreviewWarn =>
      'Outputs that were muted on purpose get loud too. Single outputs can be unmuted with M.';

  @override
  String get levelEdit => 'Edit';

  @override
  String get levelOperate => 'Operate';

  @override
  String get levelLocked => 'Locked';

  @override
  String get levelOperateBar => 'Only level, mute and scene recall. Everything else is view only.';

  @override
  String get levelOperateShort => 'Only level, mute, scenes.';

  @override
  String get levelLockedBar => 'View only. Mute all still works; restoring needs unlocking.';

  @override
  String get levelLockedShort => 'View only.';

  @override
  String get levelUnlockHold => 'Hold 2 s: edit';

  @override
  String get levelOperateHint => 'Operate: only level, mute and scene recall. Hold 2 s to edit.';

  @override
  String get levelLockedHint => 'Locked: view only. Hold 2 s to edit.';

  @override
  String lockMenuTooltip(String level) {
    return 'Operating lock: $level';
  }

  @override
  String get levelEditInfo => 'Everything can be changed.';

  @override
  String get ampNameInShow => 'Name in the show';

  @override
  String get ampLocation => 'Location';

  @override
  String get ampNameInAmp => 'Name in the amp';

  @override
  String get ampNameInAmpOnlyNewer => 'firmware 1.19 only';

  @override
  String get ampNameInAmpHelp =>
      'Stored in the amp itself; other control software shows it. Not yet checked on an amp.';

  @override
  String get ampNameInAmpFailed => 'The amp did not confirm the name.';

  @override
  String get ampNameInAmpInvalid =>
      'At most 32 characters: letters without accents, digits and simple punctuation.';

  @override
  String ampIdentifyOff(int seconds) {
    return 'off · $seconds s';
  }

  @override
  String ampIdentifyHelp(int seconds) {
    return 'The app turns blinking off again after $seconds s. What the amp shows meanwhile is not yet checked on an amp.';
  }

  @override
  String get ampModel => 'Model';

  @override
  String ampModelValue(int inputs, int outputs) {
    return '$inputs inputs · $outputs outputs';
  }

  @override
  String get ampFirmware => 'Firmware';

  @override
  String ampRunTimeHours(String hours) {
    return '$hours h';
  }

  @override
  String get ampRunTimeHelp =>
      'As the amp reports them. Whether they keep counting in standby is not yet checked on an amp.';

  @override
  String get ampDataOlder => 'Only firmware 1.19 reports serial number, operating hours and MAC.';

  @override
  String get ampPowerTitle => 'Power and bridge';

  @override
  String get ampMaxVoltage => 'Max. voltage';

  @override
  String get ampMaxVoltageHelp =>
      'The maximum the amp reports itself; it takes no higher limiter thresholds. Not yet measured on an amp.';

  @override
  String get ampRated => 'Per data sheet';

  @override
  String get ampRatedFits => 'fits';

  @override
  String get ampRatedDiffers => 'differs';

  @override
  String get ampRatedNone => 'not entered';

  @override
  String get ampRatedChange => 'Change …';

  @override
  String get ampRatedEnter => 'Enter …';

  @override
  String ampRatedMismatch(String max, String rated, String set, String real) {
    return 'The amp reports $max instead of $rated Vrms. Limiters therefore act at another voltage: $set V set ≈ $real V real (estimate). Have the amp checked and measure the limiters.';
  }

  @override
  String ampRatedDialogTitle(String amp) {
    return 'Output voltage of $amp per data sheet';
  }

  @override
  String get ampRatedDialogBody =>
      'Output voltage from the data sheet of the amp. The app compares it with the maximum the amp reports. Leave empty to remove it.';

  @override
  String ampBridge(int a, int b) {
    return 'Bridge out $a + $b';
  }

  @override
  String get ampBridgeOn => 'on (bridged)';

  @override
  String get ampBridgeParallel => 'off (parallel)';

  @override
  String get ampBridgeHelp =>
      'How the amp stores the bridge; the meaning is derived and not yet checked on an amp. It can only be switched on the amp.';

  @override
  String get ampBridgeWiring =>
      'Connect a bridge cable to a bridged pair only, otherwise the limiter does not protect.';

  @override
  String get ampOperationTitle => 'Controls on the amp';

  @override
  String get ampRotaryFree => 'free';

  @override
  String get ampRotaryLocked => 'locked';

  @override
  String get ampStandbyOn => 'Switch to standby …';

  @override
  String get ampStandbyOff => 'End standby …';

  @override
  String get ampStandbyActive => 'in standby · all outputs silent';

  @override
  String get ampStandbyNote =>
      'Standby silences all four outputs; the settings stay. The fans keep running.';

  @override
  String get ampStandbyBodyQuiet => 'Standby silences all four outputs. The settings stay.';

  @override
  String ampStandbyAffected(String channels) {
    return 'Affected: $channels (signal)';
  }

  @override
  String get ampStandbyHold => 'Hold 2 s: standby';

  @override
  String ampStandbyOffTitle(String amp) {
    return 'End standby of $amp?';
  }

  @override
  String get ampStandbyOffBody => 'All four outputs play again with their settings afterwards.';

  @override
  String get ampStandbyOffHold => 'Hold 2 s: end standby';

  @override
  String get ampNetworkHold => 'Hold 2 s: change network';

  @override
  String get ampFilesTitle => 'Memory slots and files in the amp';

  @override
  String get ampSlots => 'Memory slots';

  @override
  String get ampSlotsOpen => 'Open …';

  @override
  String ampSlotsSummary(int count, int used) {
    return '$count slots · $used used';
  }

  @override
  String get ampSlotsHelp => 'The amp reports the number of slots. Not yet checked on an amp.';

  @override
  String get ampPresetFile => 'Preset file (.sd)';

  @override
  String get ampImport => 'Import …';

  @override
  String get ampExport => 'Export …';

  @override
  String ampSlotsDialogTitle(String amp) {
    return 'Memory slots in the amp · $amp';
  }

  @override
  String get ampSlotsDialogIntro =>
      'The amp\'s own memory slots. Show scenes across several amps are under Scenes.';

  @override
  String get ampSlotShowScene => 'Show scene';

  @override
  String ampSlotShowSceneOf(String name) {
    return 'Show scene \"$name\"';
  }

  @override
  String get ampSlotRecall => 'Recall …';

  @override
  String get ampSlotSave => 'Save here …';

  @override
  String get ampSlotsClearAll => 'Delete all names …';

  @override
  String get ampSlotRecallBody =>
      'The amp takes the whole stored scene, all four inputs and outputs.';

  @override
  String get ampSlotRecallOnlyName =>
      'The app cannot read what is inside beforehand; it only knows the name.';

  @override
  String get ampSlotRecallCheck =>
      'Afterwards it reads everything back. If a limiter rises or a high-pass goes, it offers \"Back to the previous state\".';

  @override
  String get ampSignalDropout =>
      'Signal is playing. Whether the sound drops out briefly is not yet checked on an amp.';

  @override
  String get ampSlotRecallHold => 'Hold 2 s: recall';

  @override
  String get ampRestoreBefore => 'Back to the previous state';

  @override
  String get ampRestoreBusy => 'Sending the previous state … amp locked';

  @override
  String get ampRestoreDone => 'Previous state back in the amp and verified.';

  @override
  String ampSlotSaveTitle(int slot) {
    return 'Save the current state in memory slot $slot?';
  }

  @override
  String get ampSlotSaveBody => 'The sound does not change.';

  @override
  String get ampSlotNameLabel => 'Slot name';

  @override
  String ampSlotSaveOverwrite(int slot, String name) {
    return 'Memory slot $slot holds \"$name\" and is overwritten.';
  }

  @override
  String ampSlotOverwriteTitle(int slot, String name) {
    return 'Overwrite memory slot $slot \"$name\"?';
  }

  @override
  String ampSlotOverwriteBody(String amp, int slot) {
    return 'The current state of $amp is saved in slot $slot. The sound does not change.';
  }

  @override
  String ampSlotOverwriteScene(int slot, String scene) {
    return 'Slot $slot belongs to the show scene \"$scene\". Whoever recalls it gets the new state in this amp afterwards.';
  }

  @override
  String get ampSlotOverwriteUpdate => 'To renew the show scene itself, use \"Update\" there.';

  @override
  String get ampSlotOverwrite => 'Overwrite';

  @override
  String ampClearTitle(String amp) {
    return 'Delete all memory slot names in $amp?';
  }

  @override
  String get ampClearBody =>
      'The amp cannot delete a single memory slot, only all names at once. Slots without a name can no longer be recalled. The sound does not change.';

  @override
  String ampClearLost(String names) {
    return 'Gone: $names';
  }

  @override
  String ampClearScenes(int count, String names) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'The show scenes $names are then missing in this amp.',
      one: 'The show scene $names is then missing in this amp.',
    );
    return '$_temp0';
  }

  @override
  String get ampClearResave => 'Save the show scenes in this amp again right after (recommended)';

  @override
  String get ampClearConfirm => 'Delete all names';

  @override
  String ampResultSaved(int slot) {
    return 'Saved in memory slot $slot.';
  }

  @override
  String get ampResultCleared => 'All names deleted.';

  @override
  String ampResultResaved(String names) {
    return 'Saved again: $names.';
  }

  @override
  String ampResultNotResaved(String names) {
    return 'Not saved again because the amp holds another state now: $names. On recall the app transfers these show scenes completely.';
  }

  @override
  String ampExportTitle(String amp) {
    return 'Export $amp as an .sd file';
  }

  @override
  String get ampExportBody =>
      'Saves the whole state of the amp as an .sd file. The vendor software can open it too.';

  @override
  String ampExportFir(int count) {
    return 'The FIR filters of the $count outputs go into the file too.';
  }

  @override
  String ampImportTitle(String file, String amp) {
    return 'Import \"$file\" into $amp?';
  }

  @override
  String get ampImportReplaces =>
      'All settings of all four inputs and outputs are replaced: crossovers, EQ, limiters, matrix, levels. The sound may drop out for about 1 second.';

  @override
  String get ampImportOlder => 'The file comes from an amp with firmware 1.18.';

  @override
  String get ampImportHow => 'How should the values arrive?';

  @override
  String get ampImportAdapt => 'Adapt to this amp (recommended)';

  @override
  String get ampImportAdaptHint =>
      'The amp converts levels and gain for itself. The vendor software does the same.';

  @override
  String get ampImportLiteral => 'Take the values 1:1 from the file';

  @override
  String get ampImportLiteralHint =>
      'Can be much louder, e.g. input 0 dB instead of −18 dB (not yet checked on an amp).';

  @override
  String get ampImportPerFile => 'Applies to this file only.';

  @override
  String get ampImportChanges => 'What changes';

  @override
  String ampImportCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count values differ from the amp',
      one: '1 value differs from the amp',
      zero: 'No value differs from the amp',
    );
    return '$_temp0';
  }

  @override
  String get ampImportUnknown =>
      'The amp\'s state is not read yet, so the changes cannot be shown beforehand.';

  @override
  String ampLimiterRises(String list) {
    return 'Limiters are raised: $list. This can damage the speakers.';
  }

  @override
  String ampLimiterRise(String channel, String from, String to, String unit) {
    return '$channel $from → $to $unit';
  }

  @override
  String ampLimiterOff(String channel, String kind) {
    return '$channel $kind off';
  }

  @override
  String ampHighPassGone(String channels) {
    return 'High-pass goes: $channels. Low frequencies then reach the speakers unfiltered and can damage them.';
  }

  @override
  String get ampImportFirNone => 'FIR filters in the file: none · the FIR in the amp stays';

  @override
  String ampImportFirSome(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count outputs',
      one: '1 output',
    );
    return 'FIR filters in the file: $_temp0 · loaded too';
  }

  @override
  String get ampImportClassFits => 'The file fits this amp (same power)';

  @override
  String get ampImportClassDiffers =>
      'The file comes from an amp with another power rating. The limiters act at other voltages here than in the file and can damage the speakers.';

  @override
  String get ampImportNotTaken =>
      'This amp does not take the rotary lock, scene name, priorities, gain fields and limiter maximum from a file.';

  @override
  String get ampImportNewerOnOlder =>
      'This file is for firmware 1.19. This amp with firmware 1.18 cannot take it.';

  @override
  String get ampImportAfter => 'Afterwards the app reads everything back and checks it.';

  @override
  String get ampImportHold => 'Hold 2 s: import';

  @override
  String get ampImportHoldLiteral => 'Hold 2 s: import 1:1';

  @override
  String get ampImportDone => 'Imported and confirmed by the amp.';

  @override
  String get newShowButton => 'New show…';

  @override
  String get startColShow => 'Show';

  @override
  String get startColSaved => 'Saved';

  @override
  String get startColAmps => 'Amps';

  @override
  String get startColGroups => 'Groups';

  @override
  String get startColScenes => 'Scenes';

  @override
  String get startHintDrop => 'You can also drag show files into the window.';

  @override
  String get startEmptyTitle => 'No shows yet';

  @override
  String get startEmptyBody => 'Create a new show or open a show file.';

  @override
  String get startDemoBody => 'Four simulated amps to try things out.';

  @override
  String get startMissingFile => 'File missing';

  @override
  String get startFindFile => 'Find…';

  @override
  String startFindFileSemantics(String name) {
    return '$name: file missing. Find the show file';
  }

  @override
  String startVersion(String version) {
    return 'Version $version';
  }

  @override
  String get startAbout => 'About the app';

  @override
  String get startDropHere => 'Release to open the show file';

  @override
  String startRowSemantics(String name, String date, String amps, String groups, String scenes) {
    return '$name, saved $date, $amps, $groups, $scenes';
  }

  @override
  String showMenuSemantics(String name) {
    return 'Actions for $name';
  }

  @override
  String get showMenuOpen => 'Open';

  @override
  String get showMenuRename => 'Rename…';

  @override
  String get showMenuDuplicate => 'Duplicate';

  @override
  String get showMenuRevealFinder => 'Show in Finder';

  @override
  String get showMenuRevealExplorer => 'Show in Explorer';

  @override
  String get showMenuRevealFiles => 'Show in Files';

  @override
  String get showMenuDelete => 'Delete…';

  @override
  String get showRevealFailed => 'The file could not be shown.';

  @override
  String get renameShowTitle => 'Rename show?';

  @override
  String get renameShowConfirm => 'Rename';

  @override
  String get showNameLabel => 'Name';

  @override
  String get showCopyWord => 'copy';

  @override
  String get deleteShowConfirm => 'Delete';

  @override
  String get deleteShowMissingBody =>
      'The show file is already gone. The entry is removed from the list. The amps keep their settings.';

  @override
  String newShowDefaultName(String date) {
    return 'New show $date';
  }

  @override
  String get newShowGroups => 'Create groups';

  @override
  String get newShowGroupsNone => 'None';

  @override
  String get newShowGroupsNoneHint =>
      'The show starts without groups. You can create groups at any time. Nothing changes on the amps.';

  @override
  String newShowGroupsHint(String first, String second) {
    return 'Creates the empty groups $first and $second. You assign the channels afterwards. Nothing changes on the amps.';
  }

  @override
  String get newShowCreate => 'Create';

  @override
  String get emptyLiveAddIp => 'Add by IP address…';

  @override
  String get addIpTitle => 'Add an amp by IP address';

  @override
  String get addIpBody => 'The app only reads the amp. Nothing is sent.';

  @override
  String get addIpConfirm => 'Add';

  @override
  String get ovColChannel => 'Channel';

  @override
  String get ovColSignal => 'dBFS';

  @override
  String get ovColGr => 'GR dB';

  @override
  String get ovColVp => 'Vp';

  @override
  String get ovColLoad => 'Load Ω';

  @override
  String get ovColTemp => '°C';

  @override
  String get ovColStatus => 'Status';

  @override
  String get ovColLevel => 'Level dB';

  @override
  String get ovColGroup => 'Group';

  @override
  String get ovColGrHint => 'Gain reduction of the limiter in dB (0 = no reduction).';

  @override
  String get ovColVpHint => 'Output voltage, peak, in volts.';

  @override
  String get ovColLoadHint =>
      'Load estimated from voltage and current (V / A). Only shown while current flows.';

  @override
  String get ovMeterUnverified =>
      'Signal level from the amp\'s status message, shown in dBFS. The scale is derived and not yet checked on an amp.';

  @override
  String get ovTempUnverified =>
      'Channel temperature as the amp reports it. The unit °C is assumed and not yet checked on an amp.';

  @override
  String get ovLoadOpen => 'open';

  @override
  String get ovClip => 'Clip';

  @override
  String ovPsu(String value) {
    return 'PSU $value °C';
  }

  @override
  String ovOfflineLine(String time, String ip, int count) {
    return 'offline since $time · $ip · $count channels in the show';
  }

  @override
  String get ovConnectingLine => 'connecting · reading the state, nothing is sent';

  @override
  String get ovReconnect => 'Reconnect';

  @override
  String get ovFindAmps => 'Search the network for amps…';

  @override
  String get ovSelectHint => 'Click selects.';

  @override
  String get ovStandbyOn => 'In standby';

  @override
  String ampMenuSemantics(String amp) {
    return 'Actions for $amp';
  }

  @override
  String get ampMenuOpenPage => 'Open amp page';

  @override
  String get ampMenuRename => 'Rename…';

  @override
  String get ampMenuLocation => 'Change location…';

  @override
  String get ampMenuIdentify => 'Flash';

  @override
  String get ampMenuIdentifyHint => 'to find it in the rack';

  @override
  String get ampMenuIdentifyStop => 'Stop flashing';

  @override
  String get ampMenuIdentifyOlder => 'firmware 1.19 only';

  @override
  String get ampMenuStandby => 'Standby…';

  @override
  String get ampMenuWake => 'End standby…';

  @override
  String get ampMenuRemove => 'Remove from show…';

  @override
  String get ampMenuScenario => 'Demo scenario';

  @override
  String get renameAmpTitle => 'Rename amp?';

  @override
  String get ampNameLabel => 'Name';

  @override
  String get locationTitle => 'Change location?';

  @override
  String get locationLabel => 'Location';

  @override
  String get locationHint => 'e.g. stage left. Leave empty to remove it.';

  @override
  String removeAmpTitle(String amp) {
    return 'Remove $amp from the show?';
  }

  @override
  String get removeAmpConfirm => 'Remove';

  @override
  String get standbyBodyQuiet => 'Standby silences all four outputs of this amp.';

  @override
  String standbyAffected(String channels) {
    return 'Affected: $channels (signal)';
  }

  @override
  String get standbyHold => 'Hold 2 s: standby';

  @override
  String wakeTitle(String amp) {
    return 'End standby of $amp?';
  }

  @override
  String get wakeBody => 'All four outputs play again at their current level.';

  @override
  String get wakeHold => 'Hold 2 s: end standby';

  @override
  String get inspectorNoChannel => 'No channel selected';

  @override
  String get inspectorNoChannelHint => 'Click a channel in the table.';

  @override
  String get inspectorDone => 'Done';

  @override
  String get inspectorClose => 'Close the inspector';

  @override
  String get liveVoltage => 'Voltage';

  @override
  String get liveCurrent => 'Current';

  @override
  String get liveLoad => 'Load (estimated)';

  @override
  String get liveTemp => 'Temperature';

  @override
  String get liveGr => 'Gain reduction';

  @override
  String get delayInMetres => 'Delay in metres';

  @override
  String get responseFootnoteOutput => 'Crossover, EQ and FIR combined';

  @override
  String get responseFootnoteInput => 'Crossover and EQ combined';

  @override
  String get inputLevel => 'Input level';

  @override
  String get outputLevel => 'Output level';

  @override
  String channelDelayMetres(String channel) {
    return '$channel delay in metres';
  }

  @override
  String get inputMeterLabel => 'Input';

  @override
  String get inputMeterHint =>
      'Level the amp reports for this input (shown as on the vendor software). Not yet checked on an amp.';

  @override
  String inputMeterSemantics(String value, String clip) {
    return 'Input level $value$clip, not yet checked on an amp';
  }

  @override
  String get inputClipOn => ', clipping';

  @override
  String get selectorInputs => 'Inputs';

  @override
  String get selectorOutputs => 'Outputs';

  @override
  String get selectorWholeAmp => 'Whole amp';

  @override
  String channelInLong(int number) {
    return 'Input $number';
  }

  @override
  String channelOutLong(int number) {
    return 'Output $number';
  }

  @override
  String matrixMarked(String channel) {
    return 'Marked: $channel';
  }

  @override
  String get matrixAxes => 'Inputs →\nOutputs ↓';

  @override
  String get matrixOffUnverified =>
      'That \"off\" really means \"does not reach this output\" is not yet checked on an amp.';

  @override
  String get matrixOnWord => 'on';

  @override
  String get matrixOffWord => 'off';

  @override
  String get matrixToggleHint => 'switch the route on or off';

  @override
  String get matrixRoute => 'Route';

  @override
  String matrixOpenInput(String name) {
    return 'Open input $name';
  }

  @override
  String matrixOpenOutput(String name) {
    return 'Open output $name';
  }

  @override
  String get matrixTotal => 'Total to output';

  @override
  String matrixTotalParts(String input, String matrix, String output) {
    return 'Input $input · Matrix $matrix · Output $output';
  }

  @override
  String get matrixOpenPage => 'Open matrix page';

  @override
  String get matrixGoToOutput => 'On to output';

  @override
  String get matrixBackToInput => 'Back to input';

  @override
  String get channelRename => 'Rename …';

  @override
  String channelRenameSemantics(String channel, String name) {
    return 'Rename $channel, current name $name';
  }

  @override
  String get sourceAuto => 'Automatic';

  @override
  String sourceAutoNow(String source) {
    return 'Automatic (now $source)';
  }

  @override
  String get sourceConnection => 'Connection';

  @override
  String get sourceConnectionHint =>
      'Which setting means which connection is derived from the amp’s memory and not yet checked on an amp.';

  @override
  String get sourceNotAvailable => 'This amp has no such connection';

  @override
  String get analogJack => 'Analog jack';

  @override
  String get analogJackHint => 'Which analog jack feeds this input. Not yet checked on an amp.';

  @override
  String analogJackItem(int n) {
    return 'In $n';
  }

  @override
  String get failoverTitle => 'Switch on signal loss';

  @override
  String get failoverIntroActive =>
      'If the active source drops below the threshold, the amp switches to the next one in line.';

  @override
  String get failoverIntroInactive => 'Only with connection “Automatic”.';

  @override
  String get gainMatchIntro =>
      'Matches level and delay of the sources so nothing jumps when switching.';

  @override
  String namesAnd(String first, String last) {
    return '$first and $last';
  }

  @override
  String get xoTitle => 'Crossover';

  @override
  String xoSummary(String hp, String lp) {
    return 'High-pass $hp · Low-pass $lp';
  }

  @override
  String xoGraphSemantics(String name, String summary) {
    return '$name crossover curve, computed: $summary';
  }

  @override
  String get legendCrossover => 'Crossover';

  @override
  String get legendWholeChannel => 'whole channel with PEQ';

  @override
  String get legendPeqTotal => 'PEQ total';

  @override
  String get legendCrossoverOwnPage => 'Crossover (own page)';

  @override
  String get eqComputedFs => 'Computed, not measured';

  @override
  String get xoGestures => 'Drag a point: frequency · ⇧ fine';

  @override
  String get xoGesturesTouch => 'Drag a point: frequency';

  @override
  String get peqGestures =>
      'Drag a point: frequency and gain · Scroll: Q · ⇧ fine · Double click: values';

  @override
  String get peqGesturesTouch => 'Drag a point: frequency and gain · two fingers: Q';

  @override
  String get passCardHp => 'High-pass (HP)';

  @override
  String get passCardLp => 'Low-pass (LP)';

  @override
  String get passFamilyLabel => 'Characteristic';

  @override
  String get passSlope => 'Slope';

  @override
  String get slopeUnit => 'dB/oct';

  @override
  String get slopeNotForFamily => 'Bessel and Linkwitz-Riley exist only with 12, 24 and 48 dB/oct.';

  @override
  String get filterBypass => 'Bypass filters';

  @override
  String get bypassBanner =>
      'Crossover and PEQ are bypassed. The signal passes without these filters.';

  @override
  String get bypassReenable => 'Switch back on';

  @override
  String get peqTitle => 'PEQ';

  @override
  String get peqBypassNote => 'Bypass acts on crossover and PEQ together';

  @override
  String get eqMore => 'More EQ actions';

  @override
  String get peqColOn => 'On';

  @override
  String get peqColBand => 'Band';

  @override
  String get peqColFreq => 'Frequency Hz';

  @override
  String get peqColGain => 'Gain dB';

  @override
  String get chainBypassed => 'bypassed';

  @override
  String hpOffTitle(String name) {
    return 'Switch off the high-pass of $name?';
  }

  @override
  String hpOffBodyInput(String name, String outputs) {
    return '$name feeds $outputs.';
  }

  @override
  String hpOffWarnInput(String freq, String outputs) {
    return 'The high-pass at $freq is gone. $outputs then also get the lowest frequencies.';
  }

  @override
  String hpOffWarnOutput(String freq) {
    return 'The high-pass at $freq is gone. The speaker then also gets the lowest frequencies.';
  }

  @override
  String get hpOffHold => 'Hold 2 s: switch off';

  @override
  String bypassTitle(String name) {
    return 'Bypass crossover and PEQ of $name?';
  }

  @override
  String bypassBodyInput(String outputs) {
    return 'The input then runs without filters. It feeds $outputs.';
  }

  @override
  String get bypassBodyOutput => 'The output then runs without filters.';

  @override
  String get bypassUnverified => 'What exactly the amp bypasses is not yet checked on an amp.';

  @override
  String get bypassHold => 'Hold 2 s: bypass';

  @override
  String get gateExplain => 'Mutes the output as soon as the signal falls below the threshold.';

  @override
  String get gateFixedValue => 'fixed in the amp, about −84 dBFS';

  @override
  String get gateThresholdUnverified =>
      'Not yet checked on an amp. The amp does not report whether the gate is open or closed.';

  @override
  String get gateFixedUnverified =>
      'Fixed in the amp, not adjustable. The value is derived from the vendor software and not yet measured on an amp.';

  @override
  String gateSubHint(String freq) {
    return 'Low-pass at $freq, so this is a sub: the gate cuts off quiet bass and decays here.';
  }

  @override
  String get gateTurnOff => 'Switch gate off';

  @override
  String groupSubtitle(int count, int amps) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count channels',
      one: '1 channel',
      zero: 'no channels',
    );
    String _temp1 = intl.Intl.pluralLogic(
      amps,
      locale: localeName,
      other: '$amps amps',
      one: '1 amp',
      zero: 'no amp',
    );
    return 'Group · $_temp0 in $_temp1';
  }

  @override
  String pageConfirmedAt(String time) {
    return 'confirmed by the amp $time';
  }

  @override
  String get pageConfirmed => 'confirmed by the amp';

  @override
  String get pageSending => 'sending …';

  @override
  String get pageDeviating => 'values differ from the amp';

  @override
  String get pageShowOnly => 'only in the show';

  @override
  String get groupMenu => 'More for this group';

  @override
  String get groupRename => 'Rename …';

  @override
  String get groupRenameTitle => 'Rename group?';

  @override
  String get groupRenameConfirm => 'Rename';

  @override
  String get groupDeleteMenu => 'Delete group …';

  @override
  String get groupDeleteBodyEmpty => 'The group has no channels. Nothing changes on the amp.';

  @override
  String get groupDeleteUndo => 'Can be undone.';

  @override
  String get groupChannels => 'Channels';

  @override
  String get groupColChannel => 'Channel';

  @override
  String get groupColAmpOutput => 'Amp · output';

  @override
  String get groupColChannelAmp => 'Channel · amp';

  @override
  String get groupColState => 'State';

  @override
  String get groupColEq => 'Group EQ';

  @override
  String groupMemberBands(int count, String list) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Bands $list',
      one: 'Band $list',
    );
    return '$_temp0';
  }

  @override
  String get groupMemberExcluded => 'left out';

  @override
  String groupMemberConflict(int count, String list) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'bands $list in use',
      one: 'band $list in use',
    );
    return '$_temp0';
  }

  @override
  String groupMemberMenu(String name) {
    return 'More for $name';
  }

  @override
  String get groupMemberOpen => 'Open channel';

  @override
  String get groupMemberLeaveOut => 'Leave out of the group EQ';

  @override
  String get groupMemberRemoveMenu => 'Remove from group';

  @override
  String groupEqUses(int count, String list) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'bands $list',
      one: 'band $list',
    );
    return 'uses $_temp0 of every channel';
  }

  @override
  String get groupEqNoBands => 'uses no bands yet';

  @override
  String get groupEqChange => 'Change bands …';

  @override
  String get groupEqNote =>
      'Crossover and the other bands stay per channel. In the channels the group bands are marked square and dotted. Curve computed, not measured.';

  @override
  String listAnd(String a, String b) {
    return '$a and $b';
  }

  @override
  String get groupColLevel => 'Level';

  @override
  String get eventLogDone => 'Done';

  @override
  String get problemResendLimiterOff =>
      'Sending again switches the limiter off: the speaker is no longer protected by it.';

  @override
  String get evBlockIdentify => 'Identify';

  @override
  String get problemsSectionResolved => 'Recently solved';

  @override
  String get problemsSectionNow => 'Now';

  @override
  String problemToday(String time) {
    return 'today $time';
  }

  @override
  String get problemLoadLast => 'Load last';

  @override
  String get eventLogColEvent => 'Event';

  @override
  String evWriteDeviatingValues(String what, String sent, String amp) {
    return '$what: value differs (sent $sent, amp $amp)';
  }

  @override
  String problemSinceAgo(String time, int minutes) {
    return 'since $time ($minutes min ago)';
  }

  @override
  String get problemsHintTap => 'Choose: go to the spot';

  @override
  String get problemsHintClick => 'Click: go to the spot';

  @override
  String get evUnmuted => 'unmuted';

  @override
  String get problemChLoadLostTitle => 'Load lost';

  @override
  String get evDeviceDeviating => 'Values differ from what was sent';

  @override
  String get problemResendBypass =>
      'Sending again bypasses the filters: crossover and PEQ no longer act.';

  @override
  String get problemResendHpOff =>
      'Sending again switches the high-pass off: the speaker then also gets the lowest frequencies.';

  @override
  String problemChannelNamed(String channel, String name) {
    return '$channel “$name”';
  }

  @override
  String get eventLogAllAmps => 'All amps';

  @override
  String eventLogToday(String date) {
    return 'today, $date';
  }

  @override
  String get evMuted => 'muted';

  @override
  String get evDeviceOffline => 'Offline, no longer answering';

  @override
  String get problemChLoadLostCause =>
      'This output drove a speaker earlier in this session. Now the amp sees no load: a plug came loose, a cable broke or the speaker failed.';

  @override
  String get problemResendRaise =>
      'The amp has a lower value. Sending again raises the limiter: the speaker gets more voltage.';

  @override
  String problemsEmptyBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'All $count amps connected, all values confirmed.',
      one: 'The amp is connected, all values confirmed.',
      zero: 'No amps in the show yet.',
    );
    return '$_temp0';
  }

  @override
  String get problemToChannel => 'Go to channel';

  @override
  String problemsRecentCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count came and went',
      one: '1 came and went',
    );
    return '$_temp0';
  }

  @override
  String get problemsSectionRecent => 'Came and went';

  @override
  String get problemsRecentTrail => 'since you last looked';

  @override
  String evWith(String text, String value) {
    return '$text: $value';
  }

  @override
  String get problemSeen => 'Seen';

  @override
  String get problemSupportSummary => 'Code, IP, firmware';

  @override
  String get problemChannelTemp => 'Channel temperature';

  @override
  String get problemResendHold => 'Hold 2 s: send again';

  @override
  String get eventLogAll => 'All';

  @override
  String evChangedOnDevice(String what) {
    return '$what changed on the amp';
  }

  @override
  String problemBackOnline(String amp) {
    return '$amp back online';
  }

  @override
  String problemEnded(String title) {
    return '$title over';
  }

  @override
  String evValuesDiffer(String text, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count values differ',
      one: '1 value differs',
    );
    return '$text, $_temp0';
  }

  @override
  String get eventLogColAmp => 'Amp';

  @override
  String evAmpsFailed(String text, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count amps not confirmed',
      one: '1 amp not confirmed',
    );
    return '$text, $_temp0';
  }

  @override
  String evValues(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count values',
      one: '1 value',
    );
    return '$_temp0';
  }

  @override
  String get problemsHintsTrail => 'not counted';

  @override
  String problemFromTo(String from, String to) {
    return '$from to $to';
  }

  @override
  String get problemsSectionHints => 'Hints';

  @override
  String get problemChLoadLostAction => 'Check plug, cable and speaker on this output.';

  @override
  String get evBlockName => 'Name';

  @override
  String get eventLogColTime => 'Time';

  @override
  String evNamed(String text, String name) {
    return '$text: “$name”';
  }

  @override
  String get evDeviceError => 'Amp reports an error';

  @override
  String get syncColShow => 'In the show';

  @override
  String get syncColAmp => 'In the amp';

  @override
  String syncShowAll(int count) {
    return 'Show all $count differences';
  }

  @override
  String get syncShowLess => 'Show fewer';

  @override
  String get syncMatches => 'matches the show';

  @override
  String get syncNothingToDo => 'nothing to do';

  @override
  String get syncAssign => 'Assign another amp …';

  @override
  String get syncAssignShort => 'Assign …';

  @override
  String syncOtherDeviceNote(String amp) {
    return 'Another amp answers at this IP. The app sends it nothing. The show keeps its state for $amp.';
  }

  @override
  String syncNotFoundNote(String amp) {
    return 'No amp answers at this IP. The app sends nothing. The show keeps its state for $amp.';
  }

  @override
  String syncMismatchNote(String amp) {
    return 'Firmware or power of this amp do not fit the show. The app sends nothing. The show keeps its state for $amp.';
  }

  @override
  String get syncTakeNote => 'The show takes the amp\'s state. The sound does not change.';

  @override
  String syncDangerRaise(String channel) {
    return '$channel: the limiter rises. That can damage the speaker.';
  }

  @override
  String syncDangerLimiterOff(String channel) {
    return '$channel: the limiter is switched off and no longer protects the speaker.';
  }

  @override
  String syncDangerHpOff(String channel) {
    return '$channel: the high-pass is switched off. The speaker then gets even the lowest frequencies.';
  }

  @override
  String syncDangerBypass(String channel) {
    return '$channel: the filters are bypassed. Crossover and PEQ no longer work.';
  }

  @override
  String get syncSendInfo =>
      'Sending replaces all settings of the amp, FIR filters too. The sound may drop out for about 1 second.';

  @override
  String get syncLater => 'Later';

  @override
  String syncSummarySend(int count) {
    return '$count send';
  }

  @override
  String syncSummaryTake(int count) {
    return '$count from amp';
  }

  @override
  String syncApply(String summary) {
    return 'Apply ($summary)';
  }

  @override
  String syncApplyHold(String summary) {
    return 'Hold 2 s: apply ($summary)';
  }

  @override
  String get syncHoldNote => '“Later” leaves everything as it is. The bar at the top reminds you.';

  @override
  String get syncHoldNoteDanger => 'Red, because a limiter rises or a protection goes away.';

  @override
  String get syncDoneTitle => 'Done: show and amps match';

  @override
  String get syncDoneTitlePartial => 'Not everything arrived';

  @override
  String syncResultSent(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count values',
      one: '1 value',
    );
    return 'sent and checked on the amp · $_temp0';
  }

  @override
  String syncResultNotAll(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count values still differ',
      one: '1 value still differs',
    );
    return 'not everything arrived · $_temp0';
  }

  @override
  String get syncResultTaken => 'show took the amp\'s state';

  @override
  String get syncResultMatched => 'already matched';

  @override
  String get syncResultUnassigned => 'not assigned · show keeps its state';

  @override
  String get syncDone => 'Done';

  @override
  String syncAssignTitle(String amp) {
    return 'Assign $amp';
  }

  @override
  String syncAssignIntro(String amp) {
    return 'Which amp is $amp? The app then compares and asks which state counts. Nothing is sent.';
  }

  @override
  String get syncAssignHere => 'replacement at the same IP';

  @override
  String get syncAssignNone => 'No fitting amp is connected.';

  @override
  String get syncFirNone => 'no FIR';

  @override
  String get syncFirOther => 'other filter';

  @override
  String syncOtherValues(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count other values',
      one: '1 other value',
    );
    return '$_temp0';
  }

  @override
  String get syncChanged => 'different';

  @override
  String get syncOff => 'off';

  @override
  String confirmShowOnlyPrepared(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count changes',
      one: '1 change',
    );
    return 'Only in the show · $_temp0 on this page, not sent yet';
  }

  @override
  String ovPrepared(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count changes prepared',
      one: '1 change prepared',
    );
    return '$_temp0';
  }

  @override
  String get channelBarNotConnected => 'not connected';

  @override
  String get offlineAddHint => 'Adding amps only works when the amps are connected.';

  @override
  String get outShowSum => 'Show sum';

  @override
  String get outSumExplain =>
      'Sum = both outputs added electrically, with their whole paths (input filters, matrix, crossover, EQ, FIR, delay, polarity and level). Without speakers and room.';

  @override
  String get outSumExplainShort => 'added electrically, without speakers and room';

  @override
  String get outSumOnlyResponse => 'The sum is shown in the frequency response only.';

  @override
  String outPathFrom(String input) {
    return 'Path from input $input';
  }

  @override
  String outPathFromLoudest(String input, int count) {
    return 'Path from input $input (loudest of $count)';
  }

  @override
  String get outPathNoInput => 'No input routed: output alone';

  @override
  String legendWholePath(String channel) {
    return '$channel whole path';
  }

  @override
  String get legendSum => 'Sum';

  @override
  String legendGroupBands(String group) {
    return 'Bands of group $group';
  }

  @override
  String outMarkerPhase(String freq, String deg) {
    return 'Crossover $freq · difference $deg°';
  }

  @override
  String outMarkerDelay(String freq, String channel, String ms) {
    return 'Crossover $freq · $channel $ms ms later';
  }

  @override
  String outMarkerSame(String freq) {
    return 'Crossover $freq · same delay';
  }

  @override
  String outPhaseFootnote(String path) {
    return 'Phase incl. delay and polarity from the bar above. $path. Computed, not measured · 48 kHz';
  }

  @override
  String outDelayFootnote(String path) {
    return 'Delay incl. delay from the bar above, FIR latency compensated. $path. Computed, not measured · 48 kHz';
  }

  @override
  String get outPhaseRange => '±180°';

  @override
  String outDelayRange(String ms) {
    return '0 … $ms ms';
  }

  @override
  String get peqColGroup => 'Belongs to';

  @override
  String groupChip(String group) {
    return 'Group $group';
  }

  @override
  String eqGroupAskDetachNote(String channel) {
    return '“Only this channel” takes all group bands of $channel out of the group. They keep their values and then belong to this channel.';
  }

  @override
  String xoPresetLocked(String name) {
    return 'The crossover belongs to speaker preset “$name”. To change it, unlock above.';
  }

  @override
  String outViewSemantics(String view, String channel, String path) {
    return '$view of $channel, $path, computed';
  }

  @override
  String get outViewLabel => 'View';

  @override
  String firInfoLine(int taps, String ms) {
    return '$taps taps · $ms ms long · stored in the amp';
  }

  @override
  String get firTapsUnverified => 'How exactly the amp uses the taps is not yet checked on an amp.';

  @override
  String get legendFir => 'FIR';

  @override
  String get legendWholeChannelFir => 'whole channel (crossover, PEQ, FIR)';

  @override
  String firGraphSemantics(String channel, String name) {
    return 'FIR curve of $channel, $name, computed';
  }

  @override
  String firViewSemantics(String view, String channel) {
    return '$view of the FIR of $channel, computed';
  }

  @override
  String get firStatusMatches => 'Read back: matches the file';

  @override
  String get firStatusRead => 'Read from the amp';

  @override
  String firOffTitle(String channel) {
    return 'Switch off the FIR of $channel?';
  }

  @override
  String firOffWarn(String name) {
    return '“$name” is active right now. If the FIR contains protective filtering for the speaker, it is gone and the sound changes audibly.';
  }

  @override
  String get firOffHold => 'Hold 2 s: switch off';

  @override
  String get firRemoveHold => 'Hold 2 s: remove';

  @override
  String get firSceneNoteUnmanaged =>
      'The FIR is stored in the amp. The amp\'s scenes do not change it, and this show file does not take this amp\'s FIR along.';

  @override
  String get firMaxBoostLabel => 'Largest boost';

  @override
  String firMaxBoost(String db, String freq) {
    return '$db dB at $freq';
  }

  @override
  String get firNameLabel => 'Name in the amp';

  @override
  String get firNameHint => 'at most 32 characters';

  @override
  String get firBoostWarn =>
      'This FIR boosts by more than 6 dB. If the file is not meant for this speaker, that can overload it.';

  @override
  String get firBoostHold => 'Hold 2 s: load';

  @override
  String get problemChDeqActiveTitle => 'Dyn. EQ on';

  @override
  String get problemChDeqActiveCause =>
      'The dynamic EQ of this output is switched on. What it does to the signal is not checked on any amp.';

  @override
  String get problemChDeqActiveAction =>
      'If you do not need it, switch it off on the “Dyn. EQ” page of the output.';

  @override
  String get chainDeqOn => 'on · unchecked';

  @override
  String get deqSummaryOn => 'on · effect not checked';

  @override
  String get deqOnInAmp => 'switched on in the amp';

  @override
  String get deqOffInAmp => 'off (factory state)';

  @override
  String get deqWarn =>
      'What this block does to the signal is not checked on any amp. It can make the output quieter unnoticed.';

  @override
  String get deqTurnOff => 'Switch off';

  @override
  String get deqBandsLabel => 'Bands';

  @override
  String get deqCrossoversLabel => 'Crossover frequencies';

  @override
  String get deqCurveLabel => 'Curve per band';

  @override
  String get deqCurveUnknown => 'Meaning unknown';

  @override
  String get deqUnverifiedNote =>
      'The dyn. EQ is off from the factory. The amp stores these values, their effect is not yet checked on an amp.';

  @override
  String limiterSummary(String rms, String peak) {
    return 'RMS $rms Vrms · Peak $peak Vp';
  }

  @override
  String limiterSummaryOff(String name) {
    return '$name off';
  }

  @override
  String limiterGrActive(String value) {
    return '$value dB · limiting';
  }

  @override
  String limiterGrIdle(String value) {
    return '$value dB · not limiting';
  }

  @override
  String limiterPowerAt(String watts, String ohms) {
    return '≈ $watts W into $ohms Ω';
  }

  @override
  String limiterPeakFromRms(String rms) {
    return '= $rms Vrms × 1.41';
  }

  @override
  String limiterScaleMax(String value, String unit) {
    return 'max $value $unit';
  }

  @override
  String get limiterLimitMark => 'Speaker';

  @override
  String get limiterReleaseUnit => '× Attack';

  @override
  String limiterReleaseMs(String ms) {
    return '= $ms ms';
  }

  @override
  String limiterAutoSets(int attack, int release) {
    return 'sets Attack $attack ms and Release $release × Attack';
  }

  @override
  String get limiterInDsp => 'In the DSP';

  @override
  String get limiterNotAssigned => 'not confirmed';

  @override
  String limiterDeviation(String device, String sent) {
    return 'Amp holds $device, sent $sent';
  }

  @override
  String get limiterResend => 'Send again';

  @override
  String get limiterCalcTitle => 'Calculate from speaker data';

  @override
  String get limiterCalcFormula =>
      'U = √(P × R), Peak = U × 1.41 · changes nothing until you apply';

  @override
  String get limiterCalcPower => 'Power handling';

  @override
  String get limiterRatingContinuous => 'Continuous (AES)';

  @override
  String get limiterRatingProgram => 'Program';

  @override
  String get limiterRatingPeak => 'Peak';

  @override
  String get limiterCalcImpedance => 'Impedance';

  @override
  String get limiterCalcApply => 'Apply';

  @override
  String get limiterCalcNote =>
      'Apply sets both thresholds and the speaker limit (mark on the sliders). A speaker preset saves it too.';

  @override
  String get limiterCalcRatingNote =>
      'Program and peak power are converted to continuous power (÷ 2, ÷ 4), the usual data sheet convention.';

  @override
  String limiterCalcSemantics(String rms, String peak) {
    return 'Calculated: $rms Vrms, $peak Vp';
  }

  @override
  String limiterOffTitle(String limiter, String channel) {
    return 'Switch off the $limiter of $channel?';
  }

  @override
  String limiterRmsOffWarnPower(String rms, String watts, String ohms) {
    return 'Then only the peak limiter limits. Continuous power above $rms Vrms (≈ $watts W into $ohms Ω) reaches the speaker unchecked and can damage it.';
  }

  @override
  String limiterRmsOffWarn(String rms) {
    return 'Then only the peak limiter limits. Continuous power above $rms Vrms reaches the speaker unchecked and can damage it.';
  }

  @override
  String limiterPeakOffWarn(String peak) {
    return 'Then only the RMS limiter limits. Short peaks above $peak Vp reach the speaker unchecked and can damage it.';
  }

  @override
  String get limiterOffHold => 'Hold 2 s: switch off';

  @override
  String get limiterRaiseTitle => 'Raise above the speaker limit?';

  @override
  String limiterRaiseWhat(String channel, String what, String from, String to) {
    return '$channel · $what $from → $to';
  }

  @override
  String get limiterRmsThresholdName => 'RMS threshold';

  @override
  String get limiterPeakThresholdName => 'Peak threshold';

  @override
  String limiterRaiseWarnPower(
    String limit,
    String limitWatts,
    String ohms,
    String value,
    String watts,
    String percent,
  ) {
    return 'The limit from the speaker data is $limit ($limitWatts W into $ohms Ω). $value is about $watts W, roughly $percent % more than the speaker handles continuously.';
  }

  @override
  String limiterRaiseWarn(String limit, String value, String percent) {
    return 'The limit from the speaker data is $limit. $value is roughly $percent % more power than the speaker handles.';
  }

  @override
  String get limiterRaiseHold => 'Hold 2 s: raise';

  @override
  String limiterLimitSemantics(String value) {
    return 'Speaker limit $value';
  }

  @override
  String limiterCalcAboveMax(String rms, String peak) {
    return 'More than the amp can do: the thresholds are set to the amp maximum ($rms Vrms · $peak Vp).';
  }

  @override
  String get outputModeExplain =>
      'Low-Z for normal speakers (2–16 Ω), 70 V and 100 V only for distributed-line speakers with a transformer.';

  @override
  String get outputLoadHint =>
      'The limiter calculator suggests this value. What the amp does with it is not yet checked on an amp.';

  @override
  String get outputMeasured => 'Load measured';

  @override
  String outputMeasuredValue(String ohms) {
    return '≈ $ohms Ω';
  }

  @override
  String get outputMeasuredFits => 'in the usual range';

  @override
  String get outputMeasuredOff => 'far from the nominal impedance: wrong speaker or broken cable?';

  @override
  String get outputMeasuredNone => 'only with signal';

  @override
  String get outputCondition => 'Condition';

  @override
  String outputModeAskTitle(String channel, String mode) {
    return 'Set $channel to $mode?';
  }

  @override
  String outputModeWarnLine(String mode, String ohms) {
    return '$mode is only for distributed-line speakers with a transformer. The amp changes the gain of this output. On a normal speaker (here $ohms Ω) level and protection no longer fit.';
  }

  @override
  String outputModeWarnLineNoLoad(String mode) {
    return '$mode is only for distributed-line speakers with a transformer. The amp changes the gain of this output. On a normal speaker level and protection no longer fit.';
  }

  @override
  String get outputModeWarnLowZ =>
      'Low-Z is for normal speakers. The amp changes the gain of this output; on distributed-line speakers with a transformer level and protection no longer fit.';

  @override
  String get outputModeAlsoChanges => 'What else changes';

  @override
  String get outputModeHpChange => 'The amp sets the high-pass of this output to 100 Hz.';

  @override
  String get outputModeLimiterChange =>
      'The limiter thresholds stay in volts. Check them afterwards.';

  @override
  String get outputModeDropChange =>
      'While sending, the sound of all outputs can drop for about 1 second.';

  @override
  String outputModeHold(String mode) {
    return 'Hold 2 s: set to $mode';
  }

  @override
  String bridgeCardTitle(int a, int b) {
    return 'Bridge Out $a + $b';
  }

  @override
  String bridgeCardOff(String a, String b) {
    return 'Stereo · $a and $b separate';
  }

  @override
  String bridgeCardParallel(String a, String b) {
    return 'parallel · $a and $b carry the same signal';
  }

  @override
  String bridgeCardOn(String a, String b) {
    return 'bridged · $a and $b together';
  }

  @override
  String get bridgeCardNote =>
      'This is how the amp stores it; the meaning is derived and not yet checked on an amp. Switching works on the amp only.';

  @override
  String get fieldPrepared => 'prepared, not yet sent';

  @override
  String get limiterOfflineHint =>
      'Offline the app does not ask here. The questions (turning off, raising above the speaker limit) come when sending in the comparison.';

  @override
  String get outputOfflineHint =>
      'Offline the app does not ask here. The question about the output mode comes when sending in the comparison.';

  @override
  String syncDangerOutputMode(String channel) {
    return '$channel: the output mode changes. The amp changes the gain of this output; level and protection must fit the connected speakers.';
  }

  @override
  String get problemResendOutputMode =>
      'Send again changes the output mode: the amp changes the gain of this output.';

  @override
  String get liveSwitchOffline => 'Offline: the show changes, nothing is sent.';

  @override
  String liveInspectorBands(int count, String list) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Bands $list',
      one: 'Band $list',
      zero: 'no bands',
    );
    return '$_temp0';
  }

  @override
  String liveChannelCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count channels',
      one: '1 channel',
    );
    return '$_temp0';
  }

  @override
  String get liveSceneNoChange => 'unchanged';

  @override
  String liveInspectorBand(int slot) {
    return 'Band $slot';
  }

  @override
  String liveSceneChanges(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count changes',
      one: '1 change',
    );
    return '$_temp0';
  }

  @override
  String liveLimitingMember(String value) {
    return 'Limiter active · $value';
  }

  @override
  String liveMutedOf(int muted, int total) {
    return '$muted of $total muted';
  }

  @override
  String get liveNoActiveScene => 'no scene active';

  @override
  String liveAmpsOk(int ok, int total) {
    return '$ok of $total amps ok';
  }

  @override
  String get liveSceneLabel => 'Scene';

  @override
  String sceneDiffValues(int count, int amps) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count values',
      one: '1 value',
    );
    String _temp1 = intl.Intl.pluralLogic(
      amps,
      locale: localeName,
      other: '$amps amps',
      one: '1 amp',
    );
    return '$_temp0 in $_temp1 differ';
  }

  @override
  String liveSwitchHold(String name) {
    return 'Hold 2 s: recall “$name”';
  }

  @override
  String liveSceneSince(String time) {
    return 'since $time';
  }

  @override
  String get sceneDiffNone => 'same as now';

  @override
  String liveSwitchSkipped(int count, String names) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$names are offline and are skipped.',
      one: '$names is offline and is skipped.',
    );
    return '$_temp0';
  }

  @override
  String get liveSwitchTitle => 'Change scene';

  @override
  String liveGroupsSubtitle(int groups, int channels) {
    String _temp0 = intl.Intl.pluralLogic(
      groups,
      locale: localeName,
      other: '$groups groups',
      one: '1 group',
    );
    String _temp1 = intl.Intl.pluralLogic(
      channels,
      locale: localeName,
      other: '$channels channels',
      one: '1 channel',
    );
    return '$_temp0 · $_temp1';
  }

  @override
  String sceneDiffGroupLevels(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count group levels differ',
      one: '1 group level differs',
    );
    return '$_temp0';
  }

  @override
  String get liveGrLabel => 'GR';

  @override
  String sceneDiffGroups(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count groups differ',
      one: '1 group differs',
    );
    return '$_temp0';
  }

  @override
  String liveSwitchImport(String names) {
    return '$names: complete transfer because the memory slot does not match. Sound may drop out for about 1 second.';
  }

  @override
  String get liveFaderScale => 'Level dB';

  @override
  String get liveSwitchViaSlots => 'Recalled from the memory slots in the amps.';

  @override
  String get liveSceneSwitch => 'Change scene …';

  @override
  String sceneDangerLimiter(String place, String kind, String from, String to) {
    return '$place: the $kind rises from $from to $to. The speaker is then less protected.';
  }

  @override
  String get pvLevel => 'Level';

  @override
  String sceneDangerHighPass(String place) {
    return '$place: the high-pass goes. The speaker then also gets the lowest frequencies.';
  }

  @override
  String scenesSubtitle(int scenes, int amps) {
    String _temp0 = intl.Intl.pluralLogic(
      scenes,
      locale: localeName,
      other: '$scenes scenes',
      one: '1 scene',
      zero: 'no scenes',
    );
    String _temp1 = intl.Intl.pluralLogic(
      amps,
      locale: localeName,
      other: '$amps amps',
      one: '1 amp',
    );
    return '$_temp0 · $_temp1';
  }

  @override
  String get sceneRecallNothing => 'Nothing changes: the amps already have this state.';

  @override
  String get pvMute => 'Mute';

  @override
  String sceneResultRecalledChecked(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count amps',
      one: '1 amp',
      zero: 'no amp',
    );
    return '“$name” recalled and checked in $_temp0';
  }

  @override
  String get sceneColScene => 'Scene';

  @override
  String sceneAmpsMissing(int count, String names) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$names missing',
      one: '$names missing',
    );
    return '$_temp0';
  }

  @override
  String get sceneColSaved => 'Saved';

  @override
  String sceneRecallMore(int count) {
    return '+ $count more';
  }

  @override
  String get pvLowPass => 'Low-pass';

  @override
  String pvMatrix(int input) {
    return 'Matrix In $input';
  }

  @override
  String sceneDangerLimiterOff(String place, String kind) {
    return '$place: the $kind is switched off. The speaker is then no longer protected.';
  }

  @override
  String get pvInverted => 'inverted';

  @override
  String get sceneRecallGroups => 'Groups';

  @override
  String get sceneColSlot => 'Slot';

  @override
  String sceneDiffValuesShort(int count, int amps) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count values',
      one: '1 value',
    );
    String _temp1 = intl.Intl.pluralLogic(
      amps,
      locale: localeName,
      other: '$amps amps',
      one: '1 amp',
    );
    return '$_temp0 in $_temp1';
  }

  @override
  String get pvDelay => 'Delay';

  @override
  String sceneFreeSlots(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count memory slots free',
      one: '1 memory slot free',
      zero: 'No memory slot free',
    );
    return '$_temp0';
  }

  @override
  String get pvNormal => 'normal';

  @override
  String get sceneHoldRecall => 'Hold 2 s: recall';

  @override
  String get pvPeakLimiter => 'Peak limiter';

  @override
  String get sceneRecallValues => 'Single values';

  @override
  String sceneDiffGroupsShort(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count groups',
      one: '1 group',
    );
    return '$_temp0';
  }

  @override
  String sceneDiffGroupLevelsShort(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count group levels',
      one: '1 group level',
    );
    return '$_temp0';
  }

  @override
  String sceneChangesSinceRecall(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count changes since recall',
      one: '1 change since recall',
    );
    return '$_temp0';
  }

  @override
  String sceneRecallChanges(String what) {
    return 'Changes $what. Everything else stays as it is.';
  }

  @override
  String sceneRecallSkipped(int count, String names) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$names are offline and are skipped. They keep their state.',
      one: '$names is offline and is skipped. It keeps its state.',
    );
    return '$_temp0';
  }

  @override
  String get pvRmsLimiter => 'RMS limiter';

  @override
  String sceneInAmps(int count, int total) {
    return '$count of $total';
  }

  @override
  String pvPeq(int slot) {
    return 'PEQ $slot';
  }

  @override
  String sceneResultSkippedAmp(String name) {
    return '$name offline, skipped';
  }

  @override
  String get sceneColDiff => 'Difference to now';

  @override
  String get pvPolarity => 'Polarity';

  @override
  String get pvGate => 'Gate';

  @override
  String get sceneColAmps => 'In the amps';

  @override
  String get sceneDiffNoneShort => 'none';

  @override
  String get pvHighPass => 'High-pass';

  @override
  String get ampAddIpIntro => 'For amps the search does not find, e.g. in another network.';

  @override
  String get ampAddIpLabel => 'IP address';

  @override
  String get ampAddIpCheck => 'Check';

  @override
  String get ampAddIpChecking => 'Asking the amp …';

  @override
  String ampAddIpAnswers(String firmware, int inputs, int outputs) {
    return 'Answers · firmware $firmware · $inputs inputs and $outputs outputs';
  }

  @override
  String ampAddIpAnswersShort(String firmware) {
    return 'Answers · firmware $firmware';
  }

  @override
  String get ampAddIpNoAnswer => 'No answer. Check cable, network and address.';

  @override
  String get ampAddIpAnywayNote =>
      'You can add it anyway. The app connects as soon as the amp answers.';

  @override
  String get ampAddIpAnyway => 'Add anyway';

  @override
  String get ampAddIpInShow => 'This address is already in the show.';

  @override
  String get ampRemoveIntro => 'Nothing changes on the amp, it keeps playing. The show loses:';

  @override
  String ampRemoveChannels(int count) {
    return 'All $count inputs and $count outputs with their names and prepared values';
  }

  @override
  String ampRemoveGroupFirst(String group, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count channels',
      one: '1 channel',
    );
    return '$group loses $_temp0';
  }

  @override
  String ampRemoveGroupMore(String group, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count channels',
      one: '1 channel',
    );
    return '$group $_temp0';
  }

  @override
  String ampRemoveGroups(String list) {
    return 'Groups: $list';
  }

  @override
  String ampRemoveScenes(String amp) {
    return 'Scenes: $amp is then in no scene any more';
  }

  @override
  String ampRemoveUndo(String shortcut) {
    return 'Undo with $shortcut.';
  }

  @override
  String get settingsSubtitleComputer => 'apply to this computer';

  @override
  String get settingsSubtitleIpad => 'apply to this iPad';

  @override
  String get settingsGeneral => 'General';

  @override
  String languageSystemCurrent(String language) {
    return 'Follow system ($language)';
  }

  @override
  String get settingsKeepScreenOn => 'Keep the screen on while a show is open';

  @override
  String get settingsAmpNetwork => 'Network for the amps';

  @override
  String get settingsAmpNetworkAuto => 'Automatic (all)';

  @override
  String get settingsAmpNetworkAutoShort => 'Automatic';

  @override
  String settingsAmpNetworkFound(String list) {
    return 'Found: $list';
  }

  @override
  String get settingsAmpNetworkNone => 'No network connection found';

  @override
  String settingsAmpNetworkMissing(String name) {
    return '$name is not connected. Only manual IP addresses are asked.';
  }

  @override
  String settingsAmpNetworkNotConnected(String name) {
    return '$name (not connected)';
  }

  @override
  String get netKindWifi => 'Wi-Fi';

  @override
  String get netKindEthernet => 'Ethernet';

  @override
  String get settingsLockSection => 'Operating lock';

  @override
  String get settingsOperateAllowed => 'Allowed in Operate';

  @override
  String get settingsOperateAllowedHint =>
      'Everything else is view only in Operate. Switch with the lock at the top.';

  @override
  String get settingsOperateAllowedValue => 'Level · Mute · Recall scenes';

  @override
  String get settingsUnlock => 'Unlock';

  @override
  String get settingsUnlockHint => 'Applies to Operate and Locked';

  @override
  String get settingsUnlockValue => 'Hold 2 s';

  @override
  String get settingsSendSafety => 'Safety when sending';

  @override
  String get settingsFirMuteHint => 'Recommended. Prevents clicks during the transfer.';

  @override
  String get settingsShowUnconfirmedConfirm =>
      'These functions are not yet checked on an amp. They may behave differently there than shown here. They are marked with the violet ?.';

  @override
  String get settingsShowUnconfirmedOn => 'Show';

  @override
  String get settingsSpeakerPresets => 'Speaker presets';

  @override
  String get settingsLibrary => 'Library';

  @override
  String settingsLibraryCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count presets',
      one: '1 preset',
    );
    return '$_temp0';
  }

  @override
  String get settingsTransfer => 'Transfer';

  @override
  String get settingsExport => 'Export …';

  @override
  String get settingsImport => 'Import …';

  @override
  String get settingsExportEmpty => 'The library is empty';

  @override
  String settingsExported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count presets exported',
      one: '1 preset exported',
    );
    return '$_temp0';
  }

  @override
  String settingsImported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count presets imported',
      one: '1 preset imported',
      zero: 'No new presets',
    );
    return '$_temp0';
  }

  @override
  String settingsImportedKnown(int count) {
    return '$count already there';
  }

  @override
  String settingsImportedRenamed(int count) {
    return '$count under a new name because the name was taken';
  }

  @override
  String get settingsImportBadFile => 'This file is not a preset library.';

  @override
  String get settingsExportFailed => 'The file could not be saved.';

  @override
  String get settingsDiagnosticsFile => 'Diagnostic file';

  @override
  String get settingsDiagnosticsFileHint =>
      'For support. Contains the log and amp states, no shows.';

  @override
  String get settingsSave => 'Save …';

  @override
  String get settingsLog => 'Log';

  @override
  String get settingsCopy => 'Copy';

  @override
  String get settingsApp => 'App';

  @override
  String get settingsAbout => 'About the app';

  @override
  String settingsAboutValue(String version) {
    return 'Version $version · Licences';
  }

  @override
  String get presetLibraryManageTitle => 'Speaker presets';

  @override
  String get outputModeUnverified =>
      'Only Low-Z is proven. 70 V and 100 V are not yet checked on an amp.';

  @override
  String get outputMeasuredInfo =>
      'Estimated from voltage and current. Music and resonances move the value; only clear misfits turn orange.';

  @override
  String get peakLimiterUnchecked => 'Peak limiter not checked';

  @override
  String get groupRelativeInfo =>
      'Relative: the fader moves every channel by the same step, their differences stay.';

  @override
  String get keyCtrl => 'Ctrl';

  @override
  String get keyShift => 'Shift';

  @override
  String outputModeTooHigh(String volts) {
    return 'This amp delivers at most $volts Vrms, not enough for this line.';
  }

  @override
  String undoDangerTitle(String what) {
    return 'Undo $what?';
  }

  @override
  String redoDangerTitle(String what) {
    return 'Redo $what?';
  }

  @override
  String get undoDangerHold => 'Hold 2 s: undo';

  @override
  String get redoDangerHold => 'Hold 2 s: redo';

  @override
  String undoDangerFirOff(String channel) {
    return '$channel: the active FIR goes away, with any protection filtering in it.';
  }

  @override
  String get undoWhatRemoveAmp => 'Remove amp';

  @override
  String get undoWhatPaste => 'Paste channel settings';

  @override
  String get undoWhatDeleteGroup => 'Delete group';

  @override
  String get undoWhatRemoveChannel => 'Remove channel';

  @override
  String get eqReset => 'Reset PEQ';

  @override
  String eqResetDone(String channel) {
    return 'PEQ of $channel reset';
  }

  @override
  String get eqFileOpen => 'Open EQ from file …';

  @override
  String get eqFileSave => 'Save EQ as file …';

  @override
  String get eqFileSaved => 'EQ saved as file';

  @override
  String get eqFileBad => 'This file is not an EQ of this app.';

  @override
  String get eqAsFir => 'Use EQ as FIR …';

  @override
  String eqAsFirTitle(String channel) {
    return 'Use the EQ of $channel as FIR';
  }

  @override
  String get eqAsFirLinear => 'Linear phase';

  @override
  String get eqAsFirLikeEq => 'Like the EQ';

  @override
  String get eqAsFirPhaseTip =>
      'Linear phase: changes the level only and does not shift the phase, but plays 5.33 ms later. Like the EQ: same level and phase as the bands, without added delay.';

  @override
  String eqAsFirGraph(String channel) {
    return 'FIR made from the EQ of $channel, computed';
  }

  @override
  String eqAsFirGood(String db) {
    return 'Follows the EQ within $db dB (computed)';
  }

  @override
  String eqAsFirBad(String db, String freq) {
    return 'Up to $db dB off at $freq: 512 taps are not enough for bands this low or narrow. Better leave them in the EQ.';
  }

  @override
  String get eqAsFirNothingChosen => 'Choose at least one band.';

  @override
  String get eqAsFirNoBands => 'No band is on that could go into a FIR.';

  @override
  String get eqAsFirDoubled => 'The bands stay on in the EQ and then work twice.';

  @override
  String eqAsFirReplaces(String name) {
    return 'Replaces the loaded FIR “$name”.';
  }

  @override
  String get eqAsFirBandsOff => 'Switch these bands off in the EQ';

  @override
  String eqAsFirDelayOthers(String ms) {
    return 'Delay the other outputs of this amp by $ms ms';
  }

  @override
  String eqAsFirDelayTip(String ms) {
    return 'This output then plays $ms ms later. With the delay all outputs of the amp stay together. Outputs of other amps are not changed.';
  }

  @override
  String get eqAsFirSending => 'Sending …';

  @override
  String get eqAsFirDone => 'EQ loaded as FIR and confirmed';

  @override
  String get eqAsFirUnavailable => 'Not possible right now, nothing was sent';

  @override
  String get eqAsFirFailed => 'The amp did not confirm the FIR. The EQ is unchanged.';

  @override
  String get eqAsFirPartly =>
      'The FIR is loaded, but not every change was confirmed. Check the FIR and the EQ of this output.';

  @override
  String get firSaveFile => 'Save as file …';

  @override
  String get firSaved => 'FIR saved as file';

  @override
  String get undoWhatEqAsFir => 'EQ as FIR';

  @override
  String presetWithLevel(String db) {
    return 'Include the level ($db dB)';
  }

  @override
  String presetWithDelay(String ms) {
    return 'Include the delay ($ms ms)';
  }

  @override
  String presetWithPolarity(String state) {
    return 'Include the polarity ($state)';
  }

  @override
  String get presetStartValuesTip =>
      'Level, delay and polarity are starting values: applying the preset sends them, afterwards they stay free for the place.';

  @override
  String presetSumLevel(String db) {
    return 'Level $db dB';
  }

  @override
  String presetSumDelay(String ms) {
    return 'Delay $ms ms';
  }

  @override
  String presetLevelRises(String now, String next) {
    return 'The level rises from $now to $next dB.';
  }

  @override
  String get menuBarShow => 'Show';

  @override
  String get menuBarEdit => 'Edit';

  @override
  String get menuBarView => 'View';

  @override
  String get menuBarAmp => 'Amp';

  @override
  String get menuBarControl => 'Control';

  @override
  String get menuBarWindow => 'Window';

  @override
  String get menuBarHelp => 'Help';

  @override
  String get menuAboutApp => 'About Open DSP Controller';

  @override
  String get menuSettingsItem => 'Settings …';

  @override
  String get menuBarOpenShow => 'Open show …';

  @override
  String get menuBarSaveAs => 'Save as …';

  @override
  String get menuBarDifferences => 'Review differences …';

  @override
  String get menuBarQuit => 'Quit';

  @override
  String get menuBarUndo => 'Undo';

  @override
  String get menuBarRedo => 'Redo';

  @override
  String get menuBarCut => 'Cut';

  @override
  String get menuBarCopy => 'Copy';

  @override
  String get menuBarPaste => 'Paste';

  @override
  String get menuBarSelectAll => 'Select all';

  @override
  String get menuBarCopyChannel => 'Copy channel values';

  @override
  String get menuBarPasteChannel => 'Paste channel values …';

  @override
  String get menuBarSidebar => 'Sidebar';

  @override
  String get menuBarInspector => 'Inspector';

  @override
  String get menuBarLog => 'Log';

  @override
  String get menuBarProblems => 'Problems';

  @override
  String get menuBarFullScreen => 'Full screen';

  @override
  String get menuBarFindAmps => 'Find amps on the network …';

  @override
  String get menuBarAddIp => 'Add by IP address …';

  @override
  String get menuBarReadAgain => 'Read again from the amp';

  @override
  String get menuBarNetwork => 'Change network …';

  @override
  String get menuBarImportSd => 'Import .sd file …';

  @override
  String get menuBarExportSd => 'Export .sd file …';

  @override
  String get menuBarSlots => 'Memory slots in the amp …';

  @override
  String get menuBarAssign => 'Assign another amp …';

  @override
  String get menuBarMuteAll => 'Mute all …';

  @override
  String get menuBarRestoreMutes => 'Restore mutes …';

  @override
  String get menuBarRecall => 'Recall scene';

  @override
  String menuBarRecallItem(String name) {
    return '$name …';
  }

  @override
  String get menuBarUpdateScene => 'Update active scene …';

  @override
  String get menuBarNewScene => 'New scene …';

  @override
  String get menuBarLocked => 'Locked (view only)';

  @override
  String get menuBarDiagnostics => 'Save diagnostic file';

  @override
  String get menuBarLicences => 'Licences';

  @override
  String get showAllSaved => 'Everything is saved';

  @override
  String get restoreMutesTitle => 'Restore the mutes?';

  @override
  String get showVersionsMenu => 'Earlier versions …';

  @override
  String showVersionsTitle(String name) {
    return 'Earlier versions of $name';
  }

  @override
  String get showVersionsTip =>
      'The app keeps the previous version when it saves, at most every 10 minutes: the last 20, before that one per day for 30 days.';

  @override
  String get showVersionsNone => 'No earlier version yet.';

  @override
  String get showVersionsOffline =>
      'The show opens offline with this version. Nothing changes on the amps, and the current version is kept.';

  @override
  String get showVersionsOpen => 'Open this version';

  @override
  String get evShowRestored => 'Earlier version of the show opened';

  @override
  String get settingsShows => 'Shows';

  @override
  String get settingsAllShows => 'All shows';

  @override
  String get settingsAllShowsTip =>
      'All shows in one file, as a backup or for another computer. Import adds the shows that are not there yet and replaces none.';

  @override
  String settingsShowsExported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count shows exported',
      one: '1 show exported',
    );
    return '$_temp0';
  }

  @override
  String settingsShowsImported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count shows imported',
      one: '1 show imported',
      zero: 'No new shows',
    );
    return '$_temp0';
  }

  @override
  String settingsShowsUnreadable(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count shows could not be read',
      one: '1 show could not be read',
    );
    return '$_temp0';
  }

  @override
  String get settingsShowsBadFile => 'This is not a file with all shows.';

  @override
  String limiterReducingShort(String value) {
    return 'Limiter · $value';
  }

  @override
  String get eqLarge => 'Large curve';

  @override
  String get eqLargeTip =>
      'The curve fills the page. The list folds into one row; click again to bring it back.';

  @override
  String get eqDividerTip => 'Drag: height of the curve · double click: standard height';

  @override
  String get eqDividerSemantics => 'Height of the curve';

  @override
  String get eqPhaseOverlay => 'Overlay phase';

  @override
  String get eqPhaseOverlayOn => 'Phase overlaid';

  @override
  String get eqPhaseOverlayTip =>
      'Draws the phase of this curve over it, ±180° on the right. Without delay, polarity and FIR; the whole path is under Phase.';

  @override
  String get legendPhase => 'Phase (right axis)';

  @override
  String get xoPhase => 'Correct crossover phase …';

  @override
  String get xoPhaseTitle => 'Correct the phase of the crossover';

  @override
  String get xoPhaseTip =>
      'High-pass and low-pass shift the phase. A FIR on every way takes that shift back; slopes and level stay. The filters stay on in the EQ. After a change of the crossover, correct it again.';

  @override
  String get xoPhaseNoFilters => 'No output has a high-pass or low-pass switched on.';

  @override
  String xoPhaseOthers(int count) {
    return 'Other amps ($count outputs)';
  }

  @override
  String xoPhaseMorePairs(int count) {
    return 'Also $count more pairs.';
  }

  @override
  String get xoPhaseLatency => 'Latency';

  @override
  String xoPhaseShort(String ms) {
    return 'Short · $ms ms';
  }

  @override
  String xoPhaseLong(String ms) {
    return 'Long · $ms ms';
  }

  @override
  String get xoPhaseLatencyTip =>
      'Everything plays this much later. Short works from about 150 Hz, long from about 80 Hz (24 dB/oct). Steeper crossovers need higher frequencies.';

  @override
  String xoPhaseLeft(String deg) {
    return '±$deg° left';
  }

  @override
  String get xoPhaseNotChosen => 'not corrected';

  @override
  String get xoPhaseLocked => 'Preset locked';

  @override
  String xoPhaseGraphCaption(String channel) {
    return 'Crossover phase of $channel: corrected (line) and before (dashed), computed';
  }

  @override
  String get xoPhaseNothingChosen => 'Choose at least one filter.';

  @override
  String xoPhaseTooLow(String deg, String freq, String db) {
    return 'Up to $deg° left at $freq, level up to $db dB off: 512 taps are not enough for a filter this low or steep.';
  }

  @override
  String get xoPhaseTryLong => 'The long latency reaches lower.';

  @override
  String xoPhaseCancels(String low, String high, String freq, String db) {
    return '$low and $high then work against each other at $freq ($db dB). Correct both ways or check the polarity.';
  }

  @override
  String xoPhaseRises(String low, String high, String db, String freq) {
    return '$low and $high together get $db dB louder at $freq. Linkwitz-Riley adds up flat.';
  }

  @override
  String get xoPhaseInPhase => 'The ways are in phase at the crossover (computed)';

  @override
  String xoPhaseReplaces(String channel, String name) {
    return '$channel: replaces the loaded FIR “$name”.';
  }

  @override
  String xoPhaseDelayRange(String names) {
    return 'The delay does not fit any more: $names. Without “Keep the timing” it can be loaded.';
  }

  @override
  String xoPhaseUnreachable(String names, String ms) {
    return '$names: takes no changes now and then plays $ms ms early.';
  }

  @override
  String get xoPhaseTiming => 'Keep the timing between all outputs';

  @override
  String xoPhaseTimingCount(int count) {
    return 'Keep the timing between all outputs (adds delay to $count)';
  }

  @override
  String xoPhaseTimingTip(String ms) {
    return 'The FIRs play later. The other outputs of all amps in the show get as much delay, so the whole system plays $ms ms later and stays together.';
  }

  @override
  String get xoPhaseMute => 'Mute the corrected outputs during the transfer';

  @override
  String get xoPhaseDone => 'Phase correction loaded and confirmed';

  @override
  String get xoPhaseReverted => 'An amp did not confirm the change. Everything is back as it was.';

  @override
  String get xoPhaseInconsistent =>
      'Not every change was confirmed. Check FIR, delay and mute of the outputs.';

  @override
  String get undoWhatCrossoverPhase => 'Crossover phase';
}
