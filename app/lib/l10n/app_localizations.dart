import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_de.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale) : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate = _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[delegate, ...GlobalMaterialLocalizations.delegates];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('de'), Locale('en')];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'Open DSP Controller'**
  String get appTitle;

  /// No description provided for @navOverview.
  ///
  /// In en, this message translates to:
  /// **'Overview'**
  String get navOverview;

  /// No description provided for @navGroups.
  ///
  /// In en, this message translates to:
  /// **'Groups'**
  String get navGroups;

  /// No description provided for @navSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get navSettings;

  /// No description provided for @moreMenu.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get moreMenu;

  /// No description provided for @about.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get about;

  /// No description provided for @summaryNoDevices.
  ///
  /// In en, this message translates to:
  /// **'No amps'**
  String get summaryNoDevices;

  /// No description provided for @healthInSync.
  ///
  /// In en, this message translates to:
  /// **'confirmed'**
  String get healthInSync;

  /// No description provided for @healthSending.
  ///
  /// In en, this message translates to:
  /// **'sending'**
  String get healthSending;

  /// No description provided for @healthDeviating.
  ///
  /// In en, this message translates to:
  /// **'differs'**
  String get healthDeviating;

  /// No description provided for @healthError.
  ///
  /// In en, this message translates to:
  /// **'error'**
  String get healthError;

  /// No description provided for @healthLocked.
  ///
  /// In en, this message translates to:
  /// **'locked'**
  String get healthLocked;

  /// No description provided for @healthTelemetryStale.
  ///
  /// In en, this message translates to:
  /// **'live values not current'**
  String get healthTelemetryStale;

  /// No description provided for @healthOffline.
  ///
  /// In en, this message translates to:
  /// **'offline'**
  String get healthOffline;

  /// No description provided for @healthConnecting.
  ///
  /// In en, this message translates to:
  /// **'connecting…'**
  String get healthConnecting;

  /// No description provided for @healthNoAnswer.
  ///
  /// In en, this message translates to:
  /// **'no answer'**
  String get healthNoAnswer;

  /// No description provided for @healthUnsupported.
  ///
  /// In en, this message translates to:
  /// **'not supported'**
  String get healthUnsupported;

  /// No description provided for @paramUnknown.
  ///
  /// In en, this message translates to:
  /// **'not read yet'**
  String get paramUnknown;

  /// No description provided for @paramConfirmed.
  ///
  /// In en, this message translates to:
  /// **'confirmed'**
  String get paramConfirmed;

  /// No description provided for @paramSending.
  ///
  /// In en, this message translates to:
  /// **'sending'**
  String get paramSending;

  /// No description provided for @paramDeviating.
  ///
  /// In en, this message translates to:
  /// **'differs'**
  String get paramDeviating;

  /// No description provided for @paramUnverified.
  ///
  /// In en, this message translates to:
  /// **'not checked'**
  String get paramUnverified;

  /// No description provided for @paramChangedOnDevice.
  ///
  /// In en, this message translates to:
  /// **'changed on the amp'**
  String get paramChangedOnDevice;

  /// No description provided for @unconfirmedFunction.
  ///
  /// In en, this message translates to:
  /// **'Not yet checked on an amp'**
  String get unconfirmedFunction;

  /// No description provided for @condActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get condActive;

  /// No description provided for @condStandby.
  ///
  /// In en, this message translates to:
  /// **'Standby'**
  String get condStandby;

  /// No description provided for @condFault.
  ///
  /// In en, this message translates to:
  /// **'Fault'**
  String get condFault;

  /// No description provided for @condOpenLoad.
  ///
  /// In en, this message translates to:
  /// **'No load'**
  String get condOpenLoad;

  /// No description provided for @condWarning.
  ///
  /// In en, this message translates to:
  /// **'Warning'**
  String get condWarning;

  /// No description provided for @condShortCircuit.
  ///
  /// In en, this message translates to:
  /// **'Short / overload'**
  String get condShortCircuit;

  /// No description provided for @condOverload.
  ///
  /// In en, this message translates to:
  /// **'Overload'**
  String get condOverload;

  /// No description provided for @condClip.
  ///
  /// In en, this message translates to:
  /// **'Clip'**
  String get condClip;

  /// No description provided for @condDcProtect.
  ///
  /// In en, this message translates to:
  /// **'DC protect'**
  String get condDcProtect;

  /// No description provided for @condPowerError.
  ///
  /// In en, this message translates to:
  /// **'Power error'**
  String get condPowerError;

  /// No description provided for @condIdle.
  ///
  /// In en, this message translates to:
  /// **'Ready'**
  String get condIdle;

  /// No description provided for @condOverTemperature.
  ///
  /// In en, this message translates to:
  /// **'Over temperature'**
  String get condOverTemperature;

  /// No description provided for @condLimiting.
  ///
  /// In en, this message translates to:
  /// **'Limiting'**
  String get condLimiting;

  /// No description provided for @condSleep.
  ///
  /// In en, this message translates to:
  /// **'Sleep'**
  String get condSleep;

  /// No description provided for @condUnknown.
  ///
  /// In en, this message translates to:
  /// **'Status {code}'**
  String condUnknown(int code);

  /// No description provided for @channelOut.
  ///
  /// In en, this message translates to:
  /// **'Out {number}'**
  String channelOut(int number);

  /// No description provided for @platformOlder.
  ///
  /// In en, this message translates to:
  /// **'Firmware 1.18'**
  String get platformOlder;

  /// No description provided for @platformNewer.
  ///
  /// In en, this message translates to:
  /// **'Firmware 1.19'**
  String get platformNewer;

  /// No description provided for @platformUnknown.
  ///
  /// In en, this message translates to:
  /// **'Firmware unknown'**
  String get platformUnknown;

  /// No description provided for @emptyLiveTitle.
  ///
  /// In en, this message translates to:
  /// **'No amps yet'**
  String get emptyLiveTitle;

  /// No description provided for @emptyLiveBody.
  ///
  /// In en, this message translates to:
  /// **'Search the network or add an amp by its IP address. When adding, the app only reads; it sends nothing.'**
  String get emptyLiveBody;

  /// No description provided for @emptyLiveTryDemo.
  ///
  /// In en, this message translates to:
  /// **'No amp at hand? Try the demo'**
  String get emptyLiveTryDemo;

  /// No description provided for @manualIpLabel.
  ///
  /// In en, this message translates to:
  /// **'Manual IP'**
  String get manualIpLabel;

  /// No description provided for @manualIpHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. 192.168.1.20 or 127.0.0.2'**
  String get manualIpHint;

  /// No description provided for @addHost.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get addHost;

  /// No description provided for @invalidIp.
  ///
  /// In en, this message translates to:
  /// **'Not a valid IPv4 address'**
  String get invalidIp;

  /// No description provided for @removeHost.
  ///
  /// In en, this message translates to:
  /// **'Remove {host}'**
  String removeHost(String host);

  /// No description provided for @transportFailed.
  ///
  /// In en, this message translates to:
  /// **'The network could not be opened: {detail}'**
  String transportFailed(String detail);

  /// No description provided for @demoScenario.
  ///
  /// In en, this message translates to:
  /// **'Scenario'**
  String get demoScenario;

  /// No description provided for @scenarioNormal.
  ///
  /// In en, this message translates to:
  /// **'Normal'**
  String get scenarioNormal;

  /// No description provided for @scenarioDeviating.
  ///
  /// In en, this message translates to:
  /// **'Deviating values'**
  String get scenarioDeviating;

  /// No description provided for @scenarioUnverifiedPeak.
  ///
  /// In en, this message translates to:
  /// **'Peak limiter not checked'**
  String get scenarioUnverifiedPeak;

  /// No description provided for @scenarioForeignLock.
  ///
  /// In en, this message translates to:
  /// **'Other software is transferring'**
  String get scenarioForeignLock;

  /// No description provided for @scenarioTelemetryStale.
  ///
  /// In en, this message translates to:
  /// **'Live values not current'**
  String get scenarioTelemetryStale;

  /// No description provided for @scenarioOffline.
  ///
  /// In en, this message translates to:
  /// **'Offline'**
  String get scenarioOffline;

  /// No description provided for @scenarioChannelStatus.
  ///
  /// In en, this message translates to:
  /// **'Out 2: {status}'**
  String scenarioChannelStatus(String status);

  /// No description provided for @meterSemantics.
  ///
  /// In en, this message translates to:
  /// **'{channel} signal'**
  String meterSemantics(String channel);

  /// No description provided for @settingsLanguage.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get settingsLanguage;

  /// No description provided for @languageEnglish.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get languageEnglish;

  /// No description provided for @languageGerman.
  ///
  /// In en, this message translates to:
  /// **'Deutsch'**
  String get languageGerman;

  /// No description provided for @settingsTheme.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get settingsTheme;

  /// No description provided for @themeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get themeDark;

  /// No description provided for @themeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get themeLight;

  /// No description provided for @themeSystem.
  ///
  /// In en, this message translates to:
  /// **'Follow system'**
  String get themeSystem;

  /// No description provided for @settingsNetwork.
  ///
  /// In en, this message translates to:
  /// **'Network'**
  String get settingsNetwork;

  /// No description provided for @settingsShowUnconfirmed.
  ///
  /// In en, this message translates to:
  /// **'Show functions not yet checked on an amp'**
  String get settingsShowUnconfirmed;

  /// No description provided for @settingsShowUnconfirmedHint.
  ///
  /// In en, this message translates to:
  /// **'For example the dynamic EQ editor. Default: off'**
  String get settingsShowUnconfirmedHint;

  /// No description provided for @settingsFirMute.
  ///
  /// In en, this message translates to:
  /// **'Mute channel during FIR load'**
  String get settingsFirMute;

  /// No description provided for @settingsDiagnostics.
  ///
  /// In en, this message translates to:
  /// **'Diagnostics'**
  String get settingsDiagnostics;

  /// No description provided for @logCopied.
  ///
  /// In en, this message translates to:
  /// **'Log copied'**
  String get logCopied;

  /// No description provided for @aboutDescription.
  ///
  /// In en, this message translates to:
  /// **'Controller for 4-channel DSP amps.'**
  String get aboutDescription;

  /// No description provided for @aboutVersion.
  ///
  /// In en, this message translates to:
  /// **'Version {version} (build {build})'**
  String aboutVersion(String version, String build);

  /// No description provided for @aboutPreRelease.
  ///
  /// In en, this message translates to:
  /// **'Pre-release'**
  String get aboutPreRelease;

  /// No description provided for @aboutCopyright.
  ///
  /// In en, this message translates to:
  /// **'© {year} {holder}. All rights reserved.'**
  String aboutCopyright(String year, String holder);

  /// No description provided for @aboutLicences.
  ///
  /// In en, this message translates to:
  /// **'Licences'**
  String get aboutLicences;

  /// No description provided for @eventLogTitle.
  ///
  /// In en, this message translates to:
  /// **'Log'**
  String get eventLogTitle;

  /// No description provided for @eventLogEmpty.
  ///
  /// In en, this message translates to:
  /// **'No events'**
  String get eventLogEmpty;

  /// No description provided for @eventLogOnlyProblems.
  ///
  /// In en, this message translates to:
  /// **'Only problems'**
  String get eventLogOnlyProblems;

  /// No description provided for @eventLogClear.
  ///
  /// In en, this message translates to:
  /// **'Clear view'**
  String get eventLogClear;

  /// No description provided for @eventLogShow.
  ///
  /// In en, this message translates to:
  /// **'Open log'**
  String get eventLogShow;

  /// No description provided for @eventLogHide.
  ///
  /// In en, this message translates to:
  /// **'Close log'**
  String get eventLogHide;

  /// No description provided for @evModeLive.
  ///
  /// In en, this message translates to:
  /// **'Live mode started'**
  String get evModeLive;

  /// No description provided for @evModeDemo.
  ///
  /// In en, this message translates to:
  /// **'Demo mode started'**
  String get evModeDemo;

  /// No description provided for @evHostAdded.
  ///
  /// In en, this message translates to:
  /// **'Manual IP added'**
  String get evHostAdded;

  /// No description provided for @evHostRemoved.
  ///
  /// In en, this message translates to:
  /// **'Manual IP removed'**
  String get evHostRemoved;

  /// No description provided for @evTransportFailed.
  ///
  /// In en, this message translates to:
  /// **'Network could not be opened'**
  String get evTransportFailed;

  /// No description provided for @evDeviceOnline.
  ///
  /// In en, this message translates to:
  /// **'Back online, state read again'**
  String get evDeviceOnline;

  /// No description provided for @evDeviceUnsupported.
  ///
  /// In en, this message translates to:
  /// **'Firmware not supported, nothing is sent'**
  String get evDeviceUnsupported;

  /// No description provided for @evUiLocked.
  ///
  /// In en, this message translates to:
  /// **'Operating lock: Locked (view only)'**
  String get evUiLocked;

  /// No description provided for @evUiUnlocked.
  ///
  /// In en, this message translates to:
  /// **'Operating lock: Edit'**
  String get evUiUnlocked;

  /// No description provided for @severityInfo.
  ///
  /// In en, this message translates to:
  /// **'Info'**
  String get severityInfo;

  /// No description provided for @severityWarning.
  ///
  /// In en, this message translates to:
  /// **'Warning'**
  String get severityWarning;

  /// No description provided for @severityError.
  ///
  /// In en, this message translates to:
  /// **'Error'**
  String get severityError;

  /// No description provided for @discoveryTitle.
  ///
  /// In en, this message translates to:
  /// **'Amps on the network'**
  String get discoveryTitle;

  /// No description provided for @discoveryToggle.
  ///
  /// In en, this message translates to:
  /// **'Find amps'**
  String get discoveryToggle;

  /// No description provided for @discoveryScan.
  ///
  /// In en, this message translates to:
  /// **'Scan now'**
  String get discoveryScan;

  /// No description provided for @discoveryClose.
  ///
  /// In en, this message translates to:
  /// **'Close list'**
  String get discoveryClose;

  /// No description provided for @discoveryRefreshing.
  ///
  /// In en, this message translates to:
  /// **'Refreshes every 4 s while open'**
  String get discoveryRefreshing;

  /// No description provided for @discoverySearching.
  ///
  /// In en, this message translates to:
  /// **'Searching…'**
  String get discoverySearching;

  /// No description provided for @discoveryEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No amp answered'**
  String get discoveryEmptyTitle;

  /// No description provided for @discoveryEmptySubnet.
  ///
  /// In en, this message translates to:
  /// **'Computer and amps in the same subnet (for example 192.168.1.x)'**
  String get discoveryEmptySubnet;

  /// No description provided for @discoveryEmptyFirewall.
  ///
  /// In en, this message translates to:
  /// **'Firewall lets UDP through; on macOS and iPad this app may use the local network'**
  String get discoveryEmptyFirewall;

  /// No description provided for @discoveryEmptyCable.
  ///
  /// In en, this message translates to:
  /// **'Network cable and switch connected, amp switched on'**
  String get discoveryEmptyCable;

  /// No description provided for @discoveryEmptyManual.
  ///
  /// In en, this message translates to:
  /// **'Or add the amp by its IP address below'**
  String get discoveryEmptyManual;

  /// No description provided for @discoveryNoMac.
  ///
  /// In en, this message translates to:
  /// **'no MAC'**
  String get discoveryNoMac;

  /// No description provided for @discoveryIpStatic.
  ///
  /// In en, this message translates to:
  /// **'static IP'**
  String get discoveryIpStatic;

  /// No description provided for @discoveryIpDhcp.
  ///
  /// In en, this message translates to:
  /// **'DHCP'**
  String get discoveryIpDhcp;

  /// No description provided for @discoveryIpProblem.
  ///
  /// In en, this message translates to:
  /// **'Check IP configuration'**
  String get discoveryIpProblem;

  /// No description provided for @discoveryIpProblemHint.
  ///
  /// In en, this message translates to:
  /// **'The amp reports a problem with its IP address (for example a link-local address or another subnet). The app still tries to open it; an amp with firmware 1.19 can get a new setup with “Set up network”.'**
  String get discoveryIpProblemHint;

  /// No description provided for @discoveryLastSeen.
  ///
  /// In en, this message translates to:
  /// **'seen {seconds} s ago'**
  String discoveryLastSeen(int seconds);

  /// No description provided for @discoveryNotSeenSince.
  ///
  /// In en, this message translates to:
  /// **'not seen since {time}'**
  String discoveryNotSeenSince(String time);

  /// No description provided for @discoveryIpChanged.
  ///
  /// In en, this message translates to:
  /// **'same amp as {host} (IP changed)'**
  String discoveryIpChanged(String host);

  /// No description provided for @discoveryOpen.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get discoveryOpen;

  /// No description provided for @discoveryOpened.
  ///
  /// In en, this message translates to:
  /// **'Opened'**
  String get discoveryOpened;

  /// No description provided for @discNormal.
  ///
  /// In en, this message translates to:
  /// **'Normal'**
  String get discNormal;

  /// No description provided for @discUnknown.
  ///
  /// In en, this message translates to:
  /// **'Status ?'**
  String get discUnknown;

  /// No description provided for @emptyLiveSearch.
  ///
  /// In en, this message translates to:
  /// **'Search the network'**
  String get emptyLiveSearch;

  /// No description provided for @muteAllHold.
  ///
  /// In en, this message translates to:
  /// **'Hold 1 s to mute all outputs'**
  String get muteAllHold;

  /// No description provided for @unmuteAllHold.
  ///
  /// In en, this message translates to:
  /// **'Hold 2 s: all loud again'**
  String get unmuteAllHold;

  /// No description provided for @unmuteAllResult.
  ///
  /// In en, this message translates to:
  /// **'Unmute all: {ok}/{total} amps confirmed'**
  String unmuteAllResult(int ok, int total);

  /// No description provided for @muteAllFailed.
  ///
  /// In en, this message translates to:
  /// **'Not confirmed: {names}'**
  String muteAllFailed(String names);

  /// No description provided for @muteAllNone.
  ///
  /// In en, this message translates to:
  /// **'No amp is online'**
  String get muteAllNone;

  /// No description provided for @colSignal.
  ///
  /// In en, this message translates to:
  /// **'Signal'**
  String get colSignal;

  /// No description provided for @colGr.
  ///
  /// In en, this message translates to:
  /// **'GR'**
  String get colGr;

  /// No description provided for @colVpk.
  ///
  /// In en, this message translates to:
  /// **'Vp'**
  String get colVpk;

  /// No description provided for @colAmps.
  ///
  /// In en, this message translates to:
  /// **'A'**
  String get colAmps;

  /// No description provided for @colTemp.
  ///
  /// In en, this message translates to:
  /// **'°C'**
  String get colTemp;

  /// No description provided for @colMute.
  ///
  /// In en, this message translates to:
  /// **'M'**
  String get colMute;

  /// No description provided for @loadEstimateHint.
  ///
  /// In en, this message translates to:
  /// **'Load estimated from voltage and current, only above 0.1 A. Not yet checked on an amp.'**
  String get loadEstimateHint;

  /// No description provided for @tempUnitHint.
  ///
  /// In en, this message translates to:
  /// **'Unit not yet checked on an amp'**
  String get tempUnitHint;

  /// No description provided for @volumeLabel.
  ///
  /// In en, this message translates to:
  /// **'{channel} volume'**
  String volumeLabel(String channel);

  /// No description provided for @muteSemantics.
  ///
  /// In en, this message translates to:
  /// **'{channel} mute, {value}, {state}'**
  String muteSemantics(String channel, String value, String state);

  /// No description provided for @valueOn.
  ///
  /// In en, this message translates to:
  /// **'on'**
  String get valueOn;

  /// No description provided for @valueOff.
  ///
  /// In en, this message translates to:
  /// **'off'**
  String get valueOff;

  /// No description provided for @standby.
  ///
  /// In en, this message translates to:
  /// **'Standby'**
  String get standby;

  /// No description provided for @standbySemantics.
  ///
  /// In en, this message translates to:
  /// **'{amp} standby, {value}, {state}'**
  String standbySemantics(String amp, String value, String state);

  /// No description provided for @standbyConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Put {amp} in standby?'**
  String standbyConfirmTitle(String amp);

  /// No description provided for @standbyConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'Outputs of this amp carry signal right now. Standby silences all four outputs.'**
  String get standbyConfirmBody;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @offlineSince.
  ///
  /// In en, this message translates to:
  /// **'offline since {time}'**
  String offlineSince(String time);

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @evWriteConfirmed.
  ///
  /// In en, this message translates to:
  /// **'{what} confirmed by the amp'**
  String evWriteConfirmed(String what);

  /// No description provided for @evWriteDeviating.
  ///
  /// In en, this message translates to:
  /// **'{what}: value differs'**
  String evWriteDeviating(String what);

  /// No description provided for @evWriteFailed.
  ///
  /// In en, this message translates to:
  /// **'{what}: not confirmed'**
  String evWriteFailed(String what);

  /// No description provided for @evMuteAll.
  ///
  /// In en, this message translates to:
  /// **'All outputs muted'**
  String get evMuteAll;

  /// No description provided for @evUnmuteAll.
  ///
  /// In en, this message translates to:
  /// **'All outputs unmuted'**
  String get evUnmuteAll;

  /// No description provided for @channelIn.
  ///
  /// In en, this message translates to:
  /// **'In {number}'**
  String channelIn(int number);

  /// No description provided for @openChannel.
  ///
  /// In en, this message translates to:
  /// **'Open {channel}'**
  String openChannel(String channel);

  /// No description provided for @openWorkspace.
  ///
  /// In en, this message translates to:
  /// **'Open amp page'**
  String get openWorkspace;

  /// No description provided for @workspaceBack.
  ///
  /// In en, this message translates to:
  /// **'Overview'**
  String get workspaceBack;

  /// No description provided for @workspaceUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This amp is no longer open.'**
  String get workspaceUnavailable;

  /// No description provided for @fieldName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get fieldName;

  /// No description provided for @fieldLevel.
  ///
  /// In en, this message translates to:
  /// **'Level'**
  String get fieldLevel;

  /// No description provided for @fieldMute.
  ///
  /// In en, this message translates to:
  /// **'Mute'**
  String get fieldMute;

  /// No description provided for @fieldDelay.
  ///
  /// In en, this message translates to:
  /// **'Delay'**
  String get fieldDelay;

  /// No description provided for @fieldPolarity.
  ///
  /// In en, this message translates to:
  /// **'Polarity'**
  String get fieldPolarity;

  /// No description provided for @polarityNormal.
  ///
  /// In en, this message translates to:
  /// **'Normal'**
  String get polarityNormal;

  /// No description provided for @polarityInverted.
  ///
  /// In en, this message translates to:
  /// **'Inverted'**
  String get polarityInverted;

  /// No description provided for @channelField.
  ///
  /// In en, this message translates to:
  /// **'{channel} {field}'**
  String channelField(String channel, String field);

  /// No description provided for @delayMetres.
  ///
  /// In en, this message translates to:
  /// **'≈ {metres} m at 343 m/s'**
  String delayMetres(String metres);

  /// No description provided for @toggleSemantics.
  ///
  /// In en, this message translates to:
  /// **'{label}, {value}, {state}'**
  String toggleSemantics(String label, String value, String state);

  /// No description provided for @nameDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Rename {channel}'**
  String nameDialogTitle(String channel);

  /// No description provided for @nameDialogHint.
  ///
  /// In en, this message translates to:
  /// **'Up to {max} characters: letters, digits, spaces and punctuation without accents (ASCII).'**
  String nameDialogHint(int max);

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @sourceLabel.
  ///
  /// In en, this message translates to:
  /// **'Source'**
  String get sourceLabel;

  /// No description provided for @sourceAnalog.
  ///
  /// In en, this message translates to:
  /// **'Analog'**
  String get sourceAnalog;

  /// No description provided for @sourceNetwork.
  ///
  /// In en, this message translates to:
  /// **'Dante'**
  String get sourceNetwork;

  /// No description provided for @sourceAes.
  ///
  /// In en, this message translates to:
  /// **'AES'**
  String get sourceAes;

  /// No description provided for @sourceUnknown.
  ///
  /// In en, this message translates to:
  /// **'Source {code}'**
  String sourceUnknown(int code);

  /// No description provided for @sourceNotOffered.
  ///
  /// In en, this message translates to:
  /// **'{source} (not offered by this amp)'**
  String sourceNotOffered(String source);

  /// No description provided for @priorityFirst.
  ///
  /// In en, this message translates to:
  /// **'1st source'**
  String get priorityFirst;

  /// No description provided for @prioritySecond.
  ///
  /// In en, this message translates to:
  /// **'2nd source'**
  String get prioritySecond;

  /// No description provided for @priorityBackup.
  ///
  /// In en, this message translates to:
  /// **'Backup'**
  String get priorityBackup;

  /// No description provided for @priorityThreshold.
  ///
  /// In en, this message translates to:
  /// **'Threshold'**
  String get priorityThreshold;

  /// No description provided for @priorityBackupHint.
  ///
  /// In en, this message translates to:
  /// **'On/off as the amp stores it. What it changes on signal loss is not yet checked on an amp.'**
  String get priorityBackupHint;

  /// No description provided for @priorityFlow.
  ///
  /// In en, this message translates to:
  /// **'{first} → {second}'**
  String priorityFlow(String first, String second);

  /// No description provided for @priorityThresholdHint.
  ///
  /// In en, this message translates to:
  /// **'Unit dB assumed, not yet checked on an amp.'**
  String get priorityThresholdHint;

  /// No description provided for @gainMatchTitle.
  ///
  /// In en, this message translates to:
  /// **'Source matching'**
  String get gainMatchTitle;

  /// No description provided for @gainMatchSemantics.
  ///
  /// In en, this message translates to:
  /// **'{source} {field}'**
  String gainMatchSemantics(String source, String field);

  /// No description provided for @matrixHint.
  ///
  /// In en, this message translates to:
  /// **'Select a cell to adjust it. A double click or long press switches the route on or off.'**
  String get matrixHint;

  /// No description provided for @matrixCellSemantics.
  ///
  /// In en, this message translates to:
  /// **'{input} to {output}, {value}, {muted}, {state}'**
  String matrixCellSemantics(String input, String output, String value, String muted, String state);

  /// No description provided for @matrixCellTitle.
  ///
  /// In en, this message translates to:
  /// **'{input} → {output}'**
  String matrixCellTitle(String input, String output);

  /// No description provided for @navLivePage.
  ///
  /// In en, this message translates to:
  /// **'Live page'**
  String get navLivePage;

  /// No description provided for @navScenes.
  ///
  /// In en, this message translates to:
  /// **'Scenes'**
  String get navScenes;

  /// No description provided for @sidebarAmps.
  ///
  /// In en, this message translates to:
  /// **'Amps'**
  String get sidebarAmps;

  /// No description provided for @sidebarNoAmps.
  ///
  /// In en, this message translates to:
  /// **'No amp in this show yet'**
  String get sidebarNoAmps;

  /// No description provided for @sidebarNoGroups.
  ///
  /// In en, this message translates to:
  /// **'No groups yet'**
  String get sidebarNoGroups;

  /// No description provided for @sidebarOpen.
  ///
  /// In en, this message translates to:
  /// **'Show sidebar'**
  String get sidebarOpen;

  /// No description provided for @ampsInShow.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No amps} =1{1 amp} other{{count} amps}}'**
  String ampsInShow(int count);

  /// No description provided for @connectionDemo.
  ///
  /// In en, this message translates to:
  /// **'Demo show'**
  String get connectionDemo;

  /// No description provided for @menuOpenDemo.
  ///
  /// In en, this message translates to:
  /// **'Open demo show'**
  String get menuOpenDemo;

  /// No description provided for @menuLeaveDemo.
  ///
  /// In en, this message translates to:
  /// **'Leave demo show'**
  String get menuLeaveDemo;

  /// No description provided for @inspectorToggle.
  ///
  /// In en, this message translates to:
  /// **'Show or hide the inspector'**
  String get inspectorToggle;

  /// No description provided for @inspectorEmpty.
  ///
  /// In en, this message translates to:
  /// **'Select a channel to see its details here.'**
  String get inspectorEmpty;

  /// No description provided for @signalFlow.
  ///
  /// In en, this message translates to:
  /// **'Signal flow'**
  String get signalFlow;

  /// No description provided for @liveValues.
  ///
  /// In en, this message translates to:
  /// **'Live values'**
  String get liveValues;

  /// No description provided for @faderSemantics.
  ///
  /// In en, this message translates to:
  /// **'{channel} level fader'**
  String faderSemantics(String channel);

  /// No description provided for @muteAllShort.
  ///
  /// In en, this message translates to:
  /// **'Mute all'**
  String get muteAllShort;

  /// No description provided for @unmuteRestoreHold.
  ///
  /// In en, this message translates to:
  /// **'Hold 2 s: restore'**
  String get unmuteRestoreHold;

  /// No description provided for @evMutesRestored.
  ///
  /// In en, this message translates to:
  /// **'Mute states restored'**
  String get evMutesRestored;

  /// No description provided for @evUndone.
  ///
  /// In en, this message translates to:
  /// **'Undone'**
  String get evUndone;

  /// No description provided for @evRedone.
  ///
  /// In en, this message translates to:
  /// **'Redone'**
  String get evRedone;

  /// No description provided for @undoNothing.
  ///
  /// In en, this message translates to:
  /// **'Nothing to undo'**
  String get undoNothing;

  /// No description provided for @redoNothing.
  ///
  /// In en, this message translates to:
  /// **'Nothing to redo'**
  String get redoNothing;

  /// No description provided for @undoTooltip.
  ///
  /// In en, this message translates to:
  /// **'Undo: {what}'**
  String undoTooltip(String what);

  /// No description provided for @redoTooltip.
  ///
  /// In en, this message translates to:
  /// **'Redo: {what}'**
  String redoTooltip(String what);

  /// No description provided for @undoConflictTitle.
  ///
  /// In en, this message translates to:
  /// **'Changed on the amp'**
  String get undoConflictTitle;

  /// No description provided for @undoConflictBody.
  ///
  /// In en, this message translates to:
  /// **'{fields} changed outside this app since. Write the earlier value anyway?'**
  String undoConflictBody(String fields);

  /// No description provided for @undoConflictOverwrite.
  ///
  /// In en, this message translates to:
  /// **'Write anyway'**
  String get undoConflictOverwrite;

  /// No description provided for @undoRefused.
  ///
  /// In en, this message translates to:
  /// **'Step skipped: a value is outside the range of this app. Nothing was sent.'**
  String get undoRefused;

  /// No description provided for @undoFailed.
  ///
  /// In en, this message translates to:
  /// **'Undo was not confirmed by the amp'**
  String get undoFailed;

  /// No description provided for @blockSource.
  ///
  /// In en, this message translates to:
  /// **'Source'**
  String get blockSource;

  /// No description provided for @blockMatrix.
  ///
  /// In en, this message translates to:
  /// **'Matrix'**
  String get blockMatrix;

  /// No description provided for @blockHpLp.
  ///
  /// In en, this message translates to:
  /// **'Crossover'**
  String get blockHpLp;

  /// No description provided for @blockPeq.
  ///
  /// In en, this message translates to:
  /// **'PEQ'**
  String get blockPeq;

  /// No description provided for @blockFir.
  ///
  /// In en, this message translates to:
  /// **'FIR'**
  String get blockFir;

  /// No description provided for @blockLimiter.
  ///
  /// In en, this message translates to:
  /// **'Limiter'**
  String get blockLimiter;

  /// No description provided for @blockOutput.
  ///
  /// In en, this message translates to:
  /// **'Output'**
  String get blockOutput;

  /// No description provided for @blockSemantics.
  ///
  /// In en, this message translates to:
  /// **'{block}, {summary}, {state}'**
  String blockSemantics(String block, String summary, String state);

  /// No description provided for @chainNoRoute.
  ///
  /// In en, this message translates to:
  /// **'no route'**
  String get chainNoRoute;

  /// No description provided for @chainHpLp.
  ///
  /// In en, this message translates to:
  /// **'HP {hp} · LP {lp}'**
  String chainHpLp(String hp, String lp);

  /// No description provided for @chainPeq.
  ///
  /// In en, this message translates to:
  /// **'{on} of {total} on'**
  String chainPeq(int on, int total);

  /// No description provided for @chainFirActive.
  ///
  /// In en, this message translates to:
  /// **'on'**
  String get chainFirActive;

  /// No description provided for @chainFirBypassed.
  ///
  /// In en, this message translates to:
  /// **'off'**
  String get chainFirBypassed;

  /// No description provided for @chainLimiter.
  ///
  /// In en, this message translates to:
  /// **'RMS {rms} · Peak {peak}'**
  String chainLimiter(String rms, String peak);

  /// No description provided for @outputModeLowZ.
  ///
  /// In en, this message translates to:
  /// **'Low-Z'**
  String get outputModeLowZ;

  /// No description provided for @filterHighPass.
  ///
  /// In en, this message translates to:
  /// **'High-pass'**
  String get filterHighPass;

  /// No description provided for @filterLowPass.
  ///
  /// In en, this message translates to:
  /// **'Low-pass'**
  String get filterLowPass;

  /// No description provided for @filterBand.
  ///
  /// In en, this message translates to:
  /// **'Band {n}'**
  String filterBand(int n);

  /// No description provided for @limiterRms.
  ///
  /// In en, this message translates to:
  /// **'RMS limiter'**
  String get limiterRms;

  /// No description provided for @limiterPeak.
  ///
  /// In en, this message translates to:
  /// **'Peak limiter'**
  String get limiterPeak;

  /// No description provided for @untitledShow.
  ///
  /// In en, this message translates to:
  /// **'Untitled show'**
  String get untitledShow;

  /// No description provided for @newShow.
  ///
  /// In en, this message translates to:
  /// **'New show'**
  String get newShow;

  /// No description provided for @findAmps.
  ///
  /// In en, this message translates to:
  /// **'Find amps'**
  String get findAmps;

  /// No description provided for @recentShows.
  ///
  /// In en, this message translates to:
  /// **'Recently opened'**
  String get recentShows;

  /// No description provided for @groupsInShow.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{no groups} =1{1 group} other{{count} groups}}'**
  String groupsInShow(int count);

  /// No description provided for @scenesInShow.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{no scenes} =1{1 scene} other{{count} scenes}}'**
  String scenesInShow(int count);

  /// No description provided for @deleteShow.
  ///
  /// In en, this message translates to:
  /// **'Delete show'**
  String get deleteShow;

  /// No description provided for @deleteShowTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete “{name}”?'**
  String deleteShowTitle(String name);

  /// No description provided for @deleteShowBody.
  ///
  /// In en, this message translates to:
  /// **'The show is removed from this computer. The amps keep their settings.'**
  String get deleteShowBody;

  /// No description provided for @menuCloseShow.
  ///
  /// In en, this message translates to:
  /// **'Close show'**
  String get menuCloseShow;

  /// No description provided for @showDemoNotSaved.
  ///
  /// In en, this message translates to:
  /// **'Not saved'**
  String get showDemoNotSaved;

  /// No description provided for @showAutosave.
  ///
  /// In en, this message translates to:
  /// **'Saved automatically'**
  String get showAutosave;

  /// No description provided for @showSavedAt.
  ///
  /// In en, this message translates to:
  /// **'Saved {time}'**
  String showSavedAt(String time);

  /// No description provided for @showNameSemantics.
  ///
  /// In en, this message translates to:
  /// **'Show name, {name}. Double-click or long press to rename.'**
  String showNameSemantics(String name);

  /// No description provided for @ampNameSemantics.
  ///
  /// In en, this message translates to:
  /// **'Amp name, {name}. Double-click or long press to rename.'**
  String ampNameSemantics(String name);

  /// No description provided for @addLocation.
  ///
  /// In en, this message translates to:
  /// **'Add location'**
  String get addLocation;

  /// No description provided for @nextStep.
  ///
  /// In en, this message translates to:
  /// **'Next step'**
  String get nextStep;

  /// No description provided for @nextStepSemantics.
  ///
  /// In en, this message translates to:
  /// **'Next step: {text}'**
  String nextStepSemantics(String text);

  /// No description provided for @nextStepDismiss.
  ///
  /// In en, this message translates to:
  /// **'Hide this hint'**
  String get nextStepDismiss;

  /// No description provided for @hintFindAmps.
  ///
  /// In en, this message translates to:
  /// **'Add the amps of this show.'**
  String get hintFindAmps;

  /// No description provided for @hintNameAmps.
  ///
  /// In en, this message translates to:
  /// **'Give your amps names. Double-click a name to rename it.'**
  String get hintNameAmps;

  /// No description provided for @hintAddLocations.
  ///
  /// In en, this message translates to:
  /// **'Enter where each amp stands: menu “…” on the amp, then “Change location…”.'**
  String get hintAddLocations;

  /// No description provided for @hintNameOutputs.
  ///
  /// In en, this message translates to:
  /// **'Name the outputs, for example “Sub L”: double-click the channel name.'**
  String get hintNameOutputs;

  /// No description provided for @settingsNextStepHints.
  ///
  /// In en, this message translates to:
  /// **'Next-step hints'**
  String get settingsNextStepHints;

  /// No description provided for @evShowOpened.
  ///
  /// In en, this message translates to:
  /// **'Show opened'**
  String get evShowOpened;

  /// No description provided for @evShowOpenFailed.
  ///
  /// In en, this message translates to:
  /// **'Show could not be opened'**
  String get evShowOpenFailed;

  /// No description provided for @evShowSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Show could not be saved'**
  String get evShowSaveFailed;

  /// No description provided for @evProblem.
  ///
  /// In en, this message translates to:
  /// **'Problem'**
  String get evProblem;

  /// No description provided for @problemNetPortInUseTitle.
  ///
  /// In en, this message translates to:
  /// **'Network port in use'**
  String get problemNetPortInUseTitle;

  /// No description provided for @problemNetPortInUseCause.
  ///
  /// In en, this message translates to:
  /// **'Another program on this computer already uses the control port, often the manufacturer\'s software or a second copy of this app.'**
  String get problemNetPortInUseCause;

  /// No description provided for @problemNetPortInUseAction.
  ///
  /// In en, this message translates to:
  /// **'Quit the other program, then choose “Try again”.'**
  String get problemNetPortInUseAction;

  /// No description provided for @problemNetBindFailedTitle.
  ///
  /// In en, this message translates to:
  /// **'Network could not be opened'**
  String get problemNetBindFailedTitle;

  /// No description provided for @problemNetBindFailedCause.
  ///
  /// In en, this message translates to:
  /// **'The operating system refused to open the network connection for the amps.'**
  String get problemNetBindFailedCause;

  /// No description provided for @problemNetBindFailedAction.
  ///
  /// In en, this message translates to:
  /// **'Check that a network is connected, then choose “Try again”. If it keeps happening, save a diagnostic file and send it to support.'**
  String get problemNetBindFailedAction;

  /// No description provided for @problemNetNoInterfaceTitle.
  ///
  /// In en, this message translates to:
  /// **'No network connected'**
  String get problemNetNoInterfaceTitle;

  /// No description provided for @problemNetNoInterfaceCause.
  ///
  /// In en, this message translates to:
  /// **'This computer has no active network connection (cable or Wi-Fi) the amps could be reached on.'**
  String get problemNetNoInterfaceCause;

  /// No description provided for @problemNetNoInterfaceAction.
  ///
  /// In en, this message translates to:
  /// **'Connect the computer to the amps\' network, then search again.'**
  String get problemNetNoInterfaceAction;

  /// No description provided for @problemNetPermissionDeniedTitle.
  ///
  /// In en, this message translates to:
  /// **'Local network access not allowed'**
  String get problemNetPermissionDeniedTitle;

  /// No description provided for @problemNetPermissionDeniedCause.
  ///
  /// In en, this message translates to:
  /// **'The operating system blocks this app from the local network.'**
  String get problemNetPermissionDeniedCause;

  /// No description provided for @problemNetPermissionDeniedAction.
  ///
  /// In en, this message translates to:
  /// **'Allow local network access for this app in the system settings (Privacy, Local Network), then restart the app.'**
  String get problemNetPermissionDeniedAction;

  /// No description provided for @problemNetSendFailedTitle.
  ///
  /// In en, this message translates to:
  /// **'Message could not be sent'**
  String get problemNetSendFailedTitle;

  /// No description provided for @problemNetSendFailedCause.
  ///
  /// In en, this message translates to:
  /// **'The operating system refused to send a message to this amp, for example because the network was just disconnected.'**
  String get problemNetSendFailedCause;

  /// No description provided for @problemNetSendFailedAction.
  ///
  /// In en, this message translates to:
  /// **'Check the network connection. The app tries again with the next change.'**
  String get problemNetSendFailedAction;

  /// No description provided for @problemNetSocketLostTitle.
  ///
  /// In en, this message translates to:
  /// **'Network connection lost'**
  String get problemNetSocketLostTitle;

  /// No description provided for @problemNetSocketLostCause.
  ///
  /// In en, this message translates to:
  /// **'The app\'s network connection to the amps was closed by the operating system, for example after sleep or a network change.'**
  String get problemNetSocketLostCause;

  /// No description provided for @problemNetSocketLostAction.
  ///
  /// In en, this message translates to:
  /// **'Choose “Try again” to reopen the network. Your show stays open.'**
  String get problemNetSocketLostAction;

  /// No description provided for @problemDiscNothingFoundTitle.
  ///
  /// In en, this message translates to:
  /// **'No amps found'**
  String get problemDiscNothingFoundTitle;

  /// No description provided for @problemDiscNothingFoundCause.
  ///
  /// In en, this message translates to:
  /// **'The search got no answer. Amps answer only in the same network segment, and only when they are switched on.'**
  String get problemDiscNothingFoundCause;

  /// No description provided for @problemDiscNothingFoundAction.
  ///
  /// In en, this message translates to:
  /// **'Check power, cable and that the computer is in the same network. Or add an amp by its IP address.'**
  String get problemDiscNothingFoundAction;

  /// No description provided for @problemDiscMultiNicTitle.
  ///
  /// In en, this message translates to:
  /// **'Several networks connected'**
  String get problemDiscMultiNicTitle;

  /// No description provided for @problemDiscMultiNicCause.
  ///
  /// In en, this message translates to:
  /// **'This computer is connected to more than one network. The search may not reach all of them.'**
  String get problemDiscMultiNicCause;

  /// No description provided for @problemDiscMultiNicAction.
  ///
  /// In en, this message translates to:
  /// **'If an amp is missing, add it by its IP address or disconnect the network you do not need.'**
  String get problemDiscMultiNicAction;

  /// No description provided for @problemDiscIpProblemTitle.
  ///
  /// In en, this message translates to:
  /// **'Amp reports an IP problem'**
  String get problemDiscIpProblemTitle;

  /// No description provided for @problemDiscIpProblemCause.
  ///
  /// In en, this message translates to:
  /// **'The amp itself reports that its network address does not fit the network.'**
  String get problemDiscIpProblemCause;

  /// No description provided for @problemDiscIpProblemAction.
  ///
  /// In en, this message translates to:
  /// **'Give the amp an address that fits the network: on its amp page (Network) or, if it cannot be opened, with “Set up network” in the search (firmware 1.19).'**
  String get problemDiscIpProblemAction;

  /// No description provided for @problemDiscDuplicateIpTitle.
  ///
  /// In en, this message translates to:
  /// **'Two amps with the same IP address'**
  String get problemDiscDuplicateIpTitle;

  /// No description provided for @problemDiscDuplicateIpCause.
  ///
  /// In en, this message translates to:
  /// **'Two devices answer with the same IP address. Messages may reach the wrong amp.'**
  String get problemDiscDuplicateIpCause;

  /// No description provided for @problemDiscDuplicateIpAction.
  ///
  /// In en, this message translates to:
  /// **'Give each amp its own IP address before you change any settings.'**
  String get problemDiscDuplicateIpAction;

  /// No description provided for @problemDiscInvalidIpTitle.
  ///
  /// In en, this message translates to:
  /// **'Not a valid IP address'**
  String get problemDiscInvalidIpTitle;

  /// No description provided for @problemDiscInvalidIpCause.
  ///
  /// In en, this message translates to:
  /// **'The address you entered is not an IPv4 address such as 192.168.1.20.'**
  String get problemDiscInvalidIpCause;

  /// No description provided for @problemDiscInvalidIpAction.
  ///
  /// In en, this message translates to:
  /// **'Enter four numbers from 0 to 255, separated by dots.'**
  String get problemDiscInvalidIpAction;

  /// No description provided for @problemDevNoAnswerTitle.
  ///
  /// In en, this message translates to:
  /// **'Amp does not answer'**
  String get problemDevNoAnswerTitle;

  /// No description provided for @problemDevNoAnswerCause.
  ///
  /// In en, this message translates to:
  /// **'The amp at this address did not answer. It may be off, on another network, or have another IP address.'**
  String get problemDevNoAnswerCause;

  /// No description provided for @problemDevNoAnswerAction.
  ///
  /// In en, this message translates to:
  /// **'Check power, cable and IP address, then choose “Reconnect”.'**
  String get problemDevNoAnswerAction;

  /// No description provided for @problemDevConnectSlowTitle.
  ///
  /// In en, this message translates to:
  /// **'Connecting takes long'**
  String get problemDevConnectSlowTitle;

  /// No description provided for @problemDevConnectSlowCause.
  ///
  /// In en, this message translates to:
  /// **'The amp answers, but reading its state takes longer than usual. The network may be busy or lose messages.'**
  String get problemDevConnectSlowCause;

  /// No description provided for @problemDevConnectSlowAction.
  ///
  /// In en, this message translates to:
  /// **'Wait a moment. If it stays like this, check the cable and switches between computer and amp.'**
  String get problemDevConnectSlowAction;

  /// No description provided for @problemDevOfflineTitle.
  ///
  /// In en, this message translates to:
  /// **'Amp offline'**
  String get problemDevOfflineTitle;

  /// No description provided for @problemDevOfflineCause.
  ///
  /// In en, this message translates to:
  /// **'The amp stopped answering. It was switched off, unplugged, or the network between you was interrupted.'**
  String get problemDevOfflineCause;

  /// No description provided for @problemDevOfflineAction.
  ///
  /// In en, this message translates to:
  /// **'Check power and cable. The app reconnects by itself and reads the state again, without sending anything.'**
  String get problemDevOfflineAction;

  /// No description provided for @problemDevBackOnlineTitle.
  ///
  /// In en, this message translates to:
  /// **'Amp back online'**
  String get problemDevBackOnlineTitle;

  /// No description provided for @problemDevBackOnlineCause.
  ///
  /// In en, this message translates to:
  /// **'The amp answers again. Its state was read again; values changed meanwhile are marked as changed on the amp.'**
  String get problemDevBackOnlineCause;

  /// No description provided for @problemDevBackOnlineAction.
  ///
  /// In en, this message translates to:
  /// **'Nothing to do.'**
  String get problemDevBackOnlineAction;

  /// No description provided for @problemDevTelemetryStaleTitle.
  ///
  /// In en, this message translates to:
  /// **'Live values not current'**
  String get problemDevTelemetryStaleTitle;

  /// No description provided for @problemDevTelemetryStaleCause.
  ///
  /// In en, this message translates to:
  /// **'The amp answers, but its live values (meters, temperature) have not been updated for more than a second.'**
  String get problemDevTelemetryStaleCause;

  /// No description provided for @problemDevTelemetryStaleAction.
  ///
  /// In en, this message translates to:
  /// **'Usually this clears by itself. If it stays, check the network load and the cable.'**
  String get problemDevTelemetryStaleAction;

  /// No description provided for @problemDevHeartbeatFailedTitle.
  ///
  /// In en, this message translates to:
  /// **'Live value request failed'**
  String get problemDevHeartbeatFailedTitle;

  /// No description provided for @problemDevHeartbeatFailedCause.
  ///
  /// In en, this message translates to:
  /// **'One request for live values got no answer. Single losses are normal on a busy network.'**
  String get problemDevHeartbeatFailedCause;

  /// No description provided for @problemDevHeartbeatFailedAction.
  ///
  /// In en, this message translates to:
  /// **'Nothing to do unless the amp goes offline.'**
  String get problemDevHeartbeatFailedAction;

  /// No description provided for @problemDevHeartbeatMalformedTitle.
  ///
  /// In en, this message translates to:
  /// **'Live values unreadable'**
  String get problemDevHeartbeatMalformedTitle;

  /// No description provided for @problemDevHeartbeatMalformedCause.
  ///
  /// In en, this message translates to:
  /// **'The amp sends live values in a form this app cannot read. Meters and channel status are not shown.'**
  String get problemDevHeartbeatMalformedCause;

  /// No description provided for @problemDevHeartbeatMalformedAction.
  ///
  /// In en, this message translates to:
  /// **'Settings still work. Save a diagnostic file and send it to support, together with the amp\'s firmware version.'**
  String get problemDevHeartbeatMalformedAction;

  /// No description provided for @problemDevUnsupportedFirmwareTitle.
  ///
  /// In en, this message translates to:
  /// **'Firmware not supported'**
  String get problemDevUnsupportedFirmwareTitle;

  /// No description provided for @problemDevUnsupportedFirmwareCause.
  ///
  /// In en, this message translates to:
  /// **'This amp runs a firmware this app does not know. To protect the amp, the app sends nothing to it.'**
  String get problemDevUnsupportedFirmwareCause;

  /// No description provided for @problemDevUnsupportedFirmwareAction.
  ///
  /// In en, this message translates to:
  /// **'Use the manufacturer\'s software for this amp, or send a diagnostic file so support can check the firmware.'**
  String get problemDevUnsupportedFirmwareAction;

  /// No description provided for @problemDevUnsupportedLayoutTitle.
  ///
  /// In en, this message translates to:
  /// **'Amp model not supported'**
  String get problemDevUnsupportedLayoutTitle;

  /// No description provided for @problemDevUnsupportedLayoutCause.
  ///
  /// In en, this message translates to:
  /// **'The amp reports a channel layout or model this app does not support. To protect the amp, the app sends nothing to it.'**
  String get problemDevUnsupportedLayoutCause;

  /// No description provided for @problemDevUnsupportedLayoutAction.
  ///
  /// In en, this message translates to:
  /// **'Use the manufacturer\'s software for this amp, or send a diagnostic file to support.'**
  String get problemDevUnsupportedLayoutAction;

  /// No description provided for @problemDevClassMismatchTitle.
  ///
  /// In en, this message translates to:
  /// **'Amp power does not match'**
  String get problemDevClassMismatchTitle;

  /// No description provided for @problemDevClassMismatchCause.
  ///
  /// In en, this message translates to:
  /// **'The amp\'s power (maximum output voltage) differs from the one stored in the show or preset. Limiter and level values may not fit.'**
  String get problemDevClassMismatchCause;

  /// No description provided for @problemDevClassMismatchAction.
  ///
  /// In en, this message translates to:
  /// **'Check that the right amp is at this address, then check the limiter settings.'**
  String get problemDevClassMismatchAction;

  /// No description provided for @problemDevLockedForeignTitle.
  ///
  /// In en, this message translates to:
  /// **'In use by another controller'**
  String get problemDevLockedForeignTitle;

  /// No description provided for @problemDevLockedForeignCause.
  ///
  /// In en, this message translates to:
  /// **'Another computer is transferring a preset or FIR filter to this amp. Changes from here are held back meanwhile.'**
  String get problemDevLockedForeignCause;

  /// No description provided for @problemDevLockedForeignAction.
  ///
  /// In en, this message translates to:
  /// **'Wait until the other transfer is finished. The lock ends by itself.'**
  String get problemDevLockedForeignAction;

  /// No description provided for @problemDevLockedOwnTitle.
  ///
  /// In en, this message translates to:
  /// **'Transfer running'**
  String get problemDevLockedOwnTitle;

  /// No description provided for @problemDevLockedOwnCause.
  ///
  /// In en, this message translates to:
  /// **'This app is transferring a preset or FIR filter to the amp. Other changes wait until it is done.'**
  String get problemDevLockedOwnCause;

  /// No description provided for @problemDevLockedOwnAction.
  ///
  /// In en, this message translates to:
  /// **'Wait until the transfer is finished.'**
  String get problemDevLockedOwnAction;

  /// No description provided for @problemDevChangedOnDeviceTitle.
  ///
  /// In en, this message translates to:
  /// **'Changed on the amp'**
  String get problemDevChangedOnDeviceTitle;

  /// No description provided for @problemDevChangedOnDeviceCause.
  ///
  /// In en, this message translates to:
  /// **'This value was changed outside this app, on the amp itself or by another controller. The app shows the amp\'s value.'**
  String get problemDevChangedOnDeviceCause;

  /// No description provided for @problemDevChangedOnDeviceAction.
  ///
  /// In en, this message translates to:
  /// **'Nothing to do. Set the value again here if you want your old value back.'**
  String get problemDevChangedOnDeviceAction;

  /// No description provided for @problemDevCommErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'Communication problem'**
  String get problemDevCommErrorTitle;

  /// No description provided for @problemDevCommErrorCause.
  ///
  /// In en, this message translates to:
  /// **'Several changes in a row got no answer, although the amp still reports live values. Messages are getting lost on the way.'**
  String get problemDevCommErrorCause;

  /// No description provided for @problemDevCommErrorAction.
  ///
  /// In en, this message translates to:
  /// **'Check cable and switches, and that no other program talks to the amp. The message clears with the next confirmed change.'**
  String get problemDevCommErrorAction;

  /// No description provided for @problemDevStateUndecodableTitle.
  ///
  /// In en, this message translates to:
  /// **'Amp state unreadable'**
  String get problemDevStateUndecodableTitle;

  /// No description provided for @problemDevStateUndecodableCause.
  ///
  /// In en, this message translates to:
  /// **'The state the amp sent could not be read completely. The app does not change anything it could not read.'**
  String get problemDevStateUndecodableCause;

  /// No description provided for @problemDevStateUndecodableAction.
  ///
  /// In en, this message translates to:
  /// **'Wait a moment. If it stays, save a diagnostic file and send it to support.'**
  String get problemDevStateUndecodableAction;

  /// No description provided for @problemDevResumedTitle.
  ///
  /// In en, this message translates to:
  /// **'App resumed'**
  String get problemDevResumedTitle;

  /// No description provided for @problemDevResumedCause.
  ///
  /// In en, this message translates to:
  /// **'The app was in the background. The amps\' states were read again to catch changes made meanwhile.'**
  String get problemDevResumedCause;

  /// No description provided for @problemDevResumedAction.
  ///
  /// In en, this message translates to:
  /// **'Nothing to do.'**
  String get problemDevResumedAction;

  /// No description provided for @problemWriteNoAckTitle.
  ///
  /// In en, this message translates to:
  /// **'Change not confirmed'**
  String get problemWriteNoAckTitle;

  /// No description provided for @problemWriteNoAckCause.
  ///
  /// In en, this message translates to:
  /// **'The amp did not confirm the change, even after several tries. It may not have arrived.'**
  String get problemWriteNoAckCause;

  /// No description provided for @problemWriteNoAckAction.
  ///
  /// In en, this message translates to:
  /// **'Check the connection, then set the value again. The field shows what the amp really has.'**
  String get problemWriteNoAckAction;

  /// No description provided for @problemWriteNoReadbackTitle.
  ///
  /// In en, this message translates to:
  /// **'Value could not be read back'**
  String get problemWriteNoReadbackTitle;

  /// No description provided for @problemWriteNoReadbackCause.
  ///
  /// In en, this message translates to:
  /// **'The change was sent, but reading it back from the amp failed. It is not known whether the amp took it.'**
  String get problemWriteNoReadbackCause;

  /// No description provided for @problemWriteNoReadbackAction.
  ///
  /// In en, this message translates to:
  /// **'Set the value again or wait for the next automatic read.'**
  String get problemWriteNoReadbackAction;

  /// No description provided for @problemWriteDeviatingTitle.
  ///
  /// In en, this message translates to:
  /// **'Value differs'**
  String get problemWriteDeviatingTitle;

  /// No description provided for @problemWriteDeviatingCause.
  ///
  /// In en, this message translates to:
  /// **'The app sent the value and read it back afterwards. The amp reports a different value. The amp works with its own value.'**
  String get problemWriteDeviatingCause;

  /// No description provided for @problemWriteDeviatingAction.
  ///
  /// In en, this message translates to:
  /// **'Use the amp\'s value if it fits: then the app shows it as confirmed. Or send the value again. Raising above the speaker limit asks first, as on the limiter page.'**
  String get problemWriteDeviatingAction;

  /// No description provided for @problemWriteOutOfRangeTitle.
  ///
  /// In en, this message translates to:
  /// **'Value out of range'**
  String get problemWriteOutOfRangeTitle;

  /// No description provided for @problemWriteOutOfRangeCause.
  ///
  /// In en, this message translates to:
  /// **'The value is outside the range this amp accepts. Nothing was sent.'**
  String get problemWriteOutOfRangeCause;

  /// No description provided for @problemWriteOutOfRangeAction.
  ///
  /// In en, this message translates to:
  /// **'Enter a value within the range shown below.'**
  String get problemWriteOutOfRangeAction;

  /// No description provided for @problemWriteInvalidTitle.
  ///
  /// In en, this message translates to:
  /// **'Value not accepted'**
  String get problemWriteInvalidTitle;

  /// No description provided for @problemWriteInvalidCause.
  ///
  /// In en, this message translates to:
  /// **'The app refused this value before sending it, because it does not fit this parameter. Nothing was sent.'**
  String get problemWriteInvalidCause;

  /// No description provided for @problemWriteInvalidAction.
  ///
  /// In en, this message translates to:
  /// **'Check the value. If it looks right, save a diagnostic file and send it to support.'**
  String get problemWriteInvalidAction;

  /// No description provided for @problemWriteNameInvalidTitle.
  ///
  /// In en, this message translates to:
  /// **'Name not possible'**
  String get problemWriteNameInvalidTitle;

  /// No description provided for @problemWriteNameInvalidCause.
  ///
  /// In en, this message translates to:
  /// **'The name is too long or has characters the amp cannot store. Nothing was sent.'**
  String get problemWriteNameInvalidCause;

  /// No description provided for @problemWriteNameInvalidAction.
  ///
  /// In en, this message translates to:
  /// **'Use a shorter name with letters, digits and simple punctuation only.'**
  String get problemWriteNameInvalidAction;

  /// No description provided for @problemWriteBlockedPlatformTitle.
  ///
  /// In en, this message translates to:
  /// **'Not available on this amp'**
  String get problemWriteBlockedPlatformTitle;

  /// No description provided for @problemWriteBlockedPlatformCause.
  ///
  /// In en, this message translates to:
  /// **'This setting exists only on the other firmware (1.18 or 1.19).'**
  String get problemWriteBlockedPlatformCause;

  /// No description provided for @problemWriteBlockedPlatformAction.
  ///
  /// In en, this message translates to:
  /// **'Nothing to do.'**
  String get problemWriteBlockedPlatformAction;

  /// No description provided for @problemWriteNotTakenByImportTitle.
  ///
  /// In en, this message translates to:
  /// **'Read only on this amp'**
  String get problemWriteNotTakenByImportTitle;

  /// No description provided for @problemWriteNotTakenByImportCause.
  ///
  /// In en, this message translates to:
  /// **'On this firmware the app cannot send this setting; no command for it is known yet. The app shows the value but cannot change it.'**
  String get problemWriteNotTakenByImportCause;

  /// No description provided for @problemWriteNotTakenByImportAction.
  ///
  /// In en, this message translates to:
  /// **'Change it on the amp itself or with the manufacturer\'s software.'**
  String get problemWriteNotTakenByImportAction;

  /// No description provided for @problemWriteNotNowTitle.
  ///
  /// In en, this message translates to:
  /// **'Not possible right now'**
  String get problemWriteNotNowTitle;

  /// No description provided for @problemWriteNotNowCause.
  ///
  /// In en, this message translates to:
  /// **'The amp is offline, still connecting, or busy with a transfer, so changes are held back.'**
  String get problemWriteNotNowCause;

  /// No description provided for @problemWriteNotNowAction.
  ///
  /// In en, this message translates to:
  /// **'Wait until the amp shows in sync, then try again.'**
  String get problemWriteNotNowAction;

  /// No description provided for @problemWriteViaImportTitle.
  ///
  /// In en, this message translates to:
  /// **'Sent as full transfer'**
  String get problemWriteViaImportTitle;

  /// No description provided for @problemWriteViaImportCause.
  ///
  /// In en, this message translates to:
  /// **'This setting has no direct command, so the app sends the amp\'s complete state and checks it afterwards. This takes a few seconds.'**
  String get problemWriteViaImportCause;

  /// No description provided for @problemWriteViaImportAction.
  ///
  /// In en, this message translates to:
  /// **'Nothing to do. Do not switch off the amp during the transfer.'**
  String get problemWriteViaImportAction;

  /// No description provided for @problemMuteAllPartialTitle.
  ///
  /// In en, this message translates to:
  /// **'Not all amps were muted'**
  String get problemMuteAllPartialTitle;

  /// No description provided for @problemMuteAllPartialCause.
  ///
  /// In en, this message translates to:
  /// **'Mute all did not reach every amp. The amps listed below may still play.'**
  String get problemMuteAllPartialCause;

  /// No description provided for @problemMuteAllPartialAction.
  ///
  /// In en, this message translates to:
  /// **'Mute those amps by hand or check their connection right away.'**
  String get problemMuteAllPartialAction;

  /// No description provided for @problemLimPeakUnverifiedTitle.
  ///
  /// In en, this message translates to:
  /// **'Peak limiter not checked'**
  String get problemLimPeakUnverifiedTitle;

  /// No description provided for @problemLimPeakUnverifiedCause.
  ///
  /// In en, this message translates to:
  /// **'Known limitation of firmware 1.18: a peak limiter change cannot be read back, so the app cannot confirm it took effect.'**
  String get problemLimPeakUnverifiedCause;

  /// No description provided for @problemLimPeakUnverifiedAction.
  ///
  /// In en, this message translates to:
  /// **'Choose “Write again” on the channel to send the limiter again. Check the output on the amp if it matters.'**
  String get problemLimPeakUnverifiedAction;

  /// No description provided for @problemLimAboveClassMaxTitle.
  ///
  /// In en, this message translates to:
  /// **'Limiter above amp maximum'**
  String get problemLimAboveClassMaxTitle;

  /// No description provided for @problemLimAboveClassMaxCause.
  ///
  /// In en, this message translates to:
  /// **'The limiter value is above what this amp\'s power allows. Nothing was sent.'**
  String get problemLimAboveClassMaxCause;

  /// No description provided for @problemLimAboveClassMaxAction.
  ///
  /// In en, this message translates to:
  /// **'Enter a value up to the maximum shown below.'**
  String get problemLimAboveClassMaxAction;

  /// No description provided for @problemOutModeKeptTitle.
  ///
  /// In en, this message translates to:
  /// **'Output mode not changed'**
  String get problemOutModeKeptTitle;

  /// No description provided for @problemOutModeKeptCause.
  ///
  /// In en, this message translates to:
  /// **'The amp kept its previous output mode after the change.'**
  String get problemOutModeKeptCause;

  /// No description provided for @problemOutModeKeptAction.
  ///
  /// In en, this message translates to:
  /// **'Check the mode on the amp and try again. If it stays, save a diagnostic file and send it to support.'**
  String get problemOutModeKeptAction;

  /// No description provided for @problemChFaultTitle.
  ///
  /// In en, this message translates to:
  /// **'Channel protection'**
  String get problemChFaultTitle;

  /// No description provided for @problemChFaultCause.
  ///
  /// In en, this message translates to:
  /// **'The amp reports that it switched this output off for protection. Usually the load is too low, a cable is shorted or the output was overdriven for too long.'**
  String get problemChFaultCause;

  /// No description provided for @problemChFaultAction.
  ///
  /// In en, this message translates to:
  /// **'Check speakers and cable on this output. The amp switches the output back on by itself once the cause is gone. The app sends nothing for that.'**
  String get problemChFaultAction;

  /// No description provided for @problemChShortOverloadTitle.
  ///
  /// In en, this message translates to:
  /// **'Short circuit or overload'**
  String get problemChShortOverloadTitle;

  /// No description provided for @problemChShortOverloadCause.
  ///
  /// In en, this message translates to:
  /// **'The amp detects a short circuit or too low an impedance on this output.'**
  String get problemChShortOverloadCause;

  /// No description provided for @problemChShortOverloadAction.
  ///
  /// In en, this message translates to:
  /// **'Check the speaker cable for a short and the total impedance of the connected speakers.'**
  String get problemChShortOverloadAction;

  /// No description provided for @problemChDcProtectTitle.
  ///
  /// In en, this message translates to:
  /// **'DC protection'**
  String get problemChDcProtectTitle;

  /// No description provided for @problemChDcProtectCause.
  ///
  /// In en, this message translates to:
  /// **'The amp detected DC voltage on this output and switched it off to protect the speakers.'**
  String get problemChDcProtectCause;

  /// No description provided for @problemChDcProtectAction.
  ///
  /// In en, this message translates to:
  /// **'Disconnect the speaker and have the amp checked if this does not clear.'**
  String get problemChDcProtectAction;

  /// No description provided for @problemChPowerErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'Power supply fault'**
  String get problemChPowerErrorTitle;

  /// No description provided for @problemChPowerErrorCause.
  ///
  /// In en, this message translates to:
  /// **'The amp reports a power supply problem on this channel.'**
  String get problemChPowerErrorCause;

  /// No description provided for @problemChPowerErrorAction.
  ///
  /// In en, this message translates to:
  /// **'Check the mains supply. If it stays, switch the amp off and have it checked.'**
  String get problemChPowerErrorAction;

  /// No description provided for @problemChOverTempTitle.
  ///
  /// In en, this message translates to:
  /// **'Over temperature'**
  String get problemChOverTempTitle;

  /// No description provided for @problemChOverTempCause.
  ///
  /// In en, this message translates to:
  /// **'This channel is too hot and the amp has reduced or stopped its output.'**
  String get problemChOverTempCause;

  /// No description provided for @problemChOverTempAction.
  ///
  /// In en, this message translates to:
  /// **'Check ventilation and air flow, and lower the level. The channel returns when it has cooled down.'**
  String get problemChOverTempAction;

  /// No description provided for @problemChOpenLoadTitle.
  ///
  /// In en, this message translates to:
  /// **'No load detected'**
  String get problemChOpenLoadTitle;

  /// No description provided for @problemChOpenLoadCause.
  ///
  /// In en, this message translates to:
  /// **'The amp sees no load on this output: no speaker connected, or a broken cable.'**
  String get problemChOpenLoadCause;

  /// No description provided for @problemChOpenLoadAction.
  ///
  /// In en, this message translates to:
  /// **'If a speaker should be connected here, check plug and cable.'**
  String get problemChOpenLoadAction;

  /// No description provided for @problemChClipTitle.
  ///
  /// In en, this message translates to:
  /// **'Clipping'**
  String get problemChClipTitle;

  /// No description provided for @problemChClipCause.
  ///
  /// In en, this message translates to:
  /// **'The signal on this channel is too loud and is being clipped.'**
  String get problemChClipCause;

  /// No description provided for @problemChClipAction.
  ///
  /// In en, this message translates to:
  /// **'Lower the input level or the channel gain.'**
  String get problemChClipAction;

  /// No description provided for @problemChLimitingTitle.
  ///
  /// In en, this message translates to:
  /// **'Limiter active'**
  String get problemChLimitingTitle;

  /// No description provided for @problemChLimitingCause.
  ///
  /// In en, this message translates to:
  /// **'The limiter on this channel is reducing the level, as set.'**
  String get problemChLimitingCause;

  /// No description provided for @problemChLimitingAction.
  ///
  /// In en, this message translates to:
  /// **'Nothing to do, unless it limits all the time; then lower the level.'**
  String get problemChLimitingAction;

  /// No description provided for @problemChUnknownTitle.
  ///
  /// In en, this message translates to:
  /// **'Unknown channel status'**
  String get problemChUnknownTitle;

  /// No description provided for @problemChUnknownCause.
  ///
  /// In en, this message translates to:
  /// **'The amp reports a channel status this app does not know.'**
  String get problemChUnknownCause;

  /// No description provided for @problemChUnknownAction.
  ///
  /// In en, this message translates to:
  /// **'Check the amp\'s display. Send a diagnostic file so support can add this status.'**
  String get problemChUnknownAction;

  /// No description provided for @problemImportPlatformMismatchTitle.
  ///
  /// In en, this message translates to:
  /// **'Preset is for the other firmware'**
  String get problemImportPlatformMismatchTitle;

  /// No description provided for @problemImportPlatformMismatchCause.
  ///
  /// In en, this message translates to:
  /// **'This preset file was made for the other firmware (1.18 or 1.19). Nothing was sent.'**
  String get problemImportPlatformMismatchCause;

  /// No description provided for @problemImportPlatformMismatchAction.
  ///
  /// In en, this message translates to:
  /// **'Open a preset made for this amp\'s firmware.'**
  String get problemImportPlatformMismatchAction;

  /// No description provided for @problemImportV119AsV118Title.
  ///
  /// In en, this message translates to:
  /// **'Preset too new for this amp'**
  String get problemImportV119AsV118Title;

  /// No description provided for @problemImportV119AsV118Cause.
  ///
  /// In en, this message translates to:
  /// **'This preset is for firmware 1.19 and cannot be converted for 1.18. Nothing was sent.'**
  String get problemImportV119AsV118Cause;

  /// No description provided for @problemImportV119AsV118Action.
  ///
  /// In en, this message translates to:
  /// **'Use a preset for firmware 1.18.'**
  String get problemImportV119AsV118Action;

  /// No description provided for @problemImportPresetInvalidTitle.
  ///
  /// In en, this message translates to:
  /// **'Preset contains invalid values'**
  String get problemImportPresetInvalidTitle;

  /// No description provided for @problemImportPresetInvalidCause.
  ///
  /// In en, this message translates to:
  /// **'Some values in the preset are outside what the amp accepts. Nothing was sent.'**
  String get problemImportPresetInvalidCause;

  /// No description provided for @problemImportPresetInvalidAction.
  ///
  /// In en, this message translates to:
  /// **'Check the fields listed below in the preset, or use another preset.'**
  String get problemImportPresetInvalidAction;

  /// No description provided for @problemImportReadFailedTitle.
  ///
  /// In en, this message translates to:
  /// **'Amp state could not be read'**
  String get problemImportReadFailedTitle;

  /// No description provided for @problemImportReadFailedCause.
  ///
  /// In en, this message translates to:
  /// **'Before or after the transfer the amp\'s state could not be read, so the transfer cannot be checked.'**
  String get problemImportReadFailedCause;

  /// No description provided for @problemImportReadFailedAction.
  ///
  /// In en, this message translates to:
  /// **'Check the connection and try again.'**
  String get problemImportReadFailedAction;

  /// No description provided for @problemImportReadbackDiffersTitle.
  ///
  /// In en, this message translates to:
  /// **'Transfer not taken completely'**
  String get problemImportReadbackDiffersTitle;

  /// No description provided for @problemImportReadbackDiffersCause.
  ///
  /// In en, this message translates to:
  /// **'After the transfer the amp reports other values than sent for the fields listed below.'**
  String get problemImportReadbackDiffersCause;

  /// No description provided for @problemImportReadbackDiffersAction.
  ///
  /// In en, this message translates to:
  /// **'Try the transfer again. If the same fields differ, save a diagnostic file and send it to support.'**
  String get problemImportReadbackDiffersAction;

  /// No description provided for @problemImportFieldsIgnoredTitle.
  ///
  /// In en, this message translates to:
  /// **'Some fields are not transferred'**
  String get problemImportFieldsIgnoredTitle;

  /// No description provided for @problemImportFieldsIgnoredCause.
  ///
  /// In en, this message translates to:
  /// **'This firmware does not take some fields of a preset transfer (known limitation). They keep their current value on the amp.'**
  String get problemImportFieldsIgnoredCause;

  /// No description provided for @problemImportFieldsIgnoredAction.
  ///
  /// In en, this message translates to:
  /// **'Nothing to do. Set those fields on the amp if needed.'**
  String get problemImportFieldsIgnoredAction;

  /// No description provided for @problemImportConvertedTitle.
  ///
  /// In en, this message translates to:
  /// **'Preset was converted'**
  String get problemImportConvertedTitle;

  /// No description provided for @problemImportConvertedCause.
  ///
  /// In en, this message translates to:
  /// **'The preset is for firmware 1.18 and was adapted for this amp. The amp may adjust some levels while it takes the preset.'**
  String get problemImportConvertedCause;

  /// No description provided for @problemImportConvertedAction.
  ///
  /// In en, this message translates to:
  /// **'Check levels and limiters after the transfer.'**
  String get problemImportConvertedAction;

  /// No description provided for @problemSceneDirUnreadableTitle.
  ///
  /// In en, this message translates to:
  /// **'Memory slots unreadable'**
  String get problemSceneDirUnreadableTitle;

  /// No description provided for @problemSceneDirUnreadableCause.
  ///
  /// In en, this message translates to:
  /// **'The list of memory slots in the amp could not be read.'**
  String get problemSceneDirUnreadableCause;

  /// No description provided for @problemSceneDirUnreadableAction.
  ///
  /// In en, this message translates to:
  /// **'Check the connection and try again.'**
  String get problemSceneDirUnreadableAction;

  /// No description provided for @problemSceneSlotEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Memory slot is empty'**
  String get problemSceneSlotEmptyTitle;

  /// No description provided for @problemSceneSlotEmptyCause.
  ///
  /// In en, this message translates to:
  /// **'Nothing is stored in this memory slot on the amp. Nothing was recalled.'**
  String get problemSceneSlotEmptyCause;

  /// No description provided for @problemSceneSlotEmptyAction.
  ///
  /// In en, this message translates to:
  /// **'Choose a memory slot that holds something.'**
  String get problemSceneSlotEmptyAction;

  /// No description provided for @problemSceneSlotErasedRestoredTitle.
  ///
  /// In en, this message translates to:
  /// **'Empty memory slot, state restored'**
  String get problemSceneSlotErasedRestoredTitle;

  /// No description provided for @problemSceneSlotErasedRestoredCause.
  ///
  /// In en, this message translates to:
  /// **'The memory slot was erased and would have cleared the amp\'s limiters. The app restored the previous state.'**
  String get problemSceneSlotErasedRestoredCause;

  /// No description provided for @problemSceneSlotErasedRestoredAction.
  ///
  /// In en, this message translates to:
  /// **'Check the amp\'s limiters, then save a valid state to this memory slot.'**
  String get problemSceneSlotErasedRestoredAction;

  /// No description provided for @problemSceneSlotErasedNotRestoredTitle.
  ///
  /// In en, this message translates to:
  /// **'Empty memory slot, limiters may be off'**
  String get problemSceneSlotErasedNotRestoredTitle;

  /// No description provided for @problemSceneSlotErasedNotRestoredCause.
  ///
  /// In en, this message translates to:
  /// **'The memory slot was erased and restoring the previous state failed. The amp\'s limiters may be cleared.'**
  String get problemSceneSlotErasedNotRestoredCause;

  /// No description provided for @problemSceneSlotErasedNotRestoredAction.
  ///
  /// In en, this message translates to:
  /// **'Mute the amp now and check its limiters before playing again.'**
  String get problemSceneSlotErasedNotRestoredAction;

  /// No description provided for @problemSceneSaveUnconfirmedTitle.
  ///
  /// In en, this message translates to:
  /// **'Scene not confirmed as saved'**
  String get problemSceneSaveUnconfirmedTitle;

  /// No description provided for @problemSceneSaveUnconfirmedCause.
  ///
  /// In en, this message translates to:
  /// **'The amp did not confirm that the scene was saved.'**
  String get problemSceneSaveUnconfirmedCause;

  /// No description provided for @problemSceneSaveUnconfirmedAction.
  ///
  /// In en, this message translates to:
  /// **'Save the scene again and check the memory slots in the amp.'**
  String get problemSceneSaveUnconfirmedAction;

  /// No description provided for @problemFirFileInvalidTitle.
  ///
  /// In en, this message translates to:
  /// **'FIR file not usable'**
  String get problemFirFileInvalidTitle;

  /// No description provided for @problemFirFileInvalidCause.
  ///
  /// In en, this message translates to:
  /// **'The file is not a valid FIR filter for this amp (wrong format or number of taps).'**
  String get problemFirFileInvalidCause;

  /// No description provided for @problemFirFileInvalidAction.
  ///
  /// In en, this message translates to:
  /// **'Export the filter again with the expected number of taps and try again.'**
  String get problemFirFileInvalidAction;

  /// No description provided for @problemFirNoReadbackTitle.
  ///
  /// In en, this message translates to:
  /// **'FIR filter not verified'**
  String get problemFirNoReadbackTitle;

  /// No description provided for @problemFirNoReadbackCause.
  ///
  /// In en, this message translates to:
  /// **'The FIR filter was sent, but reading it back failed. It is not known whether the amp uses it.'**
  String get problemFirNoReadbackCause;

  /// No description provided for @problemFirNoReadbackAction.
  ///
  /// In en, this message translates to:
  /// **'Send the filter again. Keep the channel muted until it is verified.'**
  String get problemFirNoReadbackAction;

  /// No description provided for @problemFirReadbackDiffersTitle.
  ///
  /// In en, this message translates to:
  /// **'FIR filter differs on the amp'**
  String get problemFirReadbackDiffersTitle;

  /// No description provided for @problemFirReadbackDiffersCause.
  ///
  /// In en, this message translates to:
  /// **'The FIR filter read back from the amp differs from the one sent.'**
  String get problemFirReadbackDiffersCause;

  /// No description provided for @problemFirReadbackDiffersAction.
  ///
  /// In en, this message translates to:
  /// **'Send the filter again. If it still differs, save a diagnostic file and send it to support.'**
  String get problemFirReadbackDiffersAction;

  /// No description provided for @problemFileSdInvalidTitle.
  ///
  /// In en, this message translates to:
  /// **'Preset file not readable'**
  String get problemFileSdInvalidTitle;

  /// No description provided for @problemFileSdInvalidCause.
  ///
  /// In en, this message translates to:
  /// **'The file is not a preset file this app can read, or it is damaged.'**
  String get problemFileSdInvalidCause;

  /// No description provided for @problemFileSdInvalidAction.
  ///
  /// In en, this message translates to:
  /// **'Check that you picked the right file, or export it again.'**
  String get problemFileSdInvalidAction;

  /// No description provided for @problemFileShowInvalidTitle.
  ///
  /// In en, this message translates to:
  /// **'Show file damaged'**
  String get problemFileShowInvalidTitle;

  /// No description provided for @problemFileShowInvalidCause.
  ///
  /// In en, this message translates to:
  /// **'The show file could not be read. It may be damaged or incomplete.'**
  String get problemFileShowInvalidCause;

  /// No description provided for @problemFileShowInvalidAction.
  ///
  /// In en, this message translates to:
  /// **'Open another show. Send a diagnostic file to support if the show is important.'**
  String get problemFileShowInvalidAction;

  /// No description provided for @problemFileShowNewerTitle.
  ///
  /// In en, this message translates to:
  /// **'Show from a newer app version'**
  String get problemFileShowNewerTitle;

  /// No description provided for @problemFileShowNewerCause.
  ///
  /// In en, this message translates to:
  /// **'This show was saved by a newer version of the app. Some settings may be missing here.'**
  String get problemFileShowNewerCause;

  /// No description provided for @problemFileShowNewerAction.
  ///
  /// In en, this message translates to:
  /// **'Update the app to open the show completely.'**
  String get problemFileShowNewerAction;

  /// No description provided for @problemFileIoTitle.
  ///
  /// In en, this message translates to:
  /// **'File could not be read or saved'**
  String get problemFileIoTitle;

  /// No description provided for @problemFileIoCause.
  ///
  /// In en, this message translates to:
  /// **'The operating system refused to read or write the file, for example because the disk is full or access is denied.'**
  String get problemFileIoCause;

  /// No description provided for @problemFileIoAction.
  ///
  /// In en, this message translates to:
  /// **'Check free disk space and access rights, then try again.'**
  String get problemFileIoAction;

  /// No description provided for @problemAppUnexpectedTitle.
  ///
  /// In en, this message translates to:
  /// **'Unexpected error in the app'**
  String get problemAppUnexpectedTitle;

  /// No description provided for @problemAppUnexpectedCause.
  ///
  /// In en, this message translates to:
  /// **'Something in the app went wrong that it did not expect. The amps keep their current settings.'**
  String get problemAppUnexpectedCause;

  /// No description provided for @problemAppUnexpectedAction.
  ///
  /// In en, this message translates to:
  /// **'Save a diagnostic file and send it to support. If the app behaves oddly, save your show and restart the app.'**
  String get problemAppUnexpectedAction;

  /// No description provided for @problemAppCrashNativeTitle.
  ///
  /// In en, this message translates to:
  /// **'App closed unexpectedly'**
  String get problemAppCrashNativeTitle;

  /// No description provided for @problemAppCrashNativeCause.
  ///
  /// In en, this message translates to:
  /// **'The app was closed unexpectedly last time. The amps kept their settings.'**
  String get problemAppCrashNativeCause;

  /// No description provided for @problemAppCrashNativeAction.
  ///
  /// In en, this message translates to:
  /// **'Save a diagnostic file and send it to support.'**
  String get problemAppCrashNativeAction;

  /// No description provided for @problemAppSettingsResetTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings reset'**
  String get problemAppSettingsResetTitle;

  /// No description provided for @problemAppSettingsResetCause.
  ///
  /// In en, this message translates to:
  /// **'The app settings could not be read and were reset to the defaults. Your shows are not affected.'**
  String get problemAppSettingsResetCause;

  /// No description provided for @problemAppSettingsResetAction.
  ///
  /// In en, this message translates to:
  /// **'Check language, theme and other settings.'**
  String get problemAppSettingsResetAction;

  /// No description provided for @problemAppAutosaveRecoveredTitle.
  ///
  /// In en, this message translates to:
  /// **'Show recovered'**
  String get problemAppAutosaveRecoveredTitle;

  /// No description provided for @problemAppAutosaveRecoveredCause.
  ///
  /// In en, this message translates to:
  /// **'The show was not closed normally. The app opened the last automatically saved version.'**
  String get problemAppAutosaveRecoveredCause;

  /// No description provided for @problemAppAutosaveRecoveredAction.
  ///
  /// In en, this message translates to:
  /// **'Check the latest changes of the show.'**
  String get problemAppAutosaveRecoveredAction;

  /// No description provided for @problemAppUiPinWrongTitle.
  ///
  /// In en, this message translates to:
  /// **'Wrong PIN'**
  String get problemAppUiPinWrongTitle;

  /// No description provided for @problemAppUiPinWrongCause.
  ///
  /// In en, this message translates to:
  /// **'The PIN for unlocking the app was not correct.'**
  String get problemAppUiPinWrongCause;

  /// No description provided for @problemAppUiPinWrongAction.
  ///
  /// In en, this message translates to:
  /// **'Enter the PIN again.'**
  String get problemAppUiPinWrongAction;

  /// No description provided for @problemGroupMemberFailedTitle.
  ///
  /// In en, this message translates to:
  /// **'Group change not complete'**
  String get problemGroupMemberFailedTitle;

  /// No description provided for @problemGroupMemberFailedCause.
  ///
  /// In en, this message translates to:
  /// **'A change for a group did not reach every amp of the group. The amps listed below have other values.'**
  String get problemGroupMemberFailedCause;

  /// No description provided for @problemGroupMemberFailedAction.
  ///
  /// In en, this message translates to:
  /// **'Check the connection of those amps and set the value again.'**
  String get problemGroupMemberFailedAction;

  /// No description provided for @problemGroupBandConflictTitle.
  ///
  /// In en, this message translates to:
  /// **'Group filter conflict'**
  String get problemGroupBandConflictTitle;

  /// No description provided for @problemGroupBandConflictCause.
  ///
  /// In en, this message translates to:
  /// **'The group filter cannot be placed because the needed filter band is already in use on one channel.'**
  String get problemGroupBandConflictCause;

  /// No description provided for @problemGroupBandConflictAction.
  ///
  /// In en, this message translates to:
  /// **'Free a filter band on that channel or remove it from the group.'**
  String get problemGroupBandConflictAction;

  /// No description provided for @problemShowAmpMissingTitle.
  ///
  /// In en, this message translates to:
  /// **'Amp of the show missing'**
  String get problemShowAmpMissingTitle;

  /// No description provided for @problemShowAmpMissingCause.
  ///
  /// In en, this message translates to:
  /// **'An amp stored in the show does not answer at its address.'**
  String get problemShowAmpMissingCause;

  /// No description provided for @problemShowAmpMissingAction.
  ///
  /// In en, this message translates to:
  /// **'Check that the amp is on and has the same IP address. Remove it from the show if it is no longer used.'**
  String get problemShowAmpMissingAction;

  /// No description provided for @problemShowSendPartialTitle.
  ///
  /// In en, this message translates to:
  /// **'Show not sent to all amps'**
  String get problemShowSendPartialTitle;

  /// No description provided for @problemShowSendPartialCause.
  ///
  /// In en, this message translates to:
  /// **'Sending the show did not succeed on every amp. The amps listed below still have their old settings.'**
  String get problemShowSendPartialCause;

  /// No description provided for @problemShowSendPartialAction.
  ///
  /// In en, this message translates to:
  /// **'Check those amps and send the show again.'**
  String get problemShowSendPartialAction;

  /// No description provided for @problemShowMacDuplicateTitle.
  ///
  /// In en, this message translates to:
  /// **'Amp twice in the show'**
  String get problemShowMacDuplicateTitle;

  /// No description provided for @problemShowMacDuplicateCause.
  ///
  /// In en, this message translates to:
  /// **'The same amp (same hardware address) is stored twice in the show, under two IP addresses.'**
  String get problemShowMacDuplicateCause;

  /// No description provided for @problemShowMacDuplicateAction.
  ///
  /// In en, this message translates to:
  /// **'Remove the old entry from the show.'**
  String get problemShowMacDuplicateAction;

  /// No description provided for @problemReportQueuedTitle.
  ///
  /// In en, this message translates to:
  /// **'Report waiting to be sent'**
  String get problemReportQueuedTitle;

  /// No description provided for @problemReportQueuedCause.
  ///
  /// In en, this message translates to:
  /// **'The problem report is stored and will be sent when there is an internet connection.'**
  String get problemReportQueuedCause;

  /// No description provided for @problemReportQueuedAction.
  ///
  /// In en, this message translates to:
  /// **'Nothing to do.'**
  String get problemReportQueuedAction;

  /// No description provided for @problemReportSentTitle.
  ///
  /// In en, this message translates to:
  /// **'Report sent'**
  String get problemReportSentTitle;

  /// No description provided for @problemReportSentCause.
  ///
  /// In en, this message translates to:
  /// **'The problem report was sent. Thank you.'**
  String get problemReportSentCause;

  /// No description provided for @problemReportSentAction.
  ///
  /// In en, this message translates to:
  /// **'Nothing to do.'**
  String get problemReportSentAction;

  /// No description provided for @problemReportFailedTitle.
  ///
  /// In en, this message translates to:
  /// **'Report could not be sent'**
  String get problemReportFailedTitle;

  /// No description provided for @problemReportFailedCause.
  ///
  /// In en, this message translates to:
  /// **'The problem report could not be sent.'**
  String get problemReportFailedCause;

  /// No description provided for @problemReportFailedAction.
  ///
  /// In en, this message translates to:
  /// **'Save a diagnostic file and send it to support by e-mail.'**
  String get problemReportFailedAction;

  /// No description provided for @problemsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 problem} other{{count} problems}}'**
  String problemsCount(int count);

  /// No description provided for @problemsTitle.
  ///
  /// In en, this message translates to:
  /// **'Problems'**
  String get problemsTitle;

  /// No description provided for @problemsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No problems'**
  String get problemsEmpty;

  /// No description provided for @problemsFullLog.
  ///
  /// In en, this message translates to:
  /// **'Open log'**
  String get problemsFullLog;

  /// No description provided for @problemSince.
  ///
  /// In en, this message translates to:
  /// **'since {time}'**
  String problemSince(String time);

  /// No description provided for @problemHelp.
  ///
  /// In en, this message translates to:
  /// **'Help'**
  String get problemHelp;

  /// No description provided for @problemDismiss.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get problemDismiss;

  /// No description provided for @problemWhatHappened.
  ///
  /// In en, this message translates to:
  /// **'What happened'**
  String get problemWhatHappened;

  /// No description provided for @problemWhatToDo.
  ///
  /// In en, this message translates to:
  /// **'What you can do'**
  String get problemWhatToDo;

  /// No description provided for @problemDetails.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get problemDetails;

  /// No description provided for @problemTechnical.
  ///
  /// In en, this message translates to:
  /// **'For support'**
  String get problemTechnical;

  /// No description provided for @problemCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get problemCopy;

  /// No description provided for @problemRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get problemRetry;

  /// No description provided for @problemShowMe.
  ///
  /// In en, this message translates to:
  /// **'Show me'**
  String get problemShowMe;

  /// No description provided for @problemAcceptDevice.
  ///
  /// In en, this message translates to:
  /// **'Use amp value'**
  String get problemAcceptDevice;

  /// No description provided for @problemSetAgain.
  ///
  /// In en, this message translates to:
  /// **'Send again'**
  String get problemSetAgain;

  /// No description provided for @diagSave.
  ///
  /// In en, this message translates to:
  /// **'Save diagnostic file …'**
  String get diagSave;

  /// No description provided for @diagSaved.
  ///
  /// In en, this message translates to:
  /// **'Diagnostic file saved: {path}'**
  String diagSaved(String path);

  /// No description provided for @diagCopied.
  ///
  /// In en, this message translates to:
  /// **'No folder to save to. The diagnostics were copied to the clipboard.'**
  String get diagCopied;

  /// No description provided for @factIp.
  ///
  /// In en, this message translates to:
  /// **'IP address'**
  String get factIp;

  /// No description provided for @factParameter.
  ///
  /// In en, this message translates to:
  /// **'Setting'**
  String get factParameter;

  /// No description provided for @factRequested.
  ///
  /// In en, this message translates to:
  /// **'Sent'**
  String get factRequested;

  /// No description provided for @factDeviceValue.
  ///
  /// In en, this message translates to:
  /// **'Amp reports'**
  String get factDeviceValue;

  /// No description provided for @factRange.
  ///
  /// In en, this message translates to:
  /// **'Allowed'**
  String get factRange;

  /// No description provided for @factAttempts.
  ///
  /// In en, this message translates to:
  /// **'Attempts'**
  String get factAttempts;

  /// No description provided for @factFirmware.
  ///
  /// In en, this message translates to:
  /// **'Firmware'**
  String get factFirmware;

  /// No description provided for @factFields.
  ///
  /// In en, this message translates to:
  /// **'Fields'**
  String get factFields;

  /// No description provided for @factSlot.
  ///
  /// In en, this message translates to:
  /// **'Memory slot'**
  String get factSlot;

  /// No description provided for @factCount.
  ///
  /// In en, this message translates to:
  /// **'Count'**
  String get factCount;

  /// No description provided for @factAmps.
  ///
  /// In en, this message translates to:
  /// **'Amps'**
  String get factAmps;

  /// No description provided for @factStatusCode.
  ///
  /// In en, this message translates to:
  /// **'Status code'**
  String get factStatusCode;

  /// No description provided for @factOn.
  ///
  /// In en, this message translates to:
  /// **'on'**
  String get factOn;

  /// No description provided for @factOff.
  ///
  /// In en, this message translates to:
  /// **'off'**
  String get factOff;

  /// No description provided for @eqComputed.
  ///
  /// In en, this message translates to:
  /// **'computed, not measured · 48 kHz'**
  String get eqComputed;

  /// No description provided for @eqComputedShort.
  ///
  /// In en, this message translates to:
  /// **'computed'**
  String get eqComputedShort;

  /// No description provided for @eqViewPhase.
  ///
  /// In en, this message translates to:
  /// **'Phase'**
  String get eqViewPhase;

  /// No description provided for @eqViewGroupDelay.
  ///
  /// In en, this message translates to:
  /// **'Group delay'**
  String get eqViewGroupDelay;

  /// No description provided for @eqBypass.
  ///
  /// In en, this message translates to:
  /// **'Bypass filters'**
  String get eqBypass;

  /// No description provided for @eqRange.
  ///
  /// In en, this message translates to:
  /// **'Range ±{db} dB'**
  String eqRange(int db);

  /// No description provided for @eqZoomReset.
  ///
  /// In en, this message translates to:
  /// **'Reset zoom'**
  String get eqZoomReset;

  /// No description provided for @eqHpShort.
  ///
  /// In en, this message translates to:
  /// **'HP'**
  String get eqHpShort;

  /// No description provided for @eqLpShort.
  ///
  /// In en, this message translates to:
  /// **'LP'**
  String get eqLpShort;

  /// No description provided for @eqType.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get eqType;

  /// No description provided for @eqFreq.
  ///
  /// In en, this message translates to:
  /// **'Frequency'**
  String get eqFreq;

  /// No description provided for @eqGain.
  ///
  /// In en, this message translates to:
  /// **'Gain'**
  String get eqGain;

  /// No description provided for @eqQ.
  ///
  /// In en, this message translates to:
  /// **'Q'**
  String get eqQ;

  /// No description provided for @eqNotInModel.
  ///
  /// In en, this message translates to:
  /// **'No effect in the computed curve for this type (effect in the amp not yet checked)'**
  String get eqNotInModel;

  /// No description provided for @eqFamilyButterworth.
  ///
  /// In en, this message translates to:
  /// **'Butterworth'**
  String get eqFamilyButterworth;

  /// No description provided for @eqFamilyBessel.
  ///
  /// In en, this message translates to:
  /// **'Bessel'**
  String get eqFamilyBessel;

  /// No description provided for @eqFamilyLr.
  ///
  /// In en, this message translates to:
  /// **'Linkwitz-Riley'**
  String get eqFamilyLr;

  /// No description provided for @eqPassName.
  ///
  /// In en, this message translates to:
  /// **'{family} {slope} dB/oct'**
  String eqPassName(String family, int slope);

  /// No description provided for @eqPassShort.
  ///
  /// In en, this message translates to:
  /// **'{family} {slope}'**
  String eqPassShort(String family, int slope);

  /// No description provided for @eqPeqPeaking.
  ///
  /// In en, this message translates to:
  /// **'Peaking'**
  String get eqPeqPeaking;

  /// No description provided for @eqPeqLowShelf.
  ///
  /// In en, this message translates to:
  /// **'Low shelf'**
  String get eqPeqLowShelf;

  /// No description provided for @eqPeqHighShelf.
  ///
  /// In en, this message translates to:
  /// **'High shelf'**
  String get eqPeqHighShelf;

  /// No description provided for @eqPeqAllpass1.
  ///
  /// In en, this message translates to:
  /// **'Allpass 1st order'**
  String get eqPeqAllpass1;

  /// No description provided for @eqPeqAllpass2.
  ///
  /// In en, this message translates to:
  /// **'Allpass 2nd order'**
  String get eqPeqAllpass2;

  /// No description provided for @eqPeqGenericLow.
  ///
  /// In en, this message translates to:
  /// **'Low-pass (Q)'**
  String get eqPeqGenericLow;

  /// No description provided for @eqPeqGenericHigh.
  ///
  /// In en, this message translates to:
  /// **'High-pass (Q)'**
  String get eqPeqGenericHigh;

  /// No description provided for @eqPeqBwLow.
  ///
  /// In en, this message translates to:
  /// **'Butterworth low-pass'**
  String get eqPeqBwLow;

  /// No description provided for @eqPeqBwHigh.
  ///
  /// In en, this message translates to:
  /// **'Butterworth high-pass'**
  String get eqPeqBwHigh;

  /// No description provided for @eqPeqBesselLow.
  ///
  /// In en, this message translates to:
  /// **'Bessel low-pass'**
  String get eqPeqBesselLow;

  /// No description provided for @eqPeqBesselHigh.
  ///
  /// In en, this message translates to:
  /// **'Bessel high-pass'**
  String get eqPeqBesselHigh;

  /// No description provided for @eqDeviating.
  ///
  /// In en, this message translates to:
  /// **'Sent {set} · amp keeps {amp}'**
  String eqDeviating(String set, String amp);

  /// No description provided for @eqUnknown.
  ///
  /// In en, this message translates to:
  /// **'not read yet'**
  String get eqUnknown;

  /// No description provided for @eqAb.
  ///
  /// In en, this message translates to:
  /// **'A/B'**
  String get eqAb;

  /// No description provided for @eqAbStartTip.
  ///
  /// In en, this message translates to:
  /// **'Compare two band sets: B starts as a copy of A'**
  String get eqAbStartTip;

  /// No description provided for @eqAbSwitch.
  ///
  /// In en, this message translates to:
  /// **'Switch to {name}'**
  String eqAbSwitch(String name);

  /// No description provided for @eqAbKeep.
  ///
  /// In en, this message translates to:
  /// **'Keep {name}'**
  String eqAbKeep(String name);

  /// No description provided for @eqAbHint.
  ///
  /// In en, this message translates to:
  /// **'{name} is on the amp. Switching writes the bands one after the other and reads them back; it is not click-free.'**
  String eqAbHint(String name);

  /// No description provided for @eqCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy EQ'**
  String get eqCopy;

  /// No description provided for @eqPaste.
  ///
  /// In en, this message translates to:
  /// **'Paste EQ'**
  String get eqPaste;

  /// No description provided for @eqCopied.
  ///
  /// In en, this message translates to:
  /// **'EQ of {source} copied'**
  String eqCopied(String source);

  /// No description provided for @eqPasteTitle.
  ///
  /// In en, this message translates to:
  /// **'Paste EQ from {source}?'**
  String eqPasteTitle(String source);

  /// No description provided for @eqPasteBody.
  ///
  /// In en, this message translates to:
  /// **'{count} bands of {target} will be written and read back.'**
  String eqPasteBody(int count, String target);

  /// No description provided for @eqPasteHpLp.
  ///
  /// In en, this message translates to:
  /// **'Include crossover (high-pass and low-pass)'**
  String get eqPasteHpLp;

  /// No description provided for @eqPasteNothing.
  ///
  /// In en, this message translates to:
  /// **'The bands are already the same.'**
  String get eqPasteNothing;

  /// No description provided for @eqPasteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Paste'**
  String get eqPasteConfirm;

  /// No description provided for @eqEditValues.
  ///
  /// In en, this message translates to:
  /// **'Enter values'**
  String get eqEditValues;

  /// No description provided for @eqGraphSemantics.
  ///
  /// In en, this message translates to:
  /// **'EQ curve of {channel}, computed, {count} bands active'**
  String eqGraphSemantics(String channel, int count);

  /// No description provided for @eqHandleSemantics.
  ///
  /// In en, this message translates to:
  /// **'{band}, {value}, {state}'**
  String eqHandleSemantics(String band, String value, String state);

  /// No description provided for @eqResponse.
  ///
  /// In en, this message translates to:
  /// **'Frequency response'**
  String get eqResponse;

  /// No description provided for @blockNoiseGate.
  ///
  /// In en, this message translates to:
  /// **'Gate'**
  String get blockNoiseGate;

  /// No description provided for @blockDynamicEq.
  ///
  /// In en, this message translates to:
  /// **'Dyn. EQ'**
  String get blockDynamicEq;

  /// No description provided for @rangesPlaceholder.
  ///
  /// In en, this message translates to:
  /// **'Value ranges not yet checked on an amp.'**
  String get rangesPlaceholder;

  /// No description provided for @limiterActive.
  ///
  /// In en, this message translates to:
  /// **'on'**
  String get limiterActive;

  /// No description provided for @limiterBypassed.
  ///
  /// In en, this message translates to:
  /// **'off'**
  String get limiterBypassed;

  /// No description provided for @limiterThresholdVrms.
  ///
  /// In en, this message translates to:
  /// **'Threshold'**
  String get limiterThresholdVrms;

  /// No description provided for @limiterThresholdVp.
  ///
  /// In en, this message translates to:
  /// **'Threshold'**
  String get limiterThresholdVp;

  /// No description provided for @limiterAuto.
  ///
  /// In en, this message translates to:
  /// **'Auto'**
  String get limiterAuto;

  /// No description provided for @limiterAttack.
  ///
  /// In en, this message translates to:
  /// **'Attack'**
  String get limiterAttack;

  /// No description provided for @limiterRelease.
  ///
  /// In en, this message translates to:
  /// **'Release'**
  String get limiterRelease;

  /// No description provided for @limiterHold.
  ///
  /// In en, this message translates to:
  /// **'Hold'**
  String get limiterHold;

  /// No description provided for @limiterDecay.
  ///
  /// In en, this message translates to:
  /// **'Decay'**
  String get limiterDecay;

  /// No description provided for @limiterAutoNote.
  ///
  /// In en, this message translates to:
  /// **'Auto sets attack {attack} ms and release {release} × attack; both are locked while auto is on.'**
  String limiterAutoNote(int attack, int release);

  /// No description provided for @limiterPeakOvershoot.
  ///
  /// In en, this message translates to:
  /// **'May let through up to about 2 dB more than set (not yet checked on an amp). Use the RMS limiter as the main protection.'**
  String get limiterPeakOvershoot;

  /// No description provided for @peakUnverifiedText.
  ///
  /// In en, this message translates to:
  /// **'The amp cannot prove that this peak threshold is live in the DSP (after a scene recall, import or power-up). Write it again, or confirm after measuring.'**
  String get peakUnverifiedText;

  /// No description provided for @peakWriteAgain.
  ///
  /// In en, this message translates to:
  /// **'Write again'**
  String get peakWriteAgain;

  /// No description provided for @peakMeasured.
  ///
  /// In en, this message translates to:
  /// **'Measured, fine'**
  String get peakMeasured;

  /// No description provided for @limiterReduction.
  ///
  /// In en, this message translates to:
  /// **'Gain reduction'**
  String get limiterReduction;

  /// No description provided for @limiterReductionSemantics.
  ///
  /// In en, this message translates to:
  /// **'Gain reduction, {value}, {state}'**
  String limiterReductionSemantics(String value, String state);

  /// No description provided for @limiting.
  ///
  /// In en, this message translates to:
  /// **'limiting'**
  String get limiting;

  /// No description provided for @notLimiting.
  ///
  /// In en, this message translates to:
  /// **'not limiting'**
  String get notLimiting;

  /// No description provided for @limiterReducing.
  ///
  /// In en, this message translates to:
  /// **'Limiter reducing · {value}'**
  String limiterReducing(String value);

  /// No description provided for @noiseGateThreshold.
  ///
  /// In en, this message translates to:
  /// **'Threshold'**
  String get noiseGateThreshold;

  /// No description provided for @noiseGateFixed.
  ///
  /// In en, this message translates to:
  /// **'Threshold and times are fixed in the amp, threshold about −84 dBFS (not yet checked on an amp). Cannot be set on this amp.'**
  String get noiseGateFixed;

  /// No description provided for @outputMode.
  ///
  /// In en, this message translates to:
  /// **'Output mode'**
  String get outputMode;

  /// No description provided for @outputLoad.
  ///
  /// In en, this message translates to:
  /// **'Nominal impedance'**
  String get outputLoad;

  /// No description provided for @outputModeDone.
  ///
  /// In en, this message translates to:
  /// **'Output mode set and read back'**
  String get outputModeDone;

  /// No description provided for @outputModeFailed.
  ///
  /// In en, this message translates to:
  /// **'Output mode not confirmed: {reason}'**
  String outputModeFailed(String reason);

  /// No description provided for @deqBand.
  ///
  /// In en, this message translates to:
  /// **'Band {n}'**
  String deqBand(int n);

  /// No description provided for @deqUnconfirmed.
  ///
  /// In en, this message translates to:
  /// **'Not yet checked on an amp: the amp stores these values, but what they do is unknown. Points and crossovers are shown raw.'**
  String get deqUnconfirmed;

  /// No description provided for @deqPoints.
  ///
  /// In en, this message translates to:
  /// **'Points'**
  String get deqPoints;

  /// No description provided for @deqCrossovers.
  ///
  /// In en, this message translates to:
  /// **'Crossovers (read only)'**
  String get deqCrossovers;

  /// No description provided for @deqRelease.
  ///
  /// In en, this message translates to:
  /// **'Release'**
  String get deqRelease;

  /// No description provided for @deqKnee.
  ///
  /// In en, this message translates to:
  /// **'Knee'**
  String get deqKnee;

  /// No description provided for @deviceSegment.
  ///
  /// In en, this message translates to:
  /// **'Amp'**
  String get deviceSegment;

  /// No description provided for @rotaryLock.
  ///
  /// In en, this message translates to:
  /// **'Rotary lock'**
  String get rotaryLock;

  /// No description provided for @ampField.
  ///
  /// In en, this message translates to:
  /// **'{amp} {field}'**
  String ampField(String amp, String field);

  /// No description provided for @deviceNotControllable.
  ///
  /// In en, this message translates to:
  /// **'The amp cannot be changed right now (offline, locked or still connecting).'**
  String get deviceNotControllable;

  /// No description provided for @identifyTitle.
  ///
  /// In en, this message translates to:
  /// **'Identify'**
  String get identifyTitle;

  /// No description provided for @identifyStart.
  ///
  /// In en, this message translates to:
  /// **'Let the amp blink'**
  String get identifyStart;

  /// No description provided for @identifyStop.
  ///
  /// In en, this message translates to:
  /// **'Stop blinking'**
  String get identifyStop;

  /// No description provided for @identifyOn.
  ///
  /// In en, this message translates to:
  /// **'blinking'**
  String get identifyOn;

  /// No description provided for @identifyOnFor.
  ///
  /// In en, this message translates to:
  /// **'blinking · off after {seconds} s'**
  String identifyOnFor(int seconds);

  /// No description provided for @identifySemantics.
  ///
  /// In en, this message translates to:
  /// **'Identify {amp}, {status}'**
  String identifySemantics(String amp, String status);

  /// No description provided for @identifyFailed.
  ///
  /// In en, this message translates to:
  /// **'The amp did not confirm identify.'**
  String get identifyFailed;

  /// No description provided for @deviceInfoTitle.
  ///
  /// In en, this message translates to:
  /// **'Amp info'**
  String get deviceInfoTitle;

  /// No description provided for @deviceSerial.
  ///
  /// In en, this message translates to:
  /// **'Serial number'**
  String get deviceSerial;

  /// No description provided for @deviceSerialUnset.
  ///
  /// In en, this message translates to:
  /// **'not set'**
  String get deviceSerialUnset;

  /// No description provided for @deviceRunTime.
  ///
  /// In en, this message translates to:
  /// **'Operating hours'**
  String get deviceRunTime;

  /// No description provided for @deviceMac.
  ///
  /// In en, this message translates to:
  /// **'MAC'**
  String get deviceMac;

  /// No description provided for @readAgain.
  ///
  /// In en, this message translates to:
  /// **'Read again'**
  String get readAgain;

  /// No description provided for @deviceInfoFailed.
  ///
  /// In en, this message translates to:
  /// **'Amp info could not be read.'**
  String get deviceInfoFailed;

  /// No description provided for @evFirLoaded.
  ///
  /// In en, this message translates to:
  /// **'FIR loaded'**
  String get evFirLoaded;

  /// No description provided for @evFirRemoved.
  ///
  /// In en, this message translates to:
  /// **'FIR removed'**
  String get evFirRemoved;

  /// No description provided for @evFirFailed.
  ///
  /// In en, this message translates to:
  /// **'FIR transfer failed'**
  String get evFirFailed;

  /// No description provided for @firNone.
  ///
  /// In en, this message translates to:
  /// **'No FIR (pass-through)'**
  String get firNone;

  /// No description provided for @firUnknown.
  ///
  /// In en, this message translates to:
  /// **'Not read yet'**
  String get firUnknown;

  /// No description provided for @firTaps.
  ///
  /// In en, this message translates to:
  /// **'{taps} taps · {ms} ms at 48 kHz (assumed)'**
  String firTaps(int taps, String ms);

  /// No description provided for @firBypassedHint.
  ///
  /// In en, this message translates to:
  /// **'Off: the loaded FIR has no effect until you switch it on.'**
  String get firBypassedHint;

  /// No description provided for @firLoadFile.
  ///
  /// In en, this message translates to:
  /// **'Load file…'**
  String get firLoadFile;

  /// No description provided for @firRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get firRemove;

  /// No description provided for @firReadBack.
  ///
  /// In en, this message translates to:
  /// **'Read back'**
  String get firReadBack;

  /// No description provided for @firRestore.
  ///
  /// In en, this message translates to:
  /// **'Load previous: {name}'**
  String firRestore(String name);

  /// No description provided for @firReading.
  ///
  /// In en, this message translates to:
  /// **'Reading the FIR from the amp…'**
  String get firReading;

  /// No description provided for @firLoading.
  ///
  /// In en, this message translates to:
  /// **'Sending the FIR, then reading it back…'**
  String get firLoading;

  /// No description provided for @firRemoving.
  ///
  /// In en, this message translates to:
  /// **'Resetting to pass-through, then reading it back…'**
  String get firRemoving;

  /// No description provided for @firMutedDuring.
  ///
  /// In en, this message translates to:
  /// **'output muted during the transfer'**
  String get firMutedDuring;

  /// No description provided for @firResultRemoved.
  ///
  /// In en, this message translates to:
  /// **'Removed and read back: pass-through.'**
  String get firResultRemoved;

  /// No description provided for @firResend.
  ///
  /// In en, this message translates to:
  /// **'Send again'**
  String get firResend;

  /// No description provided for @firFileHelp.
  ///
  /// In en, this message translates to:
  /// **'Text or CSV: one coefficient per line or separated by commas, up to 512 values.'**
  String get firFileHelp;

  /// No description provided for @firFileError.
  ///
  /// In en, this message translates to:
  /// **'{file} cannot be loaded'**
  String firFileError(String file);

  /// No description provided for @firFileDetail.
  ///
  /// In en, this message translates to:
  /// **'Details: {reason}'**
  String firFileDetail(String reason);

  /// No description provided for @firExcelHint.
  ///
  /// In en, this message translates to:
  /// **'Excel files cannot be read yet. Save the sheet as CSV (one column of coefficients) and load that file.'**
  String get firExcelHint;

  /// No description provided for @firConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Load FIR into {channel}?'**
  String firConfirmTitle(String channel);

  /// No description provided for @firConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'{device} · {channel}. The FIR in the amp is replaced; scenes do not change it.'**
  String firConfirmBody(String device, String channel);

  /// No description provided for @firNameInvalid.
  ///
  /// In en, this message translates to:
  /// **'Letters, digits and plain characters only, at most 32'**
  String get firNameInvalid;

  /// No description provided for @firValues.
  ///
  /// In en, this message translates to:
  /// **'{count} values'**
  String firValues(int count);

  /// No description provided for @firPadded.
  ///
  /// In en, this message translates to:
  /// **'{count} values, filled up to 512 with zeros'**
  String firPadded(int count);

  /// No description provided for @firMuteDuring.
  ///
  /// In en, this message translates to:
  /// **'Mute the output during the transfer'**
  String get firMuteDuring;

  /// No description provided for @firConfirmLoad.
  ///
  /// In en, this message translates to:
  /// **'Load'**
  String get firConfirmLoad;

  /// No description provided for @firRemoveTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove FIR from {channel}?'**
  String firRemoveTitle(String channel);

  /// No description provided for @firRemoveBody.
  ///
  /// In en, this message translates to:
  /// **'{device} · {channel}. The output is reset to pass-through (no FIR).'**
  String firRemoveBody(String device, String channel);

  /// No description provided for @firRestoreTitle.
  ///
  /// In en, this message translates to:
  /// **'Load previous FIR into {channel}?'**
  String firRestoreTitle(String channel);

  /// No description provided for @firComputed.
  ///
  /// In en, this message translates to:
  /// **'Computed, not measured'**
  String get firComputed;

  /// No description provided for @firStillBypassed.
  ///
  /// In en, this message translates to:
  /// **'The FIR is still off. Switch it on to hear it.'**
  String get firStillBypassed;

  /// No description provided for @networkTitle.
  ///
  /// In en, this message translates to:
  /// **'Network'**
  String get networkTitle;

  /// No description provided for @networkModeLabel.
  ///
  /// In en, this message translates to:
  /// **'Address mode'**
  String get networkModeLabel;

  /// No description provided for @networkModeDhcp.
  ///
  /// In en, this message translates to:
  /// **'DHCP (automatic)'**
  String get networkModeDhcp;

  /// No description provided for @networkModeStatic.
  ///
  /// In en, this message translates to:
  /// **'Static'**
  String get networkModeStatic;

  /// No description provided for @networkModeUnknown.
  ///
  /// In en, this message translates to:
  /// **'Unknown ({code})'**
  String networkModeUnknown(int code);

  /// No description provided for @networkIp.
  ///
  /// In en, this message translates to:
  /// **'IP address'**
  String get networkIp;

  /// No description provided for @networkMask.
  ///
  /// In en, this message translates to:
  /// **'Subnet mask'**
  String get networkMask;

  /// No description provided for @networkGateway.
  ///
  /// In en, this message translates to:
  /// **'Gateway'**
  String get networkGateway;

  /// No description provided for @networkEdit.
  ///
  /// In en, this message translates to:
  /// **'Change network …'**
  String get networkEdit;

  /// No description provided for @networkReadFailed.
  ///
  /// In en, this message translates to:
  /// **'The network setup could not be read. Changing it needs the current setup as the way back.'**
  String get networkReadFailed;

  /// No description provided for @networkIpProblemNote.
  ///
  /// In en, this message translates to:
  /// **'The amp reports an IP problem: its address does not fit the network.'**
  String get networkIpProblemNote;

  /// No description provided for @networkDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Network setup · {amp}'**
  String networkDialogTitle(String amp);

  /// No description provided for @networkDhcpNote.
  ///
  /// In en, this message translates to:
  /// **'The DHCP server of the network assigns the address. Without one the amp may be at 169.254.x.x (not yet checked on an amp).'**
  String get networkDhcpNote;

  /// No description provided for @networkGatewayHint.
  ///
  /// In en, this message translates to:
  /// **'0.0.0.0 = no gateway'**
  String get networkGatewayHint;

  /// No description provided for @networkErrInvalid.
  ///
  /// In en, this message translates to:
  /// **'Not an IPv4 address (four numbers 0–255)'**
  String get networkErrInvalid;

  /// No description provided for @networkErrMask.
  ///
  /// In en, this message translates to:
  /// **'Not a usable subnet mask'**
  String get networkErrMask;

  /// No description provided for @networkErrNetOrBroadcast.
  ///
  /// In en, this message translates to:
  /// **'Network or broadcast address of this subnet'**
  String get networkErrNetOrBroadcast;

  /// No description provided for @networkErrReserved.
  ///
  /// In en, this message translates to:
  /// **'This address cannot be used for a device'**
  String get networkErrReserved;

  /// No description provided for @networkErrGatewayOutside.
  ///
  /// In en, this message translates to:
  /// **'The gateway is outside the subnet'**
  String get networkErrGatewayOutside;

  /// No description provided for @networkErrGatewaySelf.
  ///
  /// In en, this message translates to:
  /// **'The gateway is the amp\'s own address'**
  String get networkErrGatewaySelf;

  /// No description provided for @networkErrInUse.
  ///
  /// In en, this message translates to:
  /// **'Already used by {amp}'**
  String networkErrInUse(String amp);

  /// No description provided for @networkSubnetWarning.
  ///
  /// In en, this message translates to:
  /// **'This computer has no address in this subnet. The app may not reach the amp afterwards; it then sends the current setup back.'**
  String get networkSubnetWarning;

  /// No description provided for @networkUnchanged.
  ///
  /// In en, this message translates to:
  /// **'This is the current setup.'**
  String get networkUnchanged;

  /// No description provided for @networkNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get networkNext;

  /// No description provided for @networkBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get networkBack;

  /// No description provided for @networkConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Change the network of {amp}?'**
  String networkConfirmTitle(String amp);

  /// No description provided for @networkNow.
  ///
  /// In en, this message translates to:
  /// **'Now'**
  String get networkNow;

  /// No description provided for @networkNew.
  ///
  /// In en, this message translates to:
  /// **'New'**
  String get networkNew;

  /// No description provided for @networkUnknown.
  ///
  /// In en, this message translates to:
  /// **'current setup unknown'**
  String get networkUnknown;

  /// No description provided for @networkConfirmLoss.
  ///
  /// In en, this message translates to:
  /// **'The connection to the amp drops for a moment. The app then opens it at its new address.'**
  String get networkConfirmLoss;

  /// No description provided for @networkConfirmOthers.
  ///
  /// In en, this message translates to:
  /// **'Other control software has to find the amp at its new address.'**
  String get networkConfirmOthers;

  /// No description provided for @networkConfirmWayBack.
  ///
  /// In en, this message translates to:
  /// **'If the amp does not answer there within {seconds} s, the app sends the old setup back.'**
  String networkConfirmWayBack(int seconds);

  /// No description provided for @networkConfirmUnconfirmed.
  ///
  /// In en, this message translates to:
  /// **'Not yet checked on an amp: whether it takes the setup at once or only after a restart.'**
  String get networkConfirmUnconfirmed;

  /// No description provided for @networkNoWayBack.
  ///
  /// In en, this message translates to:
  /// **'The current setup is not known, so the app cannot go back to it automatically.'**
  String get networkNoWayBack;

  /// No description provided for @networkDhcpLater.
  ///
  /// In en, this message translates to:
  /// **'With DHCP the amp may get another address later; the discovery list then shows it under the new address.'**
  String get networkDhcpLater;

  /// No description provided for @networkApply.
  ///
  /// In en, this message translates to:
  /// **'Change network'**
  String get networkApply;

  /// No description provided for @networkNewAddress.
  ///
  /// In en, this message translates to:
  /// **'its new address'**
  String get networkNewAddress;

  /// No description provided for @networkPhaseWaiting.
  ///
  /// In en, this message translates to:
  /// **'Sent. Waiting for the amp at {address} …'**
  String networkPhaseWaiting(String address);

  /// No description provided for @networkPhaseVerifying.
  ///
  /// In en, this message translates to:
  /// **'Found. Reading the setup back …'**
  String get networkPhaseVerifying;

  /// No description provided for @networkPhaseReverting.
  ///
  /// In en, this message translates to:
  /// **'Not found at the new address. Sending the previous setup back …'**
  String get networkPhaseReverting;

  /// No description provided for @networkPhaseSearching.
  ///
  /// In en, this message translates to:
  /// **'Looking for the amp …'**
  String get networkPhaseSearching;

  /// No description provided for @networkAppliedTitle.
  ///
  /// In en, this message translates to:
  /// **'Network changed'**
  String get networkAppliedTitle;

  /// No description provided for @networkAppliedBody.
  ///
  /// In en, this message translates to:
  /// **'The amp answers at {host} and reports the new setup.'**
  String networkAppliedBody(String host);

  /// No description provided for @networkUnverifiedTitle.
  ///
  /// In en, this message translates to:
  /// **'Network changed, not read back'**
  String get networkUnverifiedTitle;

  /// No description provided for @networkUnverifiedBody.
  ///
  /// In en, this message translates to:
  /// **'The amp answers at {host}, but its setup could not be read back or differs. Check it on the amp page.'**
  String networkUnverifiedBody(String host);

  /// No description provided for @networkFoundTitle.
  ///
  /// In en, this message translates to:
  /// **'Amp found at its new address'**
  String get networkFoundTitle;

  /// No description provided for @networkFoundBody.
  ///
  /// In en, this message translates to:
  /// **'The amp answers at {host}. Open it to work with it.'**
  String networkFoundBody(String host);

  /// No description provided for @networkRevertedTitle.
  ///
  /// In en, this message translates to:
  /// **'Previous setup sent back'**
  String get networkRevertedTitle;

  /// No description provided for @networkRevertedBody.
  ///
  /// In en, this message translates to:
  /// **'The amp did not answer at the new address. The app sent the previous setup back; the amp answers at {host} again.'**
  String networkRevertedBody(String host);

  /// No description provided for @networkNotFoundTitle.
  ///
  /// In en, this message translates to:
  /// **'Amp not found'**
  String get networkNotFoundTitle;

  /// No description provided for @networkNotFoundBody.
  ///
  /// In en, this message translates to:
  /// **'The amp answers neither at the new nor at the old address. It may take a setup only after a restart (not yet checked on an amp). Restart the amp, then search again.'**
  String get networkNotFoundBody;

  /// No description provided for @networkNotFoundNoWayBack.
  ///
  /// In en, this message translates to:
  /// **'The amp does not answer at the new address. It may take a setup only after a restart (not yet checked on an amp). Restart the amp, then search again.'**
  String get networkNotFoundNoWayBack;

  /// No description provided for @networkFailedTitle.
  ///
  /// In en, this message translates to:
  /// **'Nothing sent'**
  String get networkFailedTitle;

  /// No description provided for @networkSearchAgain.
  ///
  /// In en, this message translates to:
  /// **'Search again'**
  String get networkSearchAgain;

  /// No description provided for @networkOpenAmp.
  ///
  /// In en, this message translates to:
  /// **'Open amp'**
  String get networkOpenAmp;

  /// No description provided for @discoverySetupNetwork.
  ///
  /// In en, this message translates to:
  /// **'Set up network …'**
  String get discoverySetupNetwork;

  /// No description provided for @evNetworkChanged.
  ///
  /// In en, this message translates to:
  /// **'Network setup changed'**
  String get evNetworkChanged;

  /// No description provided for @evNetworkReverted.
  ///
  /// In en, this message translates to:
  /// **'Previous network setup sent back'**
  String get evNetworkReverted;

  /// No description provided for @evNetworkNotFound.
  ///
  /// In en, this message translates to:
  /// **'Amp not found after network change'**
  String get evNetworkNotFound;

  /// No description provided for @evHostMoved.
  ///
  /// In en, this message translates to:
  /// **'Amp moved to another address'**
  String get evHostMoved;

  /// No description provided for @groupTagSemantics.
  ///
  /// In en, this message translates to:
  /// **'Group {name}'**
  String groupTagSemantics(String name);

  /// No description provided for @memberConfirmed.
  ///
  /// In en, this message translates to:
  /// **'confirmed'**
  String get memberConfirmed;

  /// No description provided for @memberSending.
  ///
  /// In en, this message translates to:
  /// **'sending'**
  String get memberSending;

  /// No description provided for @memberDeviatingValues.
  ///
  /// In en, this message translates to:
  /// **'differs · sent {set} / amp {device} dB'**
  String memberDeviatingValues(String set, String device);

  /// No description provided for @memberDeviating.
  ///
  /// In en, this message translates to:
  /// **'deviating'**
  String get memberDeviating;

  /// No description provided for @memberFailed.
  ///
  /// In en, this message translates to:
  /// **'not reached'**
  String get memberFailed;

  /// No description provided for @memberOffline.
  ///
  /// In en, this message translates to:
  /// **'offline · nothing sent'**
  String get memberOffline;

  /// No description provided for @memberClamped.
  ///
  /// In en, this message translates to:
  /// **'at range end'**
  String get memberClamped;

  /// No description provided for @groupNewTitle.
  ///
  /// In en, this message translates to:
  /// **'New group'**
  String get groupNewTitle;

  /// No description provided for @groupNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get groupNameLabel;

  /// No description provided for @groupCreate.
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get groupCreate;

  /// No description provided for @groupMoveTitle.
  ///
  /// In en, this message translates to:
  /// **'Move channels to this group?'**
  String get groupMoveTitle;

  /// No description provided for @groupMoveBody.
  ///
  /// In en, this message translates to:
  /// **'A channel can be in one group only. These channels leave their group: {list}.'**
  String groupMoveBody(String list);

  /// No description provided for @groupMove.
  ///
  /// In en, this message translates to:
  /// **'Move'**
  String get groupMove;

  /// No description provided for @groupDefaultName.
  ///
  /// In en, this message translates to:
  /// **'Group {n}'**
  String groupDefaultName(int n);

  /// No description provided for @groupsEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No groups yet'**
  String get groupsEmptyTitle;

  /// No description provided for @groupsEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Groups move several channels together, across amps. Select channels on the overview or take a suggestion below.'**
  String get groupsEmptyBody;

  /// No description provided for @groupMembersOnAmps.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{no channels} =1{1 channel} other{{count} channels}} on {amps, plural, =0{no amp} =1{1 amp} other{{amps} amps}}'**
  String groupMembersOnAmps(int count, int amps);

  /// No description provided for @groupsSelectOnOverview.
  ///
  /// In en, this message translates to:
  /// **'Select channels on the overview'**
  String get groupsSelectOnOverview;

  /// No description provided for @groupNewEmpty.
  ///
  /// In en, this message translates to:
  /// **'New empty group'**
  String get groupNewEmpty;

  /// No description provided for @groupsSuggested.
  ///
  /// In en, this message translates to:
  /// **'Suggested from channel names'**
  String get groupsSuggested;

  /// No description provided for @groupDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete group'**
  String get groupDelete;

  /// No description provided for @groupDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete group “{name}”?'**
  String groupDeleteTitle(String name);

  /// No description provided for @groupDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'{names} keep their current values on the amp, including level and the group EQ bands. Only the shared control goes away.'**
  String groupDeleteBody(String names);

  /// No description provided for @groupLevel.
  ///
  /// In en, this message translates to:
  /// **'Group level'**
  String get groupLevel;

  /// No description provided for @groupLevelSemantics.
  ///
  /// In en, this message translates to:
  /// **'{name} group level, relative'**
  String groupLevelSemantics(String name);

  /// No description provided for @groupMuteSemantics.
  ///
  /// In en, this message translates to:
  /// **'{name} group mute'**
  String groupMuteSemantics(String name);

  /// No description provided for @groupFaderSemantics.
  ///
  /// In en, this message translates to:
  /// **'{name} group fader, relative'**
  String groupFaderSemantics(String name);

  /// No description provided for @groupClamped.
  ///
  /// In en, this message translates to:
  /// **'At the end of its level range, difference not kept: {list}'**
  String groupClamped(String list);

  /// No description provided for @groupMuteMixed.
  ///
  /// In en, this message translates to:
  /// **'some muted'**
  String get groupMuteMixed;

  /// No description provided for @groupRetryAll.
  ///
  /// In en, this message translates to:
  /// **'Retry all ({count})'**
  String groupRetryAll(int count);

  /// No description provided for @groupRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get groupRetry;

  /// No description provided for @groupNoMembers.
  ///
  /// In en, this message translates to:
  /// **'No channels yet. “Add channels …” picks them on the overview.'**
  String get groupNoMembers;

  /// No description provided for @groupNoMembersShort.
  ///
  /// In en, this message translates to:
  /// **'No channels yet.'**
  String get groupNoMembersShort;

  /// No description provided for @groupMemberRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove {name} from the group'**
  String groupMemberRemove(String name);

  /// No description provided for @groupAddChannels.
  ///
  /// In en, this message translates to:
  /// **'Add channels …'**
  String get groupAddChannels;

  /// No description provided for @groupEq.
  ///
  /// In en, this message translates to:
  /// **'Group EQ'**
  String get groupEq;

  /// No description provided for @groupEqReserve.
  ///
  /// In en, this message translates to:
  /// **'Choose bands'**
  String get groupEqReserve;

  /// No description provided for @groupConflictInUse.
  ///
  /// In en, this message translates to:
  /// **'{name}: band {slot} is in use ({value}).'**
  String groupConflictInUse(String name, int slot, String value);

  /// No description provided for @groupConflictOtherGroup.
  ///
  /// In en, this message translates to:
  /// **'{name}: band {slot} belongs to group “{group}”.'**
  String groupConflictOtherGroup(String name, int slot, String group);

  /// No description provided for @groupTakeOver.
  ///
  /// In en, this message translates to:
  /// **'Take over'**
  String get groupTakeOver;

  /// No description provided for @groupTakeOverTitle.
  ///
  /// In en, this message translates to:
  /// **'Take over band for the group?'**
  String get groupTakeOverTitle;

  /// No description provided for @groupTakeOverBody.
  ///
  /// In en, this message translates to:
  /// **'Band {slot} of {name} is now: {value}. The group “{group}” will write its own value there; the old value is overwritten.'**
  String groupTakeOverBody(String name, int slot, String value, String group);

  /// No description provided for @groupLeaveOut.
  ///
  /// In en, this message translates to:
  /// **'Leave out of group EQ'**
  String get groupLeaveOut;

  /// No description provided for @groupTakeBackIn.
  ///
  /// In en, this message translates to:
  /// **'Take back in'**
  String get groupTakeBackIn;

  /// No description provided for @groupChooseTitle.
  ///
  /// In en, this message translates to:
  /// **'Bands for the group EQ'**
  String get groupChooseTitle;

  /// No description provided for @groupChooseBody.
  ///
  /// In en, this message translates to:
  /// **'Choose 1 to {count} bands. Bands in use stay untouched on those channels until you take them over.'**
  String groupChooseBody(int count);

  /// No description provided for @groupSlotFree.
  ///
  /// In en, this message translates to:
  /// **'free on every channel'**
  String get groupSlotFree;

  /// No description provided for @groupSlotUsed.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{in use on 1 channel} other{in use on {count} channels}}'**
  String groupSlotUsed(int count);

  /// No description provided for @groupChooseApply.
  ///
  /// In en, this message translates to:
  /// **'Use these bands'**
  String get groupChooseApply;

  /// No description provided for @groupTagCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Group · 1 channel} other{Group · {count} channels}}'**
  String groupTagCount(int count);

  /// No description provided for @groupOpen.
  ///
  /// In en, this message translates to:
  /// **'Open group'**
  String get groupOpen;

  /// No description provided for @groupOffsetRelative.
  ///
  /// In en, this message translates to:
  /// **'{value} dB relative'**
  String groupOffsetRelative(String value);

  /// No description provided for @selectDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get selectDone;

  /// No description provided for @selectChannels.
  ///
  /// In en, this message translates to:
  /// **'Select'**
  String get selectChannels;

  /// No description provided for @channelsSelected.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No channels selected} =1{1 channel selected} other{{count} channels selected}}'**
  String channelsSelected(int count);

  /// No description provided for @groupFromSelection.
  ///
  /// In en, this message translates to:
  /// **'Group from selection'**
  String get groupFromSelection;

  /// No description provided for @addToGroup.
  ///
  /// In en, this message translates to:
  /// **'Add to group'**
  String get addToGroup;

  /// No description provided for @colGroup.
  ///
  /// In en, this message translates to:
  /// **'Group'**
  String get colGroup;

  /// No description provided for @selectChannelSemantics.
  ///
  /// In en, this message translates to:
  /// **'Select {name}'**
  String selectChannelSemantics(String name);

  /// No description provided for @hintBuildGroups.
  ///
  /// In en, this message translates to:
  /// **'Build groups: select channels on the overview, then choose “Group from selection”.'**
  String get hintBuildGroups;

  /// No description provided for @groupSuggestionFill.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get groupSuggestionFill;

  /// No description provided for @templateTopSub.
  ///
  /// In en, this message translates to:
  /// **'Top/Sub'**
  String get templateTopSub;

  /// No description provided for @templateMonitor.
  ///
  /// In en, this message translates to:
  /// **'Monitor'**
  String get templateMonitor;

  /// Group name of the Top/Sub template
  ///
  /// In en, this message translates to:
  /// **'Subs'**
  String get templateGroupSubs;

  /// Group name of the Top/Sub template
  ///
  /// In en, this message translates to:
  /// **'Tops'**
  String get templateGroupTops;

  /// Group name of the Monitor template
  ///
  /// In en, this message translates to:
  /// **'Wedges'**
  String get templateGroupWedges;

  /// Group name of the Monitor template
  ///
  /// In en, this message translates to:
  /// **'Sidefills'**
  String get templateGroupSidefills;

  /// No description provided for @livePrevPage.
  ///
  /// In en, this message translates to:
  /// **'Previous groups'**
  String get livePrevPage;

  /// No description provided for @liveNextPage.
  ///
  /// In en, this message translates to:
  /// **'Next groups'**
  String get liveNextPage;

  /// No description provided for @livePage.
  ///
  /// In en, this message translates to:
  /// **'{page} / {pages}'**
  String livePage(int page, int pages);

  /// No description provided for @liveNoAmps.
  ///
  /// In en, this message translates to:
  /// **'No amps in this show yet'**
  String get liveNoAmps;

  /// No description provided for @liveAllAmpsOk.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{amp ok} other{all {count} amps ok}}'**
  String liveAllAmpsOk(int count);

  /// No description provided for @liveUngrouped.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 channel without a group} other{{count} channels without a group}}'**
  String liveUngrouped(int count);

  /// No description provided for @liveCreateGroup.
  ///
  /// In en, this message translates to:
  /// **'Show'**
  String get liveCreateGroup;

  /// No description provided for @liveEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'The live page is built from your groups'**
  String get liveEmptyTitle;

  /// No description provided for @liveEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Group channels, for example all subs. Every group gets a fader here.'**
  String get liveEmptyBody;

  /// No description provided for @liveNoChannels.
  ///
  /// In en, this message translates to:
  /// **'No channels yet'**
  String get liveNoChannels;

  /// No description provided for @liveColumnSemantics.
  ///
  /// In en, this message translates to:
  /// **'Group {name}'**
  String liveColumnSemantics(String name);

  /// No description provided for @liveFailed.
  ///
  /// In en, this message translates to:
  /// **'{count} not confirmed'**
  String liveFailed(int count);

  /// No description provided for @liveDeviating.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 differs} other{{count} differ}}'**
  String liveDeviating(int count);

  /// No description provided for @liveOffline.
  ///
  /// In en, this message translates to:
  /// **'{count} offline'**
  String liveOffline(int count);

  /// No description provided for @liveLimiting.
  ///
  /// In en, this message translates to:
  /// **'Limiter: {names}'**
  String liveLimiting(String names);

  /// No description provided for @eqGroupBanner.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Band {list} of this channel belongs to group {group}.} other{Bands {list} of this channel belong to group {group}.}} A change there applies to the whole group.'**
  String eqGroupBanner(int count, String list, String group);

  /// No description provided for @eqGroupOpen.
  ///
  /// In en, this message translates to:
  /// **'Open group'**
  String get eqGroupOpen;

  /// No description provided for @eqGroupAskTitle.
  ///
  /// In en, this message translates to:
  /// **'Band {slot} belongs to group {group}'**
  String eqGroupAskTitle(int slot, String group);

  /// No description provided for @eqGroupAskBody.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Change it for the group (1 channel), or leave this channel out of the group EQ and change it here only?} other{Change it for all {count} channels of the group, or leave this channel out of the group EQ and change it here only?}}'**
  String eqGroupAskBody(int count);

  /// No description provided for @eqGroupAskGroup.
  ///
  /// In en, this message translates to:
  /// **'Whole group'**
  String get eqGroupAskGroup;

  /// No description provided for @eqGroupAskDetach.
  ///
  /// In en, this message translates to:
  /// **'Only this channel'**
  String get eqGroupAskDetach;

  /// No description provided for @eqGroupExcluded.
  ///
  /// In en, this message translates to:
  /// **'This channel is left out of the EQ of group {group}.'**
  String eqGroupExcluded(String group);

  /// No description provided for @eqGroupAskBulkTitle.
  ///
  /// In en, this message translates to:
  /// **'Bands of this channel belong to group {group}'**
  String eqGroupAskBulkTitle(String group);

  /// No description provided for @eqGroupAskBulkBody.
  ///
  /// In en, this message translates to:
  /// **'Paste and A/B change every band. Leave this channel out of the group EQ first and change it here only?'**
  String get eqGroupAskBulkBody;

  /// No description provided for @scenesIntro.
  ///
  /// In en, this message translates to:
  /// **'A scene saves levels, filters, limiters and groups of every amp, in the show and in a memory slot of every amp. It does not change FIR filters. Scenes from other software stay untouched.'**
  String get scenesIntro;

  /// No description provided for @scenesStore.
  ///
  /// In en, this message translates to:
  /// **'Save current state as new scene'**
  String get scenesStore;

  /// No description provided for @scenesEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No scenes yet'**
  String get scenesEmptyTitle;

  /// No description provided for @scenesEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Set the amps, then save that state as a scene. You recall it later in one step.'**
  String get scenesEmptyBody;

  /// No description provided for @sceneDefaultName.
  ///
  /// In en, this message translates to:
  /// **'Scene {number}'**
  String sceneDefaultName(int number);

  /// No description provided for @sceneStoreTitle.
  ///
  /// In en, this message translates to:
  /// **'Save scene'**
  String get sceneStoreTitle;

  /// No description provided for @sceneNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get sceneNameLabel;

  /// No description provided for @sceneStoreWhere.
  ///
  /// In en, this message translates to:
  /// **'Saved in the show and in slot {slot} of {count, plural, =1{1 amp} other{{count} amps}}.'**
  String sceneStoreWhere(int slot, int count);

  /// No description provided for @sceneStoreShowOnly.
  ///
  /// In en, this message translates to:
  /// **'No amp is connected: the scene is saved in the show only.'**
  String get sceneStoreShowOnly;

  /// No description provided for @sceneOverwrites.
  ///
  /// In en, this message translates to:
  /// **'This overwrites scenes that were saved with other software:'**
  String get sceneOverwrites;

  /// No description provided for @sceneOverwriteItem.
  ///
  /// In en, this message translates to:
  /// **'{amp}: “{name}”'**
  String sceneOverwriteItem(String amp, String name);

  /// No description provided for @scenePowerWarning.
  ///
  /// In en, this message translates to:
  /// **'Do not switch the amps off while saving.'**
  String get scenePowerWarning;

  /// No description provided for @sceneSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get sceneSave;

  /// No description provided for @sceneUpdateTitle.
  ///
  /// In en, this message translates to:
  /// **'Overwrite “{name}” with the current state?'**
  String sceneUpdateTitle(String name);

  /// No description provided for @sceneUpdateBody.
  ///
  /// In en, this message translates to:
  /// **'The scene takes the current state, in the show and in its slot on every connected amp.'**
  String get sceneUpdateBody;

  /// No description provided for @sceneUpdate.
  ///
  /// In en, this message translates to:
  /// **'Update'**
  String get sceneUpdate;

  /// No description provided for @sceneRename.
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get sceneRename;

  /// No description provided for @sceneRenameTitle.
  ///
  /// In en, this message translates to:
  /// **'Rename scene'**
  String get sceneRenameTitle;

  /// No description provided for @sceneDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get sceneDelete;

  /// No description provided for @sceneDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete “{name}”?'**
  String sceneDeleteTitle(String name);

  /// No description provided for @sceneDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'The scene leaves the show. The amps keep their memory slot as it is (they cannot delete a single slot); the next new scene uses the slot.'**
  String get sceneDeleteBody;

  /// No description provided for @sceneMore.
  ///
  /// In en, this message translates to:
  /// **'More for this scene'**
  String get sceneMore;

  /// No description provided for @sceneRecall.
  ///
  /// In en, this message translates to:
  /// **'Recall …'**
  String get sceneRecall;

  /// No description provided for @sceneActive.
  ///
  /// In en, this message translates to:
  /// **'active'**
  String get sceneActive;

  /// No description provided for @sceneRecallTitle.
  ///
  /// In en, this message translates to:
  /// **'Recall scene “{name}”?'**
  String sceneRecallTitle(String name);

  /// No description provided for @sceneGroupMuted.
  ///
  /// In en, this message translates to:
  /// **'muted'**
  String get sceneGroupMuted;

  /// No description provided for @sceneGroupUnmuted.
  ///
  /// In en, this message translates to:
  /// **'not muted'**
  String get sceneGroupUnmuted;

  /// No description provided for @sceneGroupEq.
  ///
  /// In en, this message translates to:
  /// **'group EQ differs'**
  String get sceneGroupEq;

  /// No description provided for @sceneSignalNote.
  ///
  /// In en, this message translates to:
  /// **'Signal is present. Whether recall briefly interrupts audio is not yet checked on an amp.'**
  String get sceneSignalNote;

  /// No description provided for @sceneRecallNoAmp.
  ///
  /// In en, this message translates to:
  /// **'No connected amp: nothing can be recalled now.'**
  String get sceneRecallNoAmp;

  /// No description provided for @sceneBusySaving.
  ///
  /// In en, this message translates to:
  /// **'Saving scene … do not switch the amps off.'**
  String get sceneBusySaving;

  /// No description provided for @sceneBusyRecalling.
  ///
  /// In en, this message translates to:
  /// **'Recalling scene … the amps are locked meanwhile.'**
  String get sceneBusyRecalling;

  /// No description provided for @sceneBusyRestoring.
  ///
  /// In en, this message translates to:
  /// **'Restoring the previous state …'**
  String get sceneBusyRestoring;

  /// No description provided for @sceneResultStored.
  ///
  /// In en, this message translates to:
  /// **'“{name}” saved in slot {slot} of {count, plural, =0{no amp} =1{1 amp} other{{count} amps}}'**
  String sceneResultStored(String name, int slot, int count);

  /// No description provided for @sceneResultShowOnly.
  ///
  /// In en, this message translates to:
  /// **'“{name}” saved in the show (no amp connected)'**
  String sceneResultShowOnly(String name);

  /// No description provided for @sceneResultNoSlot.
  ///
  /// In en, this message translates to:
  /// **'Every memory slot is used by scenes of this show: “{name}” is saved in the show only.'**
  String sceneResultNoSlot(String name);

  /// No description provided for @sceneResultRestored.
  ///
  /// In en, this message translates to:
  /// **'State before “{name}” restored'**
  String sceneResultRestored(String name);

  /// No description provided for @sceneResultFailed.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 amp} other{{count} amps}} not done'**
  String sceneResultFailed(int count);

  /// No description provided for @sceneAmpRemaining.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 value differs} other{{count} values differ}}'**
  String sceneAmpRemaining(int count);

  /// No description provided for @sceneAmpFailed.
  ///
  /// In en, this message translates to:
  /// **'failed'**
  String get sceneAmpFailed;

  /// No description provided for @scenePeaks.
  ///
  /// In en, this message translates to:
  /// **'The amps wrote the peak limiters of {count, plural, =1{1 output} other{{count} outputs}} themselves: not verified.'**
  String scenePeaks(int count);

  /// No description provided for @sceneRewritePeaks.
  ///
  /// In en, this message translates to:
  /// **'Write peak limiters again'**
  String get sceneRewritePeaks;

  /// No description provided for @sceneRestorePrevious.
  ///
  /// In en, this message translates to:
  /// **'Back to previous state'**
  String get sceneRestorePrevious;

  /// No description provided for @evModeOffline.
  ///
  /// In en, this message translates to:
  /// **'Offline mode: nothing is sent'**
  String get evModeOffline;

  /// No description provided for @evShowSaved.
  ///
  /// In en, this message translates to:
  /// **'Show file saved'**
  String get evShowSaved;

  /// No description provided for @evShowSent.
  ///
  /// In en, this message translates to:
  /// **'Prepared show sent'**
  String get evShowSent;

  /// No description provided for @evShowTaken.
  ///
  /// In en, this message translates to:
  /// **'Show took the amp\'s state'**
  String get evShowTaken;

  /// No description provided for @evSceneStored.
  ///
  /// In en, this message translates to:
  /// **'Scene saved'**
  String get evSceneStored;

  /// No description provided for @evSceneRecalled.
  ///
  /// In en, this message translates to:
  /// **'Scene recalled'**
  String get evSceneRecalled;

  /// No description provided for @offlineConnect.
  ///
  /// In en, this message translates to:
  /// **'Connect to amps …'**
  String get offlineConnect;

  /// No description provided for @connectionOffline.
  ///
  /// In en, this message translates to:
  /// **'Offline'**
  String get connectionOffline;

  /// No description provided for @menuWorkOffline.
  ///
  /// In en, this message translates to:
  /// **'Work offline'**
  String get menuWorkOffline;

  /// No description provided for @menuSaveShowFile.
  ///
  /// In en, this message translates to:
  /// **'Save show file …'**
  String get menuSaveShowFile;

  /// No description provided for @menuOpenShowFile.
  ///
  /// In en, this message translates to:
  /// **'Open show file …'**
  String get menuOpenShowFile;

  /// No description provided for @showFileSaved.
  ///
  /// In en, this message translates to:
  /// **'Show file saved: {where}'**
  String showFileSaved(String where);

  /// No description provided for @showFileInvalid.
  ///
  /// In en, this message translates to:
  /// **'This file is not a show file this app can read.'**
  String get showFileInvalid;

  /// No description provided for @showFileNewer.
  ///
  /// In en, this message translates to:
  /// **'This show file was written by a newer version of the app.'**
  String get showFileNewer;

  /// No description provided for @syncBanner.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 amp has} other{{count} amps have}} different values than the show. Nothing was sent.'**
  String syncBanner(int count);

  /// No description provided for @syncReview.
  ///
  /// In en, this message translates to:
  /// **'View …'**
  String get syncReview;

  /// No description provided for @syncTitle.
  ///
  /// In en, this message translates to:
  /// **'Show and amps differ'**
  String get syncTitle;

  /// No description provided for @syncIntro.
  ///
  /// In en, this message translates to:
  /// **'Which state counts? Nothing has been sent yet.'**
  String get syncIntro;

  /// No description provided for @syncSend.
  ///
  /// In en, this message translates to:
  /// **'Send to amp'**
  String get syncSend;

  /// No description provided for @syncTake.
  ///
  /// In en, this message translates to:
  /// **'Take from amp'**
  String get syncTake;

  /// No description provided for @syncSending.
  ///
  /// In en, this message translates to:
  /// **'Sending …'**
  String get syncSending;

  /// No description provided for @syncAllDone.
  ///
  /// In en, this message translates to:
  /// **'Every amp holds the show\'s state.'**
  String get syncAllDone;

  /// No description provided for @sceneStoreOffline.
  ///
  /// In en, this message translates to:
  /// **'Offline: the scene is saved in the show only. It reaches the amps\' slots when it is updated or recalled while connected.'**
  String get sceneStoreOffline;

  /// No description provided for @evSceneNamesCleared.
  ///
  /// In en, this message translates to:
  /// **'All memory slot names cleared'**
  String get evSceneNamesCleared;

  /// No description provided for @evPresetImported.
  ///
  /// In en, this message translates to:
  /// **'Preset file imported'**
  String get evPresetImported;

  /// No description provided for @evPresetExported.
  ///
  /// In en, this message translates to:
  /// **'Preset file exported'**
  String get evPresetExported;

  /// No description provided for @toolsSlots.
  ///
  /// In en, this message translates to:
  /// **'Amp slots …'**
  String get toolsSlots;

  /// No description provided for @toolsExport.
  ///
  /// In en, this message translates to:
  /// **'Export .sd …'**
  String get toolsExport;

  /// No description provided for @toolsImport.
  ///
  /// In en, this message translates to:
  /// **'Import .sd …'**
  String get toolsImport;

  /// No description provided for @toolsOffline.
  ///
  /// In en, this message translates to:
  /// **'Not available offline: nothing is sent to amps.'**
  String get toolsOffline;

  /// No description provided for @slotsReading.
  ///
  /// In en, this message translates to:
  /// **'Reading slots …'**
  String get slotsReading;

  /// No description provided for @slotsReadFailed.
  ///
  /// In en, this message translates to:
  /// **'The slot list could not be read.'**
  String get slotsReadFailed;

  /// No description provided for @slotEmpty.
  ///
  /// In en, this message translates to:
  /// **'empty'**
  String get slotEmpty;

  /// No description provided for @slotShowTag.
  ///
  /// In en, this message translates to:
  /// **'Show scene: {name}'**
  String slotShowTag(String name);

  /// No description provided for @slotRecall.
  ///
  /// In en, this message translates to:
  /// **'Recall'**
  String get slotRecall;

  /// No description provided for @slotSave.
  ///
  /// In en, this message translates to:
  /// **'Save here …'**
  String get slotSave;

  /// No description provided for @slotClearAll.
  ///
  /// In en, this message translates to:
  /// **'Clear all names …'**
  String get slotClearAll;

  /// No description provided for @slotRecallTitle.
  ///
  /// In en, this message translates to:
  /// **'Recall slot {slot} \"{name}\"?'**
  String slotRecallTitle(int slot, String name);

  /// No description provided for @slotClearConfirm.
  ///
  /// In en, this message translates to:
  /// **'Clear all names'**
  String get slotClearConfirm;

  /// No description provided for @slotBusyRecall.
  ///
  /// In en, this message translates to:
  /// **'Recalling … amp locked'**
  String get slotBusyRecall;

  /// No description provided for @slotBusyClear.
  ///
  /// In en, this message translates to:
  /// **'Clearing names …'**
  String get slotBusyClear;

  /// No description provided for @slotResultRecalled.
  ///
  /// In en, this message translates to:
  /// **'Slot {slot} recalled and checked.'**
  String slotResultRecalled(int slot);

  /// No description provided for @slotResultErased.
  ///
  /// In en, this message translates to:
  /// **'Slot {slot} was empty: the previous state was restored.'**
  String slotResultErased(int slot);

  /// No description provided for @slotResultFailed.
  ///
  /// In en, this message translates to:
  /// **'Not done: {reason}'**
  String slotResultFailed(String reason);

  /// No description provided for @exportConfirm.
  ///
  /// In en, this message translates to:
  /// **'Export'**
  String get exportConfirm;

  /// No description provided for @exportBusy.
  ///
  /// In en, this message translates to:
  /// **'Reading the amp …'**
  String get exportBusy;

  /// No description provided for @exportDone.
  ///
  /// In en, this message translates to:
  /// **'Preset file saved: {where}'**
  String exportDone(String where);

  /// No description provided for @importInvalid.
  ///
  /// In en, this message translates to:
  /// **'{file} is not a preset file of a known form. Nothing was sent.'**
  String importInvalid(String file);

  /// No description provided for @importClassDiffers.
  ///
  /// In en, this message translates to:
  /// **'Class {file} in the file, this amp is class {amp}: limiter voltages would not fit.'**
  String importClassDiffers(int file, int amp);

  /// No description provided for @importConfirm.
  ///
  /// In en, this message translates to:
  /// **'Import'**
  String get importConfirm;

  /// No description provided for @importBusy.
  ///
  /// In en, this message translates to:
  /// **'Importing … amp locked'**
  String get importBusy;

  /// No description provided for @importDiffers.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 value differs} other{{count} values differ}} after the import.'**
  String importDiffers(int count);

  /// No description provided for @importFirFailed.
  ///
  /// In en, this message translates to:
  /// **'The FIR filters were not loaded correctly.'**
  String get importFirFailed;

  /// No description provided for @importFailed.
  ///
  /// In en, this message translates to:
  /// **'Import failed: {reason}'**
  String importFailed(String reason);

  /// No description provided for @channelCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy channel'**
  String get channelCopy;

  /// No description provided for @channelCopyTip.
  ///
  /// In en, this message translates to:
  /// **'Copy crossover, PEQ, level, delay, polarity, gate and limiters of this channel'**
  String get channelCopyTip;

  /// No description provided for @channelCopied.
  ///
  /// In en, this message translates to:
  /// **'Settings of {source} copied'**
  String channelCopied(String source);

  /// No description provided for @channelCopyUnknown.
  ///
  /// In en, this message translates to:
  /// **'Not all values of this channel are read yet. Try again in a moment.'**
  String get channelCopyUnknown;

  /// No description provided for @channelPaste.
  ///
  /// In en, this message translates to:
  /// **'Paste'**
  String get channelPaste;

  /// No description provided for @channelPasteTip.
  ///
  /// In en, this message translates to:
  /// **'Paste the settings of {source}'**
  String channelPasteTip(String source);

  /// No description provided for @channelPasteTitle.
  ///
  /// In en, this message translates to:
  /// **'Paste settings of {source}?'**
  String channelPasteTitle(String source);

  /// No description provided for @channelPasteWhat.
  ///
  /// In en, this message translates to:
  /// **'What'**
  String get channelPasteWhat;

  /// No description provided for @channelPasteWhere.
  ///
  /// In en, this message translates to:
  /// **'Into'**
  String get channelPasteWhere;

  /// No description provided for @channelPasteSectionEq.
  ///
  /// In en, this message translates to:
  /// **'Crossover and PEQ (all 10 filters)'**
  String get channelPasteSectionEq;

  /// No description provided for @channelPasteSectionLevel.
  ///
  /// In en, this message translates to:
  /// **'Level'**
  String get channelPasteSectionLevel;

  /// No description provided for @channelPasteSectionDelay.
  ///
  /// In en, this message translates to:
  /// **'Delay'**
  String get channelPasteSectionDelay;

  /// No description provided for @channelPasteSectionPolarity.
  ///
  /// In en, this message translates to:
  /// **'Polarity'**
  String get channelPasteSectionPolarity;

  /// No description provided for @channelPasteSectionNoiseGate.
  ///
  /// In en, this message translates to:
  /// **'Gate'**
  String get channelPasteSectionNoiseGate;

  /// No description provided for @channelPasteSectionLimiters.
  ///
  /// In en, this message translates to:
  /// **'Limiters RMS and peak'**
  String get channelPasteSectionLimiters;

  /// No description provided for @channelPastePreview.
  ///
  /// In en, this message translates to:
  /// **'Changes'**
  String get channelPastePreview;

  /// No description provided for @channelPasteNothing.
  ///
  /// In en, this message translates to:
  /// **'Nothing to change: the selected parts are already the same.'**
  String get channelPasteNothing;

  /// No description provided for @channelPasteNoTarget.
  ///
  /// In en, this message translates to:
  /// **'Choose at least one channel.'**
  String get channelPasteNoTarget;

  /// No description provided for @channelPasteCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 value} other{{count} values}}'**
  String channelPasteCount(int count);

  /// No description provided for @channelPasteBands.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 filter} other{{count} filters}}'**
  String channelPasteBands(int count);

  /// No description provided for @channelPasteGroupBands.
  ///
  /// In en, this message translates to:
  /// **'Bands that a group writes on {channel} stay as they are.'**
  String channelPasteGroupBands(String channel);

  /// No description provided for @channelPasteNotOnPlatform.
  ///
  /// In en, this message translates to:
  /// **'{channel}: this amp has no gate threshold or RMS auto; those values are left out.'**
  String channelPasteNotOnPlatform(String channel);

  /// No description provided for @channelPasteHint.
  ///
  /// In en, this message translates to:
  /// **'Undo works in one step afterwards. Mute, names and matrix are never pasted.'**
  String get channelPasteHint;

  /// No description provided for @channelPasteConfirm.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Paste into 1 channel} other{Paste into {count} channels}}'**
  String channelPasteConfirm(int count);

  /// No description provided for @channelPasteDone.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Pasted into 1 channel} other{Pasted into {count} channels}}'**
  String channelPasteDone(int count);

  /// No description provided for @channelPasteFailed.
  ///
  /// In en, this message translates to:
  /// **'Paste on {channels} not confirmed. See the channel for details.'**
  String channelPasteFailed(String channels);

  /// No description provided for @channelPasteFromTo.
  ///
  /// In en, this message translates to:
  /// **'{from} → {to}'**
  String channelPasteFromTo(String from, String to);

  /// No description provided for @eqCompare.
  ///
  /// In en, this message translates to:
  /// **'Compare'**
  String get eqCompare;

  /// No description provided for @eqCompareTip.
  ///
  /// In en, this message translates to:
  /// **'Show the curve of another output, for example the sub under the top, and their sum'**
  String get eqCompareTip;

  /// No description provided for @eqCompareNone.
  ///
  /// In en, this message translates to:
  /// **'No comparison'**
  String get eqCompareNone;

  /// No description provided for @eqCompareSum.
  ///
  /// In en, this message translates to:
  /// **'Sum'**
  String get eqCompareSum;

  /// No description provided for @eqCompareLegend.
  ///
  /// In en, this message translates to:
  /// **'– – {channel} (computed)'**
  String eqCompareLegend(String channel);

  /// No description provided for @classMaxValue.
  ///
  /// In en, this message translates to:
  /// **'{rms} Vrms · {peak} Vp'**
  String classMaxValue(String rms, String peak);

  /// No description provided for @classRated.
  ///
  /// In en, this message translates to:
  /// **'Per data sheet'**
  String get classRated;

  /// No description provided for @classRatedInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a voltage between 10 and 400 V.'**
  String get classRatedInvalid;

  /// No description provided for @classMatches.
  ///
  /// In en, this message translates to:
  /// **'Fits the class the amp works with.'**
  String get classMatches;

  /// No description provided for @classMismatch.
  ///
  /// In en, this message translates to:
  /// **'The class in the amp name does not fit the rated voltage ({max} V instead of {rated} V). Every limiter then acts at a different voltage than set: {set} V set ≈ {real} V real (estimate). Have the amp name corrected and measure the limiters with a meter.'**
  String classMismatch(String max, String rated, String set, String real);

  /// No description provided for @classNoMax.
  ///
  /// In en, this message translates to:
  /// **'The amp reports no limiter maximum.'**
  String get classNoMax;

  /// No description provided for @bridgeOff.
  ///
  /// In en, this message translates to:
  /// **'off (stereo)'**
  String get bridgeOff;

  /// No description provided for @limiterClassMax.
  ///
  /// In en, this message translates to:
  /// **'Amp maximum {rms} Vrms · {peak} Vp; the amp refuses higher thresholds. It reports this itself, not yet checked on an amp.'**
  String limiterClassMax(String rms, String peak);

  /// No description provided for @limiterClassMaxUnknown.
  ///
  /// In en, this message translates to:
  /// **'The amp reports no usable maximum for this output; thresholds are only checked against the app\'s ranges.'**
  String get limiterClassMaxUnknown;

  /// No description provided for @limiterRealEstimate.
  ///
  /// In en, this message translates to:
  /// **'Class does not fit the rated voltage: real ≈ {rms} Vrms · {peak} Vp (estimate, measure it).'**
  String limiterRealEstimate(String rms, String peak);

  /// No description provided for @limiterBridged.
  ///
  /// In en, this message translates to:
  /// **'Out {a}+{b} bridged: the speaker sees up to twice the channel voltage, ≈ {rms} Vrms (computed).'**
  String limiterBridged(int a, int b, String rms);

  /// No description provided for @evSpeakerPresetApplied.
  ///
  /// In en, this message translates to:
  /// **'Speaker preset applied'**
  String get evSpeakerPresetApplied;

  /// No description provided for @evSpeakerPresetUnlocked.
  ///
  /// In en, this message translates to:
  /// **'Speaker preset unlocked'**
  String get evSpeakerPresetUnlocked;

  /// No description provided for @evSpeakerPresetLocked.
  ///
  /// In en, this message translates to:
  /// **'Speaker preset locked'**
  String get evSpeakerPresetLocked;

  /// No description provided for @presetLockedShort.
  ///
  /// In en, this message translates to:
  /// **'locked by speaker preset'**
  String get presetLockedShort;

  /// No description provided for @presetBlockLocked.
  ///
  /// In en, this message translates to:
  /// **'Locked by speaker preset \"{name}\". Unlock it in the preset bar to change it.'**
  String presetBlockLocked(String name);

  /// No description provided for @presetEqLocked.
  ///
  /// In en, this message translates to:
  /// **'Bands of speaker preset \"{name}\" are locked.'**
  String presetEqLocked(String name);

  /// No description provided for @presetFirLocked.
  ///
  /// In en, this message translates to:
  /// **'The FIR belongs to speaker preset \"{name}\" and is locked.'**
  String presetFirLocked(String name);

  /// No description provided for @presetLimiterLocked.
  ///
  /// In en, this message translates to:
  /// **'The limiters belong to speaker preset \"{name}\" and are locked.'**
  String presetLimiterLocked(String name);

  /// No description provided for @presetBarTitle.
  ///
  /// In en, this message translates to:
  /// **'Speaker preset'**
  String get presetBarTitle;

  /// No description provided for @presetNone.
  ///
  /// In en, this message translates to:
  /// **'none'**
  String get presetNone;

  /// No description provided for @presetStateLocked.
  ///
  /// In en, this message translates to:
  /// **'locked'**
  String get presetStateLocked;

  /// No description provided for @presetStateUnlocked.
  ///
  /// In en, this message translates to:
  /// **'unlocked'**
  String get presetStateUnlocked;

  /// No description provided for @presetDiffers.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 value differs from the preset} other{{count} values differ from the preset}}'**
  String presetDiffers(int count);

  /// No description provided for @presetReapply.
  ///
  /// In en, this message translates to:
  /// **'Apply again'**
  String get presetReapply;

  /// No description provided for @presetLoad.
  ///
  /// In en, this message translates to:
  /// **'Load preset …'**
  String get presetLoad;

  /// No description provided for @presetSave.
  ///
  /// In en, this message translates to:
  /// **'Save as preset …'**
  String get presetSave;

  /// No description provided for @presetUnlock.
  ///
  /// In en, this message translates to:
  /// **'Unlock'**
  String get presetUnlock;

  /// No description provided for @presetLock.
  ///
  /// In en, this message translates to:
  /// **'Lock'**
  String get presetLock;

  /// No description provided for @presetDetach.
  ///
  /// In en, this message translates to:
  /// **'Detach'**
  String get presetDetach;

  /// No description provided for @presetDetachTip.
  ///
  /// In en, this message translates to:
  /// **'Removes the preset from this output. The values stay on the amp.'**
  String get presetDetachTip;

  /// No description provided for @presetLibraryTitle.
  ///
  /// In en, this message translates to:
  /// **'Load speaker preset into {channel}'**
  String presetLibraryTitle(String channel);

  /// No description provided for @presetLibraryEmpty.
  ///
  /// In en, this message translates to:
  /// **'No presets yet. Set up an output and save it with \"Save as preset …\".'**
  String get presetLibraryEmpty;

  /// No description provided for @presetSumCrossover.
  ///
  /// In en, this message translates to:
  /// **'HP {hp} · LP {lp}'**
  String presetSumCrossover(String hp, String lp);

  /// No description provided for @presetSumPeq.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{PEQ: 1 band on} other{PEQ: {count} bands on}}'**
  String presetSumPeq(int count);

  /// No description provided for @presetSumNoPeq.
  ///
  /// In en, this message translates to:
  /// **'PEQ not included'**
  String get presetSumNoPeq;

  /// No description provided for @presetSumFir.
  ///
  /// In en, this message translates to:
  /// **'FIR: {name}'**
  String presetSumFir(String name);

  /// No description provided for @presetSumNoFir.
  ///
  /// In en, this message translates to:
  /// **'FIR not included'**
  String get presetSumNoFir;

  /// No description provided for @presetSumLimiter.
  ///
  /// In en, this message translates to:
  /// **'Limiter {rms} Vrms / {peak} Vp'**
  String presetSumLimiter(String rms, String peak);

  /// No description provided for @presetApply.
  ///
  /// In en, this message translates to:
  /// **'Apply and lock'**
  String get presetApply;

  /// No description provided for @presetApplyNote.
  ///
  /// In en, this message translates to:
  /// **'Sends the values, checks them afterwards and locks them on this output. Limiter thresholds are volts at the amp output.'**
  String get presetApplyNote;

  /// No description provided for @presetDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get presetDelete;

  /// No description provided for @presetDeleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete \"{name}\" from the library? Shows that use it keep their own copy.'**
  String presetDeleteConfirm(String name);

  /// No description provided for @presetSaveTitle.
  ///
  /// In en, this message translates to:
  /// **'Save {channel} as speaker preset'**
  String presetSaveTitle(String channel);

  /// No description provided for @presetName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get presetName;

  /// No description provided for @presetWithPeq.
  ///
  /// In en, this message translates to:
  /// **'Include PEQ bands'**
  String get presetWithPeq;

  /// No description provided for @presetWithPeqHint.
  ///
  /// In en, this message translates to:
  /// **'Off: the preset holds crossover and limiters, the PEQ stays free for room tuning.'**
  String get presetWithPeqHint;

  /// No description provided for @presetWithFir.
  ///
  /// In en, this message translates to:
  /// **'Include FIR'**
  String get presetWithFir;

  /// No description provided for @presetSaveUnknown.
  ///
  /// In en, this message translates to:
  /// **'Not all values of this output are known yet. Read the amp first.'**
  String get presetSaveUnknown;

  /// No description provided for @presetSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved \"{name}\" in the library'**
  String presetSaved(String name);

  /// No description provided for @presetApplied.
  ///
  /// In en, this message translates to:
  /// **'\"{name}\" applied and confirmed'**
  String presetApplied(String name);

  /// No description provided for @presetApplyFailed.
  ///
  /// In en, this message translates to:
  /// **'\"{name}\" not fully confirmed. Check the values and apply it again.'**
  String presetApplyFailed(String name);

  /// No description provided for @presetNeedsShow.
  ///
  /// In en, this message translates to:
  /// **'Speaker presets need an open show and a connected amp.'**
  String get presetNeedsShow;

  /// No description provided for @presetPasteLocked.
  ///
  /// In en, this message translates to:
  /// **'{where}: parts locked by a speaker preset are skipped'**
  String presetPasteLocked(String where);

  /// No description provided for @badgeDemo.
  ///
  /// In en, this message translates to:
  /// **'DEMO'**
  String get badgeDemo;

  /// No description provided for @badgeOffline.
  ///
  /// In en, this message translates to:
  /// **'OFFLINE'**
  String get badgeOffline;

  /// No description provided for @offlineBarTitle.
  ///
  /// In en, this message translates to:
  /// **'Offline'**
  String get offlineBarTitle;

  /// No description provided for @offlineBarText.
  ///
  /// In en, this message translates to:
  /// **'Nothing is sent. Changes only go into the show. The amps keep playing as before.'**
  String get offlineBarText;

  /// No description provided for @offlineBarShort.
  ///
  /// In en, this message translates to:
  /// **'Nothing is sent.'**
  String get offlineBarShort;

  /// No description provided for @statusBarAmps.
  ///
  /// In en, this message translates to:
  /// **'{total, plural, =1{1 amp} other{{total} amps}} · {inSync} confirmed'**
  String statusBarAmps(int total, int inSync);

  /// No description provided for @statusBarOfflineAmps.
  ///
  /// In en, this message translates to:
  /// **'{total, plural, =1{1 amp in the show} other{{total} amps in the show}} · not connected'**
  String statusBarOfflineAmps(int total);

  /// No description provided for @statusBarOfflineMode.
  ///
  /// In en, this message translates to:
  /// **'Offline mode: nothing is sent'**
  String get statusBarOfflineMode;

  /// No description provided for @problemsNoneShort.
  ///
  /// In en, this message translates to:
  /// **'No problems'**
  String get problemsNoneShort;

  /// No description provided for @confirmedAt.
  ///
  /// In en, this message translates to:
  /// **'Confirmed by the amp · {time}'**
  String confirmedAt(String time);

  /// No description provided for @confirmedPlain.
  ///
  /// In en, this message translates to:
  /// **'Confirmed by the amp'**
  String get confirmedPlain;

  /// No description provided for @confirmSending.
  ///
  /// In en, this message translates to:
  /// **'Sending …'**
  String get confirmSending;

  /// No description provided for @confirmDeviating.
  ///
  /// In en, this message translates to:
  /// **'Values differ from the amp'**
  String get confirmDeviating;

  /// No description provided for @confirmShowOnly.
  ///
  /// In en, this message translates to:
  /// **'Only in the show'**
  String get confirmShowOnly;

  /// No description provided for @sidebarGroupCount.
  ///
  /// In en, this message translates to:
  /// **'{name}, {count, plural, =1{1 channel} other{{count} channels}}'**
  String sidebarGroupCount(String name, int count);

  /// No description provided for @overviewSubtitle.
  ///
  /// In en, this message translates to:
  /// **'{amps, plural, =1{1 amp} other{{amps} amps}} · {channels, plural, =1{1 channel} other{{channels} channels}}'**
  String overviewSubtitle(int amps, int channels);

  /// No description provided for @evUiOperate.
  ///
  /// In en, this message translates to:
  /// **'Operating lock: Operate (only level, mute, scene recall)'**
  String get evUiOperate;

  /// No description provided for @evMuteAllJoined.
  ///
  /// In en, this message translates to:
  /// **'Muted on reconnect (mute all is active)'**
  String get evMuteAllJoined;

  /// No description provided for @muteAllHintTitle.
  ///
  /// In en, this message translates to:
  /// **'Mute all {outputs, plural, =1{1 output} other{{outputs} outputs}} in {amps, plural, =1{1 amp} other{{amps} amps}}'**
  String muteAllHintTitle(int outputs, int amps);

  /// No description provided for @muteAllHintHold.
  ///
  /// In en, this message translates to:
  /// **'Hold 1 s until the bar is full. Letting go cancels.'**
  String get muteAllHintHold;

  /// No description provided for @muteAllHintMemory.
  ///
  /// In en, this message translates to:
  /// **'The app remembers which outputs were muted before.'**
  String get muteAllHintMemory;

  /// No description provided for @muteAllHintOffline.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{names} is offline and cannot be muted.} other{{names} are offline and cannot be muted.}}'**
  String muteAllHintOffline(int count, String names);

  /// No description provided for @muteAllHintReturn.
  ///
  /// In en, this message translates to:
  /// **'An amp that comes back while all is muted is muted at once.'**
  String get muteAllHintReturn;

  /// No description provided for @muteAllDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Mute all outputs?'**
  String get muteAllDialogTitle;

  /// No description provided for @muteBarTitle.
  ///
  /// In en, this message translates to:
  /// **'All outputs muted'**
  String get muteBarTitle;

  /// No description provided for @muteBarSince.
  ///
  /// In en, this message translates to:
  /// **'since {time}'**
  String muteBarSince(String time);

  /// No description provided for @muteBarConfirmed.
  ///
  /// In en, this message translates to:
  /// **'{ok} of {total, plural, =1{1 reachable amp} other{{total} reachable amps}} confirmed'**
  String muteBarConfirmed(int ok, int total);

  /// No description provided for @muteBarLoud.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 output loud again} other{{count} outputs loud again}}'**
  String muteBarLoud(int count);

  /// No description provided for @muteBarOffline.
  ///
  /// In en, this message translates to:
  /// **'{names} offline'**
  String muteBarOffline(String names);

  /// No description provided for @muteBarUnknown.
  ///
  /// In en, this message translates to:
  /// **'previous state not known'**
  String get muteBarUnknown;

  /// No description provided for @muteBarPartialTitle.
  ///
  /// In en, this message translates to:
  /// **'Not all amps muted'**
  String get muteBarPartialTitle;

  /// No description provided for @muteBarPartial.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{names} has not confirmed and may still be playing} other{{names} have not confirmed and may still be playing}}'**
  String muteBarPartial(int count, String names);

  /// No description provided for @muteBarRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get muteBarRetry;

  /// No description provided for @restorePreviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Restore: back to the state of {time}'**
  String restorePreviewTitle(String time);

  /// No description provided for @restorePreviewLoud.
  ///
  /// In en, this message translates to:
  /// **'Get loud again: {outputs, plural, =1{1 output} other{{outputs} outputs}} in {amps, plural, =1{1 amp} other{{amps} amps}}.'**
  String restorePreviewLoud(int outputs, int amps);

  /// No description provided for @restorePreviewStay.
  ///
  /// In en, this message translates to:
  /// **'Stay muted because they were muted before: {list}.'**
  String restorePreviewStay(String list);

  /// No description provided for @restorePreviewKept.
  ///
  /// In en, this message translates to:
  /// **'Levels and all other values were not changed.'**
  String get restorePreviewKept;

  /// No description provided for @unmuteAllPreviewTitle.
  ///
  /// In en, this message translates to:
  /// **'All loud again: {outputs, plural, =1{1 output} other{{outputs} outputs}} in {amps, plural, =1{1 amp} other{{amps} amps}}'**
  String unmuteAllPreviewTitle(int outputs, int amps);

  /// No description provided for @unmuteAllPreviewWarn.
  ///
  /// In en, this message translates to:
  /// **'Outputs that were muted on purpose get loud too. Single outputs can be unmuted with M.'**
  String get unmuteAllPreviewWarn;

  /// No description provided for @levelEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get levelEdit;

  /// No description provided for @levelOperate.
  ///
  /// In en, this message translates to:
  /// **'Operate'**
  String get levelOperate;

  /// No description provided for @levelLocked.
  ///
  /// In en, this message translates to:
  /// **'Locked'**
  String get levelLocked;

  /// No description provided for @levelOperateBar.
  ///
  /// In en, this message translates to:
  /// **'Only level, mute and scene recall. Everything else is view only.'**
  String get levelOperateBar;

  /// No description provided for @levelOperateShort.
  ///
  /// In en, this message translates to:
  /// **'Only level, mute, scenes.'**
  String get levelOperateShort;

  /// No description provided for @levelLockedBar.
  ///
  /// In en, this message translates to:
  /// **'View only. Mute all still works; restoring needs unlocking.'**
  String get levelLockedBar;

  /// No description provided for @levelLockedShort.
  ///
  /// In en, this message translates to:
  /// **'View only.'**
  String get levelLockedShort;

  /// No description provided for @levelUnlockHold.
  ///
  /// In en, this message translates to:
  /// **'Hold 2 s: edit'**
  String get levelUnlockHold;

  /// No description provided for @levelOperateHint.
  ///
  /// In en, this message translates to:
  /// **'Operate: only level, mute and scene recall. Hold 2 s to edit.'**
  String get levelOperateHint;

  /// No description provided for @levelLockedHint.
  ///
  /// In en, this message translates to:
  /// **'Locked: view only. Hold 2 s to edit.'**
  String get levelLockedHint;

  /// No description provided for @lockMenuTooltip.
  ///
  /// In en, this message translates to:
  /// **'Operating lock: {level}'**
  String lockMenuTooltip(String level);

  /// No description provided for @levelEditInfo.
  ///
  /// In en, this message translates to:
  /// **'Everything can be changed.'**
  String get levelEditInfo;

  /// No description provided for @ampNameInShow.
  ///
  /// In en, this message translates to:
  /// **'Name in the show'**
  String get ampNameInShow;

  /// No description provided for @ampLocation.
  ///
  /// In en, this message translates to:
  /// **'Location'**
  String get ampLocation;

  /// No description provided for @ampNameInAmp.
  ///
  /// In en, this message translates to:
  /// **'Name in the amp'**
  String get ampNameInAmp;

  /// No description provided for @ampNameInAmpOnlyNewer.
  ///
  /// In en, this message translates to:
  /// **'firmware 1.19 only'**
  String get ampNameInAmpOnlyNewer;

  /// No description provided for @ampNameInAmpHelp.
  ///
  /// In en, this message translates to:
  /// **'Stored in the amp itself; other control software shows it. Not yet checked on an amp.'**
  String get ampNameInAmpHelp;

  /// No description provided for @ampNameInAmpFailed.
  ///
  /// In en, this message translates to:
  /// **'The amp did not confirm the name.'**
  String get ampNameInAmpFailed;

  /// No description provided for @ampNameInAmpInvalid.
  ///
  /// In en, this message translates to:
  /// **'At most 32 characters: letters without accents, digits and simple punctuation.'**
  String get ampNameInAmpInvalid;

  /// No description provided for @ampIdentifyOff.
  ///
  /// In en, this message translates to:
  /// **'off · {seconds} s'**
  String ampIdentifyOff(int seconds);

  /// No description provided for @ampIdentifyHelp.
  ///
  /// In en, this message translates to:
  /// **'The app turns blinking off again after {seconds} s. What the amp shows meanwhile is not yet checked on an amp.'**
  String ampIdentifyHelp(int seconds);

  /// No description provided for @ampModel.
  ///
  /// In en, this message translates to:
  /// **'Model'**
  String get ampModel;

  /// No description provided for @ampModelValue.
  ///
  /// In en, this message translates to:
  /// **'{inputs} inputs · {outputs} outputs'**
  String ampModelValue(int inputs, int outputs);

  /// No description provided for @ampFirmware.
  ///
  /// In en, this message translates to:
  /// **'Firmware'**
  String get ampFirmware;

  /// No description provided for @ampRunTimeHours.
  ///
  /// In en, this message translates to:
  /// **'{hours} h'**
  String ampRunTimeHours(String hours);

  /// No description provided for @ampRunTimeHelp.
  ///
  /// In en, this message translates to:
  /// **'As the amp reports them. Whether they keep counting in standby is not yet checked on an amp.'**
  String get ampRunTimeHelp;

  /// No description provided for @ampDataOlder.
  ///
  /// In en, this message translates to:
  /// **'Only firmware 1.19 reports serial number, operating hours and MAC.'**
  String get ampDataOlder;

  /// No description provided for @ampPowerTitle.
  ///
  /// In en, this message translates to:
  /// **'Power and bridge'**
  String get ampPowerTitle;

  /// No description provided for @ampMaxVoltage.
  ///
  /// In en, this message translates to:
  /// **'Max. voltage'**
  String get ampMaxVoltage;

  /// No description provided for @ampMaxVoltageHelp.
  ///
  /// In en, this message translates to:
  /// **'The maximum the amp reports itself; it takes no higher limiter thresholds. Not yet measured on an amp.'**
  String get ampMaxVoltageHelp;

  /// No description provided for @ampRated.
  ///
  /// In en, this message translates to:
  /// **'Per data sheet'**
  String get ampRated;

  /// No description provided for @ampRatedFits.
  ///
  /// In en, this message translates to:
  /// **'fits'**
  String get ampRatedFits;

  /// No description provided for @ampRatedDiffers.
  ///
  /// In en, this message translates to:
  /// **'differs'**
  String get ampRatedDiffers;

  /// No description provided for @ampRatedNone.
  ///
  /// In en, this message translates to:
  /// **'not entered'**
  String get ampRatedNone;

  /// No description provided for @ampRatedChange.
  ///
  /// In en, this message translates to:
  /// **'Change …'**
  String get ampRatedChange;

  /// No description provided for @ampRatedEnter.
  ///
  /// In en, this message translates to:
  /// **'Enter …'**
  String get ampRatedEnter;

  /// No description provided for @ampRatedMismatch.
  ///
  /// In en, this message translates to:
  /// **'The amp reports {max} instead of {rated} Vrms. Limiters therefore act at another voltage: {set} V set ≈ {real} V real (estimate). Have the amp checked and measure the limiters.'**
  String ampRatedMismatch(String max, String rated, String set, String real);

  /// No description provided for @ampRatedDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Output voltage of {amp} per data sheet'**
  String ampRatedDialogTitle(String amp);

  /// No description provided for @ampRatedDialogBody.
  ///
  /// In en, this message translates to:
  /// **'Output voltage from the data sheet of the amp. The app compares it with the maximum the amp reports. Leave empty to remove it.'**
  String get ampRatedDialogBody;

  /// No description provided for @ampBridge.
  ///
  /// In en, this message translates to:
  /// **'Bridge out {a} + {b}'**
  String ampBridge(int a, int b);

  /// No description provided for @ampBridgeOn.
  ///
  /// In en, this message translates to:
  /// **'on (bridged)'**
  String get ampBridgeOn;

  /// No description provided for @ampBridgeParallel.
  ///
  /// In en, this message translates to:
  /// **'off (parallel)'**
  String get ampBridgeParallel;

  /// No description provided for @ampBridgeHelp.
  ///
  /// In en, this message translates to:
  /// **'How the amp stores the bridge; the meaning is derived and not yet checked on an amp. It can only be switched on the amp.'**
  String get ampBridgeHelp;

  /// No description provided for @ampBridgeWiring.
  ///
  /// In en, this message translates to:
  /// **'Connect a bridge cable to a bridged pair only, otherwise the limiter does not protect.'**
  String get ampBridgeWiring;

  /// No description provided for @ampOperationTitle.
  ///
  /// In en, this message translates to:
  /// **'Controls on the amp'**
  String get ampOperationTitle;

  /// No description provided for @ampRotaryFree.
  ///
  /// In en, this message translates to:
  /// **'free'**
  String get ampRotaryFree;

  /// No description provided for @ampRotaryLocked.
  ///
  /// In en, this message translates to:
  /// **'locked'**
  String get ampRotaryLocked;

  /// No description provided for @ampStandbyOn.
  ///
  /// In en, this message translates to:
  /// **'Switch to standby …'**
  String get ampStandbyOn;

  /// No description provided for @ampStandbyOff.
  ///
  /// In en, this message translates to:
  /// **'End standby …'**
  String get ampStandbyOff;

  /// No description provided for @ampStandbyActive.
  ///
  /// In en, this message translates to:
  /// **'in standby · all outputs silent'**
  String get ampStandbyActive;

  /// No description provided for @ampStandbyNote.
  ///
  /// In en, this message translates to:
  /// **'Standby silences all four outputs; the settings stay. The fans keep running.'**
  String get ampStandbyNote;

  /// No description provided for @ampStandbyBodyQuiet.
  ///
  /// In en, this message translates to:
  /// **'Standby silences all four outputs. The settings stay.'**
  String get ampStandbyBodyQuiet;

  /// No description provided for @ampStandbyAffected.
  ///
  /// In en, this message translates to:
  /// **'Affected: {channels} (signal)'**
  String ampStandbyAffected(String channels);

  /// No description provided for @ampStandbyHold.
  ///
  /// In en, this message translates to:
  /// **'Hold 2 s: standby'**
  String get ampStandbyHold;

  /// No description provided for @ampStandbyOffTitle.
  ///
  /// In en, this message translates to:
  /// **'End standby of {amp}?'**
  String ampStandbyOffTitle(String amp);

  /// No description provided for @ampStandbyOffBody.
  ///
  /// In en, this message translates to:
  /// **'All four outputs play again with their settings afterwards.'**
  String get ampStandbyOffBody;

  /// No description provided for @ampStandbyOffHold.
  ///
  /// In en, this message translates to:
  /// **'Hold 2 s: end standby'**
  String get ampStandbyOffHold;

  /// No description provided for @ampNetworkHold.
  ///
  /// In en, this message translates to:
  /// **'Hold 2 s: change network'**
  String get ampNetworkHold;

  /// No description provided for @ampFilesTitle.
  ///
  /// In en, this message translates to:
  /// **'Memory slots and files in the amp'**
  String get ampFilesTitle;

  /// No description provided for @ampSlots.
  ///
  /// In en, this message translates to:
  /// **'Memory slots'**
  String get ampSlots;

  /// No description provided for @ampSlotsOpen.
  ///
  /// In en, this message translates to:
  /// **'Open …'**
  String get ampSlotsOpen;

  /// No description provided for @ampSlotsSummary.
  ///
  /// In en, this message translates to:
  /// **'{count} slots · {used} used'**
  String ampSlotsSummary(int count, int used);

  /// No description provided for @ampSlotsHelp.
  ///
  /// In en, this message translates to:
  /// **'The amp reports the number of slots. Not yet checked on an amp.'**
  String get ampSlotsHelp;

  /// No description provided for @ampPresetFile.
  ///
  /// In en, this message translates to:
  /// **'Preset file (.sd)'**
  String get ampPresetFile;

  /// No description provided for @ampImport.
  ///
  /// In en, this message translates to:
  /// **'Import …'**
  String get ampImport;

  /// No description provided for @ampExport.
  ///
  /// In en, this message translates to:
  /// **'Export …'**
  String get ampExport;

  /// No description provided for @ampSlotsDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Memory slots in the amp · {amp}'**
  String ampSlotsDialogTitle(String amp);

  /// No description provided for @ampSlotsDialogIntro.
  ///
  /// In en, this message translates to:
  /// **'The amp\'s own memory slots. Show scenes across several amps are under Scenes.'**
  String get ampSlotsDialogIntro;

  /// No description provided for @ampSlotShowScene.
  ///
  /// In en, this message translates to:
  /// **'Show scene'**
  String get ampSlotShowScene;

  /// No description provided for @ampSlotShowSceneOf.
  ///
  /// In en, this message translates to:
  /// **'Show scene \"{name}\"'**
  String ampSlotShowSceneOf(String name);

  /// No description provided for @ampSlotRecall.
  ///
  /// In en, this message translates to:
  /// **'Recall …'**
  String get ampSlotRecall;

  /// No description provided for @ampSlotSave.
  ///
  /// In en, this message translates to:
  /// **'Save here …'**
  String get ampSlotSave;

  /// No description provided for @ampSlotsClearAll.
  ///
  /// In en, this message translates to:
  /// **'Delete all names …'**
  String get ampSlotsClearAll;

  /// No description provided for @ampSlotRecallBody.
  ///
  /// In en, this message translates to:
  /// **'The amp takes the whole stored scene, all four inputs and outputs.'**
  String get ampSlotRecallBody;

  /// No description provided for @ampSlotRecallOnlyName.
  ///
  /// In en, this message translates to:
  /// **'The app cannot read what is inside beforehand; it only knows the name.'**
  String get ampSlotRecallOnlyName;

  /// No description provided for @ampSlotRecallCheck.
  ///
  /// In en, this message translates to:
  /// **'Afterwards it reads everything back. If a limiter rises or a high-pass goes, it offers \"Back to the previous state\".'**
  String get ampSlotRecallCheck;

  /// No description provided for @ampSignalDropout.
  ///
  /// In en, this message translates to:
  /// **'Signal is playing. Whether the sound drops out briefly is not yet checked on an amp.'**
  String get ampSignalDropout;

  /// No description provided for @ampSlotRecallHold.
  ///
  /// In en, this message translates to:
  /// **'Hold 2 s: recall'**
  String get ampSlotRecallHold;

  /// No description provided for @ampRestoreBefore.
  ///
  /// In en, this message translates to:
  /// **'Back to the previous state'**
  String get ampRestoreBefore;

  /// No description provided for @ampRestoreBusy.
  ///
  /// In en, this message translates to:
  /// **'Sending the previous state … amp locked'**
  String get ampRestoreBusy;

  /// No description provided for @ampRestoreDone.
  ///
  /// In en, this message translates to:
  /// **'Previous state back in the amp and verified.'**
  String get ampRestoreDone;

  /// No description provided for @ampSlotSaveTitle.
  ///
  /// In en, this message translates to:
  /// **'Save the current state in memory slot {slot}?'**
  String ampSlotSaveTitle(int slot);

  /// No description provided for @ampSlotSaveBody.
  ///
  /// In en, this message translates to:
  /// **'The sound does not change.'**
  String get ampSlotSaveBody;

  /// No description provided for @ampSlotNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Slot name'**
  String get ampSlotNameLabel;

  /// No description provided for @ampSlotSaveOverwrite.
  ///
  /// In en, this message translates to:
  /// **'Memory slot {slot} holds \"{name}\" and is overwritten.'**
  String ampSlotSaveOverwrite(int slot, String name);

  /// No description provided for @ampSlotOverwriteTitle.
  ///
  /// In en, this message translates to:
  /// **'Overwrite memory slot {slot} \"{name}\"?'**
  String ampSlotOverwriteTitle(int slot, String name);

  /// No description provided for @ampSlotOverwriteBody.
  ///
  /// In en, this message translates to:
  /// **'The current state of {amp} is saved in slot {slot}. The sound does not change.'**
  String ampSlotOverwriteBody(String amp, int slot);

  /// No description provided for @ampSlotOverwriteScene.
  ///
  /// In en, this message translates to:
  /// **'Slot {slot} belongs to the show scene \"{scene}\". Whoever recalls it gets the new state in this amp afterwards.'**
  String ampSlotOverwriteScene(int slot, String scene);

  /// No description provided for @ampSlotOverwriteUpdate.
  ///
  /// In en, this message translates to:
  /// **'To renew the show scene itself, use \"Update\" there.'**
  String get ampSlotOverwriteUpdate;

  /// No description provided for @ampSlotOverwrite.
  ///
  /// In en, this message translates to:
  /// **'Overwrite'**
  String get ampSlotOverwrite;

  /// No description provided for @ampClearTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete all memory slot names in {amp}?'**
  String ampClearTitle(String amp);

  /// No description provided for @ampClearBody.
  ///
  /// In en, this message translates to:
  /// **'The amp cannot delete a single memory slot, only all names at once. Slots without a name can no longer be recalled. The sound does not change.'**
  String get ampClearBody;

  /// No description provided for @ampClearLost.
  ///
  /// In en, this message translates to:
  /// **'Gone: {names}'**
  String ampClearLost(String names);

  /// No description provided for @ampClearScenes.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{The show scene {names} is then missing in this amp.} other{The show scenes {names} are then missing in this amp.}}'**
  String ampClearScenes(int count, String names);

  /// No description provided for @ampClearResave.
  ///
  /// In en, this message translates to:
  /// **'Save the show scenes in this amp again right after (recommended)'**
  String get ampClearResave;

  /// No description provided for @ampClearConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete all names'**
  String get ampClearConfirm;

  /// No description provided for @ampResultSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved in memory slot {slot}.'**
  String ampResultSaved(int slot);

  /// No description provided for @ampResultCleared.
  ///
  /// In en, this message translates to:
  /// **'All names deleted.'**
  String get ampResultCleared;

  /// No description provided for @ampResultResaved.
  ///
  /// In en, this message translates to:
  /// **'Saved again: {names}.'**
  String ampResultResaved(String names);

  /// No description provided for @ampResultNotResaved.
  ///
  /// In en, this message translates to:
  /// **'Not saved again because the amp holds another state now: {names}. On recall the app transfers these show scenes completely.'**
  String ampResultNotResaved(String names);

  /// No description provided for @ampExportTitle.
  ///
  /// In en, this message translates to:
  /// **'Export {amp} as an .sd file'**
  String ampExportTitle(String amp);

  /// No description provided for @ampExportBody.
  ///
  /// In en, this message translates to:
  /// **'Saves the whole state of the amp as an .sd file. The vendor software can open it too.'**
  String get ampExportBody;

  /// No description provided for @ampExportFir.
  ///
  /// In en, this message translates to:
  /// **'The FIR filters of the {count} outputs go into the file too.'**
  String ampExportFir(int count);

  /// No description provided for @ampImportTitle.
  ///
  /// In en, this message translates to:
  /// **'Import \"{file}\" into {amp}?'**
  String ampImportTitle(String file, String amp);

  /// No description provided for @ampImportReplaces.
  ///
  /// In en, this message translates to:
  /// **'All settings of all four inputs and outputs are replaced: crossovers, EQ, limiters, matrix, levels. The sound may drop out for about 1 second.'**
  String get ampImportReplaces;

  /// No description provided for @ampImportOlder.
  ///
  /// In en, this message translates to:
  /// **'The file comes from an amp with firmware 1.18.'**
  String get ampImportOlder;

  /// No description provided for @ampImportHow.
  ///
  /// In en, this message translates to:
  /// **'How should the values arrive?'**
  String get ampImportHow;

  /// No description provided for @ampImportAdapt.
  ///
  /// In en, this message translates to:
  /// **'Adapt to this amp (recommended)'**
  String get ampImportAdapt;

  /// No description provided for @ampImportAdaptHint.
  ///
  /// In en, this message translates to:
  /// **'The amp converts levels and gain for itself. The vendor software does the same.'**
  String get ampImportAdaptHint;

  /// No description provided for @ampImportLiteral.
  ///
  /// In en, this message translates to:
  /// **'Take the values 1:1 from the file'**
  String get ampImportLiteral;

  /// No description provided for @ampImportLiteralHint.
  ///
  /// In en, this message translates to:
  /// **'Can be much louder, e.g. input 0 dB instead of −18 dB (not yet checked on an amp).'**
  String get ampImportLiteralHint;

  /// No description provided for @ampImportPerFile.
  ///
  /// In en, this message translates to:
  /// **'Applies to this file only.'**
  String get ampImportPerFile;

  /// No description provided for @ampImportChanges.
  ///
  /// In en, this message translates to:
  /// **'What changes'**
  String get ampImportChanges;

  /// No description provided for @ampImportCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No value differs from the amp} =1{1 value differs from the amp} other{{count} values differ from the amp}}'**
  String ampImportCount(int count);

  /// No description provided for @ampImportUnknown.
  ///
  /// In en, this message translates to:
  /// **'The amp\'s state is not read yet, so the changes cannot be shown beforehand.'**
  String get ampImportUnknown;

  /// No description provided for @ampLimiterRises.
  ///
  /// In en, this message translates to:
  /// **'Limiters are raised: {list}. This can damage the speakers.'**
  String ampLimiterRises(String list);

  /// No description provided for @ampLimiterRise.
  ///
  /// In en, this message translates to:
  /// **'{channel} {from} → {to} {unit}'**
  String ampLimiterRise(String channel, String from, String to, String unit);

  /// No description provided for @ampLimiterOff.
  ///
  /// In en, this message translates to:
  /// **'{channel} {kind} off'**
  String ampLimiterOff(String channel, String kind);

  /// No description provided for @ampHighPassGone.
  ///
  /// In en, this message translates to:
  /// **'High-pass goes: {channels}. Low frequencies then reach the speakers unfiltered and can damage them.'**
  String ampHighPassGone(String channels);

  /// No description provided for @ampImportFirNone.
  ///
  /// In en, this message translates to:
  /// **'FIR filters in the file: none · the FIR in the amp stays'**
  String get ampImportFirNone;

  /// No description provided for @ampImportFirSome.
  ///
  /// In en, this message translates to:
  /// **'FIR filters in the file: {count, plural, =1{1 output} other{{count} outputs}} · loaded too'**
  String ampImportFirSome(int count);

  /// No description provided for @ampImportClassFits.
  ///
  /// In en, this message translates to:
  /// **'The file fits this amp (same power)'**
  String get ampImportClassFits;

  /// No description provided for @ampImportClassDiffers.
  ///
  /// In en, this message translates to:
  /// **'The file comes from an amp with another power rating. The limiters act at other voltages here than in the file and can damage the speakers.'**
  String get ampImportClassDiffers;

  /// No description provided for @ampImportNotTaken.
  ///
  /// In en, this message translates to:
  /// **'This amp does not take the rotary lock, scene name, priorities, gain fields and limiter maximum from a file.'**
  String get ampImportNotTaken;

  /// No description provided for @ampImportNewerOnOlder.
  ///
  /// In en, this message translates to:
  /// **'This file is for firmware 1.19. This amp with firmware 1.18 cannot take it.'**
  String get ampImportNewerOnOlder;

  /// No description provided for @ampImportAfter.
  ///
  /// In en, this message translates to:
  /// **'Afterwards the app reads everything back and checks it.'**
  String get ampImportAfter;

  /// No description provided for @ampImportHold.
  ///
  /// In en, this message translates to:
  /// **'Hold 2 s: import'**
  String get ampImportHold;

  /// No description provided for @ampImportHoldLiteral.
  ///
  /// In en, this message translates to:
  /// **'Hold 2 s: import 1:1'**
  String get ampImportHoldLiteral;

  /// No description provided for @ampImportDone.
  ///
  /// In en, this message translates to:
  /// **'Imported and confirmed by the amp.'**
  String get ampImportDone;

  /// No description provided for @newShowButton.
  ///
  /// In en, this message translates to:
  /// **'New show…'**
  String get newShowButton;

  /// No description provided for @startColShow.
  ///
  /// In en, this message translates to:
  /// **'Show'**
  String get startColShow;

  /// No description provided for @startColSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get startColSaved;

  /// No description provided for @startColAmps.
  ///
  /// In en, this message translates to:
  /// **'Amps'**
  String get startColAmps;

  /// No description provided for @startColGroups.
  ///
  /// In en, this message translates to:
  /// **'Groups'**
  String get startColGroups;

  /// No description provided for @startColScenes.
  ///
  /// In en, this message translates to:
  /// **'Scenes'**
  String get startColScenes;

  /// No description provided for @startHintDrop.
  ///
  /// In en, this message translates to:
  /// **'You can also drag show files into the window.'**
  String get startHintDrop;

  /// No description provided for @startEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No shows yet'**
  String get startEmptyTitle;

  /// No description provided for @startEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Create a new show or open a show file.'**
  String get startEmptyBody;

  /// No description provided for @startDemoBody.
  ///
  /// In en, this message translates to:
  /// **'Four simulated amps to try things out.'**
  String get startDemoBody;

  /// No description provided for @startMissingFile.
  ///
  /// In en, this message translates to:
  /// **'File missing'**
  String get startMissingFile;

  /// No description provided for @startFindFile.
  ///
  /// In en, this message translates to:
  /// **'Find…'**
  String get startFindFile;

  /// No description provided for @startFindFileSemantics.
  ///
  /// In en, this message translates to:
  /// **'{name}: file missing. Find the show file'**
  String startFindFileSemantics(String name);

  /// No description provided for @startVersion.
  ///
  /// In en, this message translates to:
  /// **'Version {version}'**
  String startVersion(String version);

  /// No description provided for @startAbout.
  ///
  /// In en, this message translates to:
  /// **'About the app'**
  String get startAbout;

  /// No description provided for @startDropHere.
  ///
  /// In en, this message translates to:
  /// **'Release to open the show file'**
  String get startDropHere;

  /// No description provided for @startRowSemantics.
  ///
  /// In en, this message translates to:
  /// **'{name}, saved {date}, {amps}, {groups}, {scenes}'**
  String startRowSemantics(String name, String date, String amps, String groups, String scenes);

  /// No description provided for @showMenuSemantics.
  ///
  /// In en, this message translates to:
  /// **'Actions for {name}'**
  String showMenuSemantics(String name);

  /// No description provided for @showMenuOpen.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get showMenuOpen;

  /// No description provided for @showMenuRename.
  ///
  /// In en, this message translates to:
  /// **'Rename…'**
  String get showMenuRename;

  /// No description provided for @showMenuDuplicate.
  ///
  /// In en, this message translates to:
  /// **'Duplicate'**
  String get showMenuDuplicate;

  /// No description provided for @showMenuRevealFinder.
  ///
  /// In en, this message translates to:
  /// **'Show in Finder'**
  String get showMenuRevealFinder;

  /// No description provided for @showMenuRevealExplorer.
  ///
  /// In en, this message translates to:
  /// **'Show in Explorer'**
  String get showMenuRevealExplorer;

  /// No description provided for @showMenuRevealFiles.
  ///
  /// In en, this message translates to:
  /// **'Show in Files'**
  String get showMenuRevealFiles;

  /// No description provided for @showMenuDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete…'**
  String get showMenuDelete;

  /// No description provided for @showRevealFailed.
  ///
  /// In en, this message translates to:
  /// **'The file could not be shown.'**
  String get showRevealFailed;

  /// No description provided for @renameShowTitle.
  ///
  /// In en, this message translates to:
  /// **'Rename show?'**
  String get renameShowTitle;

  /// No description provided for @renameShowConfirm.
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get renameShowConfirm;

  /// No description provided for @showNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get showNameLabel;

  /// No description provided for @showCopyWord.
  ///
  /// In en, this message translates to:
  /// **'copy'**
  String get showCopyWord;

  /// No description provided for @deleteShowConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get deleteShowConfirm;

  /// No description provided for @deleteShowMissingBody.
  ///
  /// In en, this message translates to:
  /// **'The show file is already gone. The entry is removed from the list. The amps keep their settings.'**
  String get deleteShowMissingBody;

  /// No description provided for @newShowDefaultName.
  ///
  /// In en, this message translates to:
  /// **'New show {date}'**
  String newShowDefaultName(String date);

  /// No description provided for @newShowGroups.
  ///
  /// In en, this message translates to:
  /// **'Create groups'**
  String get newShowGroups;

  /// No description provided for @newShowGroupsNone.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get newShowGroupsNone;

  /// No description provided for @newShowGroupsNoneHint.
  ///
  /// In en, this message translates to:
  /// **'The show starts without groups. You can create groups at any time. Nothing changes on the amps.'**
  String get newShowGroupsNoneHint;

  /// No description provided for @newShowGroupsHint.
  ///
  /// In en, this message translates to:
  /// **'Creates the empty groups {first} and {second}. You assign the channels afterwards. Nothing changes on the amps.'**
  String newShowGroupsHint(String first, String second);

  /// No description provided for @newShowCreate.
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get newShowCreate;

  /// No description provided for @emptyLiveAddIp.
  ///
  /// In en, this message translates to:
  /// **'Add by IP address…'**
  String get emptyLiveAddIp;

  /// No description provided for @addIpTitle.
  ///
  /// In en, this message translates to:
  /// **'Add an amp by IP address'**
  String get addIpTitle;

  /// No description provided for @addIpBody.
  ///
  /// In en, this message translates to:
  /// **'The app only reads the amp. Nothing is sent.'**
  String get addIpBody;

  /// No description provided for @addIpConfirm.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get addIpConfirm;

  /// No description provided for @ovColChannel.
  ///
  /// In en, this message translates to:
  /// **'Channel'**
  String get ovColChannel;

  /// No description provided for @ovColSignal.
  ///
  /// In en, this message translates to:
  /// **'dBFS'**
  String get ovColSignal;

  /// No description provided for @ovColGr.
  ///
  /// In en, this message translates to:
  /// **'GR dB'**
  String get ovColGr;

  /// No description provided for @ovColVp.
  ///
  /// In en, this message translates to:
  /// **'Vp'**
  String get ovColVp;

  /// No description provided for @ovColLoad.
  ///
  /// In en, this message translates to:
  /// **'Load Ω'**
  String get ovColLoad;

  /// No description provided for @ovColTemp.
  ///
  /// In en, this message translates to:
  /// **'°C'**
  String get ovColTemp;

  /// No description provided for @ovColStatus.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get ovColStatus;

  /// No description provided for @ovColLevel.
  ///
  /// In en, this message translates to:
  /// **'Level dB'**
  String get ovColLevel;

  /// No description provided for @ovColGroup.
  ///
  /// In en, this message translates to:
  /// **'Group'**
  String get ovColGroup;

  /// No description provided for @ovColGrHint.
  ///
  /// In en, this message translates to:
  /// **'Gain reduction of the limiter in dB (0 = no reduction).'**
  String get ovColGrHint;

  /// No description provided for @ovColVpHint.
  ///
  /// In en, this message translates to:
  /// **'Output voltage, peak, in volts.'**
  String get ovColVpHint;

  /// No description provided for @ovColLoadHint.
  ///
  /// In en, this message translates to:
  /// **'Load estimated from voltage and current (V / A). Only shown while current flows.'**
  String get ovColLoadHint;

  /// No description provided for @ovMeterUnverified.
  ///
  /// In en, this message translates to:
  /// **'Signal level from the amp\'s status message, shown in dBFS. The scale is derived and not yet checked on an amp.'**
  String get ovMeterUnverified;

  /// No description provided for @ovTempUnverified.
  ///
  /// In en, this message translates to:
  /// **'Channel temperature as the amp reports it. The unit °C is assumed and not yet checked on an amp.'**
  String get ovTempUnverified;

  /// No description provided for @ovLoadOpen.
  ///
  /// In en, this message translates to:
  /// **'open'**
  String get ovLoadOpen;

  /// No description provided for @ovClip.
  ///
  /// In en, this message translates to:
  /// **'Clip'**
  String get ovClip;

  /// No description provided for @ovPsu.
  ///
  /// In en, this message translates to:
  /// **'PSU {value} °C'**
  String ovPsu(String value);

  /// No description provided for @ovOfflineLine.
  ///
  /// In en, this message translates to:
  /// **'offline since {time} · {ip} · {count} channels in the show'**
  String ovOfflineLine(String time, String ip, int count);

  /// No description provided for @ovConnectingLine.
  ///
  /// In en, this message translates to:
  /// **'connecting · reading the state, nothing is sent'**
  String get ovConnectingLine;

  /// No description provided for @ovReconnect.
  ///
  /// In en, this message translates to:
  /// **'Reconnect'**
  String get ovReconnect;

  /// No description provided for @ovFindAmps.
  ///
  /// In en, this message translates to:
  /// **'Search the network for amps…'**
  String get ovFindAmps;

  /// No description provided for @ovSelectHint.
  ///
  /// In en, this message translates to:
  /// **'Click selects.'**
  String get ovSelectHint;

  /// No description provided for @ovStandbyOn.
  ///
  /// In en, this message translates to:
  /// **'In standby'**
  String get ovStandbyOn;

  /// No description provided for @ampMenuSemantics.
  ///
  /// In en, this message translates to:
  /// **'Actions for {amp}'**
  String ampMenuSemantics(String amp);

  /// No description provided for @ampMenuOpenPage.
  ///
  /// In en, this message translates to:
  /// **'Open amp page'**
  String get ampMenuOpenPage;

  /// No description provided for @ampMenuRename.
  ///
  /// In en, this message translates to:
  /// **'Rename…'**
  String get ampMenuRename;

  /// No description provided for @ampMenuLocation.
  ///
  /// In en, this message translates to:
  /// **'Change location…'**
  String get ampMenuLocation;

  /// No description provided for @ampMenuIdentify.
  ///
  /// In en, this message translates to:
  /// **'Flash'**
  String get ampMenuIdentify;

  /// No description provided for @ampMenuIdentifyHint.
  ///
  /// In en, this message translates to:
  /// **'to find it in the rack'**
  String get ampMenuIdentifyHint;

  /// No description provided for @ampMenuIdentifyStop.
  ///
  /// In en, this message translates to:
  /// **'Stop flashing'**
  String get ampMenuIdentifyStop;

  /// No description provided for @ampMenuIdentifyOlder.
  ///
  /// In en, this message translates to:
  /// **'firmware 1.19 only'**
  String get ampMenuIdentifyOlder;

  /// No description provided for @ampMenuStandby.
  ///
  /// In en, this message translates to:
  /// **'Standby…'**
  String get ampMenuStandby;

  /// No description provided for @ampMenuWake.
  ///
  /// In en, this message translates to:
  /// **'End standby…'**
  String get ampMenuWake;

  /// No description provided for @ampMenuRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove from show…'**
  String get ampMenuRemove;

  /// No description provided for @ampMenuScenario.
  ///
  /// In en, this message translates to:
  /// **'Demo scenario'**
  String get ampMenuScenario;

  /// No description provided for @renameAmpTitle.
  ///
  /// In en, this message translates to:
  /// **'Rename amp?'**
  String get renameAmpTitle;

  /// No description provided for @ampNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get ampNameLabel;

  /// No description provided for @locationTitle.
  ///
  /// In en, this message translates to:
  /// **'Change location?'**
  String get locationTitle;

  /// No description provided for @locationLabel.
  ///
  /// In en, this message translates to:
  /// **'Location'**
  String get locationLabel;

  /// No description provided for @locationHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. stage left. Leave empty to remove it.'**
  String get locationHint;

  /// No description provided for @removeAmpTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove {amp} from the show?'**
  String removeAmpTitle(String amp);

  /// No description provided for @removeAmpConfirm.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get removeAmpConfirm;

  /// No description provided for @standbyBodyQuiet.
  ///
  /// In en, this message translates to:
  /// **'Standby silences all four outputs of this amp.'**
  String get standbyBodyQuiet;

  /// No description provided for @standbyAffected.
  ///
  /// In en, this message translates to:
  /// **'Affected: {channels} (signal)'**
  String standbyAffected(String channels);

  /// No description provided for @standbyHold.
  ///
  /// In en, this message translates to:
  /// **'Hold 2 s: standby'**
  String get standbyHold;

  /// No description provided for @wakeTitle.
  ///
  /// In en, this message translates to:
  /// **'End standby of {amp}?'**
  String wakeTitle(String amp);

  /// No description provided for @wakeBody.
  ///
  /// In en, this message translates to:
  /// **'All four outputs play again at their current level.'**
  String get wakeBody;

  /// No description provided for @wakeHold.
  ///
  /// In en, this message translates to:
  /// **'Hold 2 s: end standby'**
  String get wakeHold;

  /// No description provided for @inspectorNoChannel.
  ///
  /// In en, this message translates to:
  /// **'No channel selected'**
  String get inspectorNoChannel;

  /// No description provided for @inspectorNoChannelHint.
  ///
  /// In en, this message translates to:
  /// **'Click a channel in the table.'**
  String get inspectorNoChannelHint;

  /// No description provided for @inspectorDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get inspectorDone;

  /// No description provided for @inspectorClose.
  ///
  /// In en, this message translates to:
  /// **'Close the inspector'**
  String get inspectorClose;

  /// No description provided for @liveVoltage.
  ///
  /// In en, this message translates to:
  /// **'Voltage'**
  String get liveVoltage;

  /// No description provided for @liveCurrent.
  ///
  /// In en, this message translates to:
  /// **'Current'**
  String get liveCurrent;

  /// No description provided for @liveLoad.
  ///
  /// In en, this message translates to:
  /// **'Load (estimated)'**
  String get liveLoad;

  /// No description provided for @liveTemp.
  ///
  /// In en, this message translates to:
  /// **'Temperature'**
  String get liveTemp;

  /// No description provided for @liveGr.
  ///
  /// In en, this message translates to:
  /// **'Gain reduction'**
  String get liveGr;

  /// No description provided for @delayInMetres.
  ///
  /// In en, this message translates to:
  /// **'Delay in metres'**
  String get delayInMetres;

  /// No description provided for @responseFootnoteOutput.
  ///
  /// In en, this message translates to:
  /// **'Crossover, EQ and FIR combined'**
  String get responseFootnoteOutput;

  /// No description provided for @responseFootnoteInput.
  ///
  /// In en, this message translates to:
  /// **'Crossover and EQ combined'**
  String get responseFootnoteInput;

  /// No description provided for @inputLevel.
  ///
  /// In en, this message translates to:
  /// **'Input level'**
  String get inputLevel;

  /// No description provided for @outputLevel.
  ///
  /// In en, this message translates to:
  /// **'Output level'**
  String get outputLevel;

  /// No description provided for @channelDelayMetres.
  ///
  /// In en, this message translates to:
  /// **'{channel} delay in metres'**
  String channelDelayMetres(String channel);

  /// No description provided for @inputMeterLabel.
  ///
  /// In en, this message translates to:
  /// **'Input'**
  String get inputMeterLabel;

  /// No description provided for @inputMeterHint.
  ///
  /// In en, this message translates to:
  /// **'Level the amp reports for this input (shown as on the vendor software). Not yet checked on an amp.'**
  String get inputMeterHint;

  /// No description provided for @inputMeterSemantics.
  ///
  /// In en, this message translates to:
  /// **'Input level {value}{clip}, not yet checked on an amp'**
  String inputMeterSemantics(String value, String clip);

  /// No description provided for @inputClipOn.
  ///
  /// In en, this message translates to:
  /// **', clipping'**
  String get inputClipOn;

  /// No description provided for @selectorInputs.
  ///
  /// In en, this message translates to:
  /// **'Inputs'**
  String get selectorInputs;

  /// No description provided for @selectorOutputs.
  ///
  /// In en, this message translates to:
  /// **'Outputs'**
  String get selectorOutputs;

  /// No description provided for @selectorWholeAmp.
  ///
  /// In en, this message translates to:
  /// **'Whole amp'**
  String get selectorWholeAmp;

  /// No description provided for @channelInLong.
  ///
  /// In en, this message translates to:
  /// **'Input {number}'**
  String channelInLong(int number);

  /// No description provided for @channelOutLong.
  ///
  /// In en, this message translates to:
  /// **'Output {number}'**
  String channelOutLong(int number);

  /// No description provided for @matrixMarked.
  ///
  /// In en, this message translates to:
  /// **'Marked: {channel}'**
  String matrixMarked(String channel);

  /// No description provided for @matrixAxes.
  ///
  /// In en, this message translates to:
  /// **'Inputs →\nOutputs ↓'**
  String get matrixAxes;

  /// No description provided for @matrixOffUnverified.
  ///
  /// In en, this message translates to:
  /// **'That \"off\" really means \"does not reach this output\" is not yet checked on an amp.'**
  String get matrixOffUnverified;

  /// No description provided for @matrixOnWord.
  ///
  /// In en, this message translates to:
  /// **'on'**
  String get matrixOnWord;

  /// No description provided for @matrixOffWord.
  ///
  /// In en, this message translates to:
  /// **'off'**
  String get matrixOffWord;

  /// No description provided for @matrixToggleHint.
  ///
  /// In en, this message translates to:
  /// **'switch the route on or off'**
  String get matrixToggleHint;

  /// No description provided for @matrixRoute.
  ///
  /// In en, this message translates to:
  /// **'Route'**
  String get matrixRoute;

  /// No description provided for @matrixOpenInput.
  ///
  /// In en, this message translates to:
  /// **'Open input {name}'**
  String matrixOpenInput(String name);

  /// No description provided for @matrixOpenOutput.
  ///
  /// In en, this message translates to:
  /// **'Open output {name}'**
  String matrixOpenOutput(String name);

  /// No description provided for @matrixTotal.
  ///
  /// In en, this message translates to:
  /// **'Total to output'**
  String get matrixTotal;

  /// No description provided for @matrixTotalParts.
  ///
  /// In en, this message translates to:
  /// **'Input {input} · Matrix {matrix} · Output {output}'**
  String matrixTotalParts(String input, String matrix, String output);

  /// No description provided for @matrixOpenPage.
  ///
  /// In en, this message translates to:
  /// **'Open matrix page'**
  String get matrixOpenPage;

  /// No description provided for @matrixGoToOutput.
  ///
  /// In en, this message translates to:
  /// **'On to output'**
  String get matrixGoToOutput;

  /// No description provided for @matrixBackToInput.
  ///
  /// In en, this message translates to:
  /// **'Back to input'**
  String get matrixBackToInput;

  /// No description provided for @channelRename.
  ///
  /// In en, this message translates to:
  /// **'Rename …'**
  String get channelRename;

  /// No description provided for @channelRenameSemantics.
  ///
  /// In en, this message translates to:
  /// **'Rename {channel}, current name {name}'**
  String channelRenameSemantics(String channel, String name);

  /// No description provided for @sourceAuto.
  ///
  /// In en, this message translates to:
  /// **'Automatic'**
  String get sourceAuto;

  /// No description provided for @sourceAutoNow.
  ///
  /// In en, this message translates to:
  /// **'Automatic (now {source})'**
  String sourceAutoNow(String source);

  /// No description provided for @sourceConnection.
  ///
  /// In en, this message translates to:
  /// **'Connection'**
  String get sourceConnection;

  /// No description provided for @sourceConnectionHint.
  ///
  /// In en, this message translates to:
  /// **'Which setting means which connection is derived from the amp’s memory and not yet checked on an amp.'**
  String get sourceConnectionHint;

  /// No description provided for @sourceNotAvailable.
  ///
  /// In en, this message translates to:
  /// **'This amp has no such connection'**
  String get sourceNotAvailable;

  /// No description provided for @analogJack.
  ///
  /// In en, this message translates to:
  /// **'Analog jack'**
  String get analogJack;

  /// No description provided for @analogJackHint.
  ///
  /// In en, this message translates to:
  /// **'Which analog jack feeds this input. Not yet checked on an amp.'**
  String get analogJackHint;

  /// No description provided for @analogJackItem.
  ///
  /// In en, this message translates to:
  /// **'In {n}'**
  String analogJackItem(int n);

  /// No description provided for @failoverTitle.
  ///
  /// In en, this message translates to:
  /// **'Switch on signal loss'**
  String get failoverTitle;

  /// No description provided for @failoverIntroActive.
  ///
  /// In en, this message translates to:
  /// **'If the active source drops below the threshold, the amp switches to the next one in line.'**
  String get failoverIntroActive;

  /// No description provided for @failoverIntroInactive.
  ///
  /// In en, this message translates to:
  /// **'Only with connection “Automatic”.'**
  String get failoverIntroInactive;

  /// No description provided for @gainMatchIntro.
  ///
  /// In en, this message translates to:
  /// **'Matches level and delay of the sources so nothing jumps when switching.'**
  String get gainMatchIntro;

  /// No description provided for @namesAnd.
  ///
  /// In en, this message translates to:
  /// **'{first} and {last}'**
  String namesAnd(String first, String last);

  /// No description provided for @xoTitle.
  ///
  /// In en, this message translates to:
  /// **'Crossover'**
  String get xoTitle;

  /// No description provided for @xoSummary.
  ///
  /// In en, this message translates to:
  /// **'High-pass {hp} · Low-pass {lp}'**
  String xoSummary(String hp, String lp);

  /// No description provided for @xoGraphSemantics.
  ///
  /// In en, this message translates to:
  /// **'{name} crossover curve, computed: {summary}'**
  String xoGraphSemantics(String name, String summary);

  /// No description provided for @legendCrossover.
  ///
  /// In en, this message translates to:
  /// **'Crossover'**
  String get legendCrossover;

  /// No description provided for @legendWholeChannel.
  ///
  /// In en, this message translates to:
  /// **'whole channel with PEQ'**
  String get legendWholeChannel;

  /// No description provided for @legendPeqTotal.
  ///
  /// In en, this message translates to:
  /// **'PEQ total'**
  String get legendPeqTotal;

  /// No description provided for @legendCrossoverOwnPage.
  ///
  /// In en, this message translates to:
  /// **'Crossover (own page)'**
  String get legendCrossoverOwnPage;

  /// No description provided for @eqComputedFs.
  ///
  /// In en, this message translates to:
  /// **'Computed, not measured'**
  String get eqComputedFs;

  /// No description provided for @xoGestures.
  ///
  /// In en, this message translates to:
  /// **'Drag a point: frequency · ⇧ fine'**
  String get xoGestures;

  /// No description provided for @xoGesturesTouch.
  ///
  /// In en, this message translates to:
  /// **'Drag a point: frequency'**
  String get xoGesturesTouch;

  /// No description provided for @peqGestures.
  ///
  /// In en, this message translates to:
  /// **'Drag a point: frequency and gain · Scroll: Q · ⇧ fine · Double click: values'**
  String get peqGestures;

  /// No description provided for @peqGesturesTouch.
  ///
  /// In en, this message translates to:
  /// **'Drag a point: frequency and gain · two fingers: Q'**
  String get peqGesturesTouch;

  /// No description provided for @passCardHp.
  ///
  /// In en, this message translates to:
  /// **'High-pass (HP)'**
  String get passCardHp;

  /// No description provided for @passCardLp.
  ///
  /// In en, this message translates to:
  /// **'Low-pass (LP)'**
  String get passCardLp;

  /// No description provided for @passFamilyLabel.
  ///
  /// In en, this message translates to:
  /// **'Characteristic'**
  String get passFamilyLabel;

  /// No description provided for @passSlope.
  ///
  /// In en, this message translates to:
  /// **'Slope'**
  String get passSlope;

  /// No description provided for @slopeUnit.
  ///
  /// In en, this message translates to:
  /// **'dB/oct'**
  String get slopeUnit;

  /// No description provided for @slopeNotForFamily.
  ///
  /// In en, this message translates to:
  /// **'Bessel and Linkwitz-Riley exist only with 12, 24 and 48 dB/oct.'**
  String get slopeNotForFamily;

  /// No description provided for @filterBypass.
  ///
  /// In en, this message translates to:
  /// **'Bypass filters'**
  String get filterBypass;

  /// No description provided for @bypassBanner.
  ///
  /// In en, this message translates to:
  /// **'Crossover and PEQ are bypassed. The signal passes without these filters.'**
  String get bypassBanner;

  /// No description provided for @bypassReenable.
  ///
  /// In en, this message translates to:
  /// **'Switch back on'**
  String get bypassReenable;

  /// No description provided for @peqTitle.
  ///
  /// In en, this message translates to:
  /// **'PEQ'**
  String get peqTitle;

  /// No description provided for @peqBypassNote.
  ///
  /// In en, this message translates to:
  /// **'Bypass acts on crossover and PEQ together'**
  String get peqBypassNote;

  /// No description provided for @eqMore.
  ///
  /// In en, this message translates to:
  /// **'More EQ actions'**
  String get eqMore;

  /// No description provided for @peqColOn.
  ///
  /// In en, this message translates to:
  /// **'On'**
  String get peqColOn;

  /// No description provided for @peqColBand.
  ///
  /// In en, this message translates to:
  /// **'Band'**
  String get peqColBand;

  /// No description provided for @peqColFreq.
  ///
  /// In en, this message translates to:
  /// **'Frequency Hz'**
  String get peqColFreq;

  /// No description provided for @peqColGain.
  ///
  /// In en, this message translates to:
  /// **'Gain dB'**
  String get peqColGain;

  /// No description provided for @chainBypassed.
  ///
  /// In en, this message translates to:
  /// **'bypassed'**
  String get chainBypassed;

  /// No description provided for @hpOffTitle.
  ///
  /// In en, this message translates to:
  /// **'Switch off the high-pass of {name}?'**
  String hpOffTitle(String name);

  /// No description provided for @hpOffBodyInput.
  ///
  /// In en, this message translates to:
  /// **'{name} feeds {outputs}.'**
  String hpOffBodyInput(String name, String outputs);

  /// No description provided for @hpOffWarnInput.
  ///
  /// In en, this message translates to:
  /// **'The high-pass at {freq} is gone. {outputs} then also get the lowest frequencies.'**
  String hpOffWarnInput(String freq, String outputs);

  /// No description provided for @hpOffWarnOutput.
  ///
  /// In en, this message translates to:
  /// **'The high-pass at {freq} is gone. The speaker then also gets the lowest frequencies.'**
  String hpOffWarnOutput(String freq);

  /// No description provided for @hpOffHold.
  ///
  /// In en, this message translates to:
  /// **'Hold 2 s: switch off'**
  String get hpOffHold;

  /// No description provided for @bypassTitle.
  ///
  /// In en, this message translates to:
  /// **'Bypass crossover and PEQ of {name}?'**
  String bypassTitle(String name);

  /// No description provided for @bypassBodyInput.
  ///
  /// In en, this message translates to:
  /// **'The input then runs without filters. It feeds {outputs}.'**
  String bypassBodyInput(String outputs);

  /// No description provided for @bypassBodyOutput.
  ///
  /// In en, this message translates to:
  /// **'The output then runs without filters.'**
  String get bypassBodyOutput;

  /// No description provided for @bypassUnverified.
  ///
  /// In en, this message translates to:
  /// **'What exactly the amp bypasses is not yet checked on an amp.'**
  String get bypassUnverified;

  /// No description provided for @bypassHold.
  ///
  /// In en, this message translates to:
  /// **'Hold 2 s: bypass'**
  String get bypassHold;

  /// No description provided for @gateExplain.
  ///
  /// In en, this message translates to:
  /// **'Mutes the output as soon as the signal falls below the threshold.'**
  String get gateExplain;

  /// No description provided for @gateFixedValue.
  ///
  /// In en, this message translates to:
  /// **'fixed in the amp, about −84 dBFS'**
  String get gateFixedValue;

  /// No description provided for @gateThresholdUnverified.
  ///
  /// In en, this message translates to:
  /// **'Not yet checked on an amp. The amp does not report whether the gate is open or closed.'**
  String get gateThresholdUnverified;

  /// No description provided for @gateFixedUnverified.
  ///
  /// In en, this message translates to:
  /// **'Fixed in the amp, not adjustable. The value is derived from the vendor software and not yet measured on an amp.'**
  String get gateFixedUnverified;

  /// No description provided for @gateSubHint.
  ///
  /// In en, this message translates to:
  /// **'Low-pass at {freq}, so this is a sub: the gate cuts off quiet bass and decays here.'**
  String gateSubHint(String freq);

  /// No description provided for @gateTurnOff.
  ///
  /// In en, this message translates to:
  /// **'Switch gate off'**
  String get gateTurnOff;

  /// No description provided for @groupSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Group · {count, plural, =0{no channels} =1{1 channel} other{{count} channels}} in {amps, plural, =0{no amp} =1{1 amp} other{{amps} amps}}'**
  String groupSubtitle(int count, int amps);

  /// No description provided for @pageConfirmedAt.
  ///
  /// In en, this message translates to:
  /// **'confirmed by the amp {time}'**
  String pageConfirmedAt(String time);

  /// No description provided for @pageConfirmed.
  ///
  /// In en, this message translates to:
  /// **'confirmed by the amp'**
  String get pageConfirmed;

  /// No description provided for @pageSending.
  ///
  /// In en, this message translates to:
  /// **'sending …'**
  String get pageSending;

  /// No description provided for @pageDeviating.
  ///
  /// In en, this message translates to:
  /// **'values differ from the amp'**
  String get pageDeviating;

  /// No description provided for @pageShowOnly.
  ///
  /// In en, this message translates to:
  /// **'only in the show'**
  String get pageShowOnly;

  /// No description provided for @groupMenu.
  ///
  /// In en, this message translates to:
  /// **'More for this group'**
  String get groupMenu;

  /// No description provided for @groupRename.
  ///
  /// In en, this message translates to:
  /// **'Rename …'**
  String get groupRename;

  /// No description provided for @groupRenameTitle.
  ///
  /// In en, this message translates to:
  /// **'Rename group?'**
  String get groupRenameTitle;

  /// No description provided for @groupRenameConfirm.
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get groupRenameConfirm;

  /// No description provided for @groupDeleteMenu.
  ///
  /// In en, this message translates to:
  /// **'Delete group …'**
  String get groupDeleteMenu;

  /// No description provided for @groupDeleteBodyEmpty.
  ///
  /// In en, this message translates to:
  /// **'The group has no channels. Nothing changes on the amp.'**
  String get groupDeleteBodyEmpty;

  /// No description provided for @groupDeleteUndo.
  ///
  /// In en, this message translates to:
  /// **'Can be undone.'**
  String get groupDeleteUndo;

  /// No description provided for @groupChannels.
  ///
  /// In en, this message translates to:
  /// **'Channels'**
  String get groupChannels;

  /// No description provided for @groupColChannel.
  ///
  /// In en, this message translates to:
  /// **'Channel'**
  String get groupColChannel;

  /// No description provided for @groupColAmpOutput.
  ///
  /// In en, this message translates to:
  /// **'Amp · output'**
  String get groupColAmpOutput;

  /// No description provided for @groupColChannelAmp.
  ///
  /// In en, this message translates to:
  /// **'Channel · amp'**
  String get groupColChannelAmp;

  /// No description provided for @groupColState.
  ///
  /// In en, this message translates to:
  /// **'State'**
  String get groupColState;

  /// No description provided for @groupColEq.
  ///
  /// In en, this message translates to:
  /// **'Group EQ'**
  String get groupColEq;

  /// No description provided for @groupMemberBands.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Band {list}} other{Bands {list}}}'**
  String groupMemberBands(int count, String list);

  /// No description provided for @groupMemberExcluded.
  ///
  /// In en, this message translates to:
  /// **'left out'**
  String get groupMemberExcluded;

  /// No description provided for @groupMemberConflict.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{band {list} in use} other{bands {list} in use}}'**
  String groupMemberConflict(int count, String list);

  /// No description provided for @groupMemberMenu.
  ///
  /// In en, this message translates to:
  /// **'More for {name}'**
  String groupMemberMenu(String name);

  /// No description provided for @groupMemberOpen.
  ///
  /// In en, this message translates to:
  /// **'Open channel'**
  String get groupMemberOpen;

  /// No description provided for @groupMemberLeaveOut.
  ///
  /// In en, this message translates to:
  /// **'Leave out of the group EQ'**
  String get groupMemberLeaveOut;

  /// No description provided for @groupMemberRemoveMenu.
  ///
  /// In en, this message translates to:
  /// **'Remove from group'**
  String get groupMemberRemoveMenu;

  /// No description provided for @groupEqUses.
  ///
  /// In en, this message translates to:
  /// **'uses {count, plural, =1{band {list}} other{bands {list}}} of every channel'**
  String groupEqUses(int count, String list);

  /// No description provided for @groupEqNoBands.
  ///
  /// In en, this message translates to:
  /// **'uses no bands yet'**
  String get groupEqNoBands;

  /// No description provided for @groupEqChange.
  ///
  /// In en, this message translates to:
  /// **'Change bands …'**
  String get groupEqChange;

  /// No description provided for @groupEqNote.
  ///
  /// In en, this message translates to:
  /// **'Crossover and the other bands stay per channel. In the channels the group bands are marked square and dotted. Curve computed, not measured.'**
  String get groupEqNote;

  /// No description provided for @listAnd.
  ///
  /// In en, this message translates to:
  /// **'{a} and {b}'**
  String listAnd(String a, String b);

  /// No description provided for @groupColLevel.
  ///
  /// In en, this message translates to:
  /// **'Level'**
  String get groupColLevel;

  /// No description provided for @eventLogDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get eventLogDone;

  /// No description provided for @problemResendLimiterOff.
  ///
  /// In en, this message translates to:
  /// **'Sending again switches the limiter off: the speaker is no longer protected by it.'**
  String get problemResendLimiterOff;

  /// No description provided for @evBlockIdentify.
  ///
  /// In en, this message translates to:
  /// **'Identify'**
  String get evBlockIdentify;

  /// No description provided for @problemsSectionResolved.
  ///
  /// In en, this message translates to:
  /// **'Recently solved'**
  String get problemsSectionResolved;

  /// No description provided for @problemsSectionNow.
  ///
  /// In en, this message translates to:
  /// **'Now'**
  String get problemsSectionNow;

  /// No description provided for @problemToday.
  ///
  /// In en, this message translates to:
  /// **'today {time}'**
  String problemToday(String time);

  /// No description provided for @problemLoadLast.
  ///
  /// In en, this message translates to:
  /// **'Load last'**
  String get problemLoadLast;

  /// No description provided for @eventLogColEvent.
  ///
  /// In en, this message translates to:
  /// **'Event'**
  String get eventLogColEvent;

  /// No description provided for @evWriteDeviatingValues.
  ///
  /// In en, this message translates to:
  /// **'{what}: value differs (sent {sent}, amp {amp})'**
  String evWriteDeviatingValues(String what, String sent, String amp);

  /// No description provided for @problemSinceAgo.
  ///
  /// In en, this message translates to:
  /// **'since {time} ({minutes} min ago)'**
  String problemSinceAgo(String time, int minutes);

  /// No description provided for @problemsHintTap.
  ///
  /// In en, this message translates to:
  /// **'Choose: go to the spot'**
  String get problemsHintTap;

  /// No description provided for @problemsHintClick.
  ///
  /// In en, this message translates to:
  /// **'Click: go to the spot'**
  String get problemsHintClick;

  /// No description provided for @evUnmuted.
  ///
  /// In en, this message translates to:
  /// **'unmuted'**
  String get evUnmuted;

  /// No description provided for @problemChLoadLostTitle.
  ///
  /// In en, this message translates to:
  /// **'Load lost'**
  String get problemChLoadLostTitle;

  /// No description provided for @evDeviceDeviating.
  ///
  /// In en, this message translates to:
  /// **'Values differ from what was sent'**
  String get evDeviceDeviating;

  /// No description provided for @problemResendBypass.
  ///
  /// In en, this message translates to:
  /// **'Sending again bypasses the filters: crossover and PEQ no longer act.'**
  String get problemResendBypass;

  /// No description provided for @problemResendHpOff.
  ///
  /// In en, this message translates to:
  /// **'Sending again switches the high-pass off: the speaker then also gets the lowest frequencies.'**
  String get problemResendHpOff;

  /// No description provided for @problemChannelNamed.
  ///
  /// In en, this message translates to:
  /// **'{channel} “{name}”'**
  String problemChannelNamed(String channel, String name);

  /// No description provided for @eventLogAllAmps.
  ///
  /// In en, this message translates to:
  /// **'All amps'**
  String get eventLogAllAmps;

  /// No description provided for @eventLogToday.
  ///
  /// In en, this message translates to:
  /// **'today, {date}'**
  String eventLogToday(String date);

  /// No description provided for @evMuted.
  ///
  /// In en, this message translates to:
  /// **'muted'**
  String get evMuted;

  /// No description provided for @evDeviceOffline.
  ///
  /// In en, this message translates to:
  /// **'Offline, no longer answering'**
  String get evDeviceOffline;

  /// No description provided for @problemChLoadLostCause.
  ///
  /// In en, this message translates to:
  /// **'This output drove a speaker earlier in this session. Now the amp sees no load: a plug came loose, a cable broke or the speaker failed.'**
  String get problemChLoadLostCause;

  /// No description provided for @problemResendRaise.
  ///
  /// In en, this message translates to:
  /// **'The amp has a lower value. Sending again raises the limiter: the speaker gets more voltage.'**
  String get problemResendRaise;

  /// No description provided for @problemsEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No amps in the show yet.} =1{The amp is connected, all values confirmed.} other{All {count} amps connected, all values confirmed.}}'**
  String problemsEmptyBody(int count);

  /// No description provided for @problemToChannel.
  ///
  /// In en, this message translates to:
  /// **'Go to channel'**
  String get problemToChannel;

  /// No description provided for @problemsRecentCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 came and went} other{{count} came and went}}'**
  String problemsRecentCount(int count);

  /// No description provided for @problemsSectionRecent.
  ///
  /// In en, this message translates to:
  /// **'Came and went'**
  String get problemsSectionRecent;

  /// No description provided for @problemsRecentTrail.
  ///
  /// In en, this message translates to:
  /// **'since you last looked'**
  String get problemsRecentTrail;

  /// No description provided for @evWith.
  ///
  /// In en, this message translates to:
  /// **'{text}: {value}'**
  String evWith(String text, String value);

  /// No description provided for @problemSeen.
  ///
  /// In en, this message translates to:
  /// **'Seen'**
  String get problemSeen;

  /// No description provided for @problemSupportSummary.
  ///
  /// In en, this message translates to:
  /// **'Code, IP, firmware'**
  String get problemSupportSummary;

  /// No description provided for @problemChannelTemp.
  ///
  /// In en, this message translates to:
  /// **'Channel temperature'**
  String get problemChannelTemp;

  /// No description provided for @problemResendHold.
  ///
  /// In en, this message translates to:
  /// **'Hold 2 s: send again'**
  String get problemResendHold;

  /// No description provided for @eventLogAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get eventLogAll;

  /// No description provided for @evChangedOnDevice.
  ///
  /// In en, this message translates to:
  /// **'{what} changed on the amp'**
  String evChangedOnDevice(String what);

  /// No description provided for @problemBackOnline.
  ///
  /// In en, this message translates to:
  /// **'{amp} back online'**
  String problemBackOnline(String amp);

  /// No description provided for @problemEnded.
  ///
  /// In en, this message translates to:
  /// **'{title} over'**
  String problemEnded(String title);

  /// No description provided for @evValuesDiffer.
  ///
  /// In en, this message translates to:
  /// **'{text}, {count, plural, =1{1 value differs} other{{count} values differ}}'**
  String evValuesDiffer(String text, int count);

  /// No description provided for @eventLogColAmp.
  ///
  /// In en, this message translates to:
  /// **'Amp'**
  String get eventLogColAmp;

  /// No description provided for @evAmpsFailed.
  ///
  /// In en, this message translates to:
  /// **'{text}, {count, plural, =1{1 amp not confirmed} other{{count} amps not confirmed}}'**
  String evAmpsFailed(String text, int count);

  /// No description provided for @evValues.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 value} other{{count} values}}'**
  String evValues(int count);

  /// No description provided for @problemsHintsTrail.
  ///
  /// In en, this message translates to:
  /// **'not counted'**
  String get problemsHintsTrail;

  /// No description provided for @problemFromTo.
  ///
  /// In en, this message translates to:
  /// **'{from} to {to}'**
  String problemFromTo(String from, String to);

  /// No description provided for @problemsSectionHints.
  ///
  /// In en, this message translates to:
  /// **'Hints'**
  String get problemsSectionHints;

  /// No description provided for @problemChLoadLostAction.
  ///
  /// In en, this message translates to:
  /// **'Check plug, cable and speaker on this output.'**
  String get problemChLoadLostAction;

  /// No description provided for @evBlockName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get evBlockName;

  /// No description provided for @eventLogColTime.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get eventLogColTime;

  /// No description provided for @evNamed.
  ///
  /// In en, this message translates to:
  /// **'{text}: “{name}”'**
  String evNamed(String text, String name);

  /// No description provided for @evDeviceError.
  ///
  /// In en, this message translates to:
  /// **'Amp reports an error'**
  String get evDeviceError;

  /// No description provided for @syncColShow.
  ///
  /// In en, this message translates to:
  /// **'In the show'**
  String get syncColShow;

  /// No description provided for @syncColAmp.
  ///
  /// In en, this message translates to:
  /// **'In the amp'**
  String get syncColAmp;

  /// No description provided for @syncShowAll.
  ///
  /// In en, this message translates to:
  /// **'Show all {count} differences'**
  String syncShowAll(int count);

  /// No description provided for @syncShowLess.
  ///
  /// In en, this message translates to:
  /// **'Show fewer'**
  String get syncShowLess;

  /// No description provided for @syncMatches.
  ///
  /// In en, this message translates to:
  /// **'matches the show'**
  String get syncMatches;

  /// No description provided for @syncNothingToDo.
  ///
  /// In en, this message translates to:
  /// **'nothing to do'**
  String get syncNothingToDo;

  /// No description provided for @syncAssign.
  ///
  /// In en, this message translates to:
  /// **'Assign another amp …'**
  String get syncAssign;

  /// No description provided for @syncAssignShort.
  ///
  /// In en, this message translates to:
  /// **'Assign …'**
  String get syncAssignShort;

  /// No description provided for @syncOtherDeviceNote.
  ///
  /// In en, this message translates to:
  /// **'Another amp answers at this IP. The app sends it nothing. The show keeps its state for {amp}.'**
  String syncOtherDeviceNote(String amp);

  /// No description provided for @syncNotFoundNote.
  ///
  /// In en, this message translates to:
  /// **'No amp answers at this IP. The app sends nothing. The show keeps its state for {amp}.'**
  String syncNotFoundNote(String amp);

  /// No description provided for @syncMismatchNote.
  ///
  /// In en, this message translates to:
  /// **'Firmware or power of this amp do not fit the show. The app sends nothing. The show keeps its state for {amp}.'**
  String syncMismatchNote(String amp);

  /// No description provided for @syncTakeNote.
  ///
  /// In en, this message translates to:
  /// **'The show takes the amp\'s state. The sound does not change.'**
  String get syncTakeNote;

  /// No description provided for @syncDangerRaise.
  ///
  /// In en, this message translates to:
  /// **'{channel}: the limiter rises. That can damage the speaker.'**
  String syncDangerRaise(String channel);

  /// No description provided for @syncDangerLimiterOff.
  ///
  /// In en, this message translates to:
  /// **'{channel}: the limiter is switched off and no longer protects the speaker.'**
  String syncDangerLimiterOff(String channel);

  /// No description provided for @syncDangerHpOff.
  ///
  /// In en, this message translates to:
  /// **'{channel}: the high-pass is switched off. The speaker then gets even the lowest frequencies.'**
  String syncDangerHpOff(String channel);

  /// No description provided for @syncDangerBypass.
  ///
  /// In en, this message translates to:
  /// **'{channel}: the filters are bypassed. Crossover and PEQ no longer work.'**
  String syncDangerBypass(String channel);

  /// No description provided for @syncSendInfo.
  ///
  /// In en, this message translates to:
  /// **'Sending replaces all settings of the amp, FIR filters too. The sound may drop out for about 1 second.'**
  String get syncSendInfo;

  /// No description provided for @syncLater.
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get syncLater;

  /// No description provided for @syncSummarySend.
  ///
  /// In en, this message translates to:
  /// **'{count} send'**
  String syncSummarySend(int count);

  /// No description provided for @syncSummaryTake.
  ///
  /// In en, this message translates to:
  /// **'{count} from amp'**
  String syncSummaryTake(int count);

  /// No description provided for @syncApply.
  ///
  /// In en, this message translates to:
  /// **'Apply ({summary})'**
  String syncApply(String summary);

  /// No description provided for @syncApplyHold.
  ///
  /// In en, this message translates to:
  /// **'Hold 2 s: apply ({summary})'**
  String syncApplyHold(String summary);

  /// No description provided for @syncHoldNote.
  ///
  /// In en, this message translates to:
  /// **'“Later” leaves everything as it is. The bar at the top reminds you.'**
  String get syncHoldNote;

  /// No description provided for @syncHoldNoteDanger.
  ///
  /// In en, this message translates to:
  /// **'Red, because a limiter rises or a protection goes away.'**
  String get syncHoldNoteDanger;

  /// No description provided for @syncDoneTitle.
  ///
  /// In en, this message translates to:
  /// **'Done: show and amps match'**
  String get syncDoneTitle;

  /// No description provided for @syncDoneTitlePartial.
  ///
  /// In en, this message translates to:
  /// **'Not everything arrived'**
  String get syncDoneTitlePartial;

  /// No description provided for @syncResultSent.
  ///
  /// In en, this message translates to:
  /// **'sent and checked on the amp · {count, plural, =1{1 value} other{{count} values}}'**
  String syncResultSent(int count);

  /// No description provided for @syncResultNotAll.
  ///
  /// In en, this message translates to:
  /// **'not everything arrived · {count, plural, =1{1 value still differs} other{{count} values still differ}}'**
  String syncResultNotAll(int count);

  /// No description provided for @syncResultTaken.
  ///
  /// In en, this message translates to:
  /// **'show took the amp\'s state'**
  String get syncResultTaken;

  /// No description provided for @syncResultMatched.
  ///
  /// In en, this message translates to:
  /// **'already matched'**
  String get syncResultMatched;

  /// No description provided for @syncResultUnassigned.
  ///
  /// In en, this message translates to:
  /// **'not assigned · show keeps its state'**
  String get syncResultUnassigned;

  /// No description provided for @syncDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get syncDone;

  /// No description provided for @syncAssignTitle.
  ///
  /// In en, this message translates to:
  /// **'Assign {amp}'**
  String syncAssignTitle(String amp);

  /// No description provided for @syncAssignIntro.
  ///
  /// In en, this message translates to:
  /// **'Which amp is {amp}? The app then compares and asks which state counts. Nothing is sent.'**
  String syncAssignIntro(String amp);

  /// No description provided for @syncAssignHere.
  ///
  /// In en, this message translates to:
  /// **'replacement at the same IP'**
  String get syncAssignHere;

  /// No description provided for @syncAssignNone.
  ///
  /// In en, this message translates to:
  /// **'No fitting amp is connected.'**
  String get syncAssignNone;

  /// No description provided for @syncFirNone.
  ///
  /// In en, this message translates to:
  /// **'no FIR'**
  String get syncFirNone;

  /// No description provided for @syncFirOther.
  ///
  /// In en, this message translates to:
  /// **'other filter'**
  String get syncFirOther;

  /// No description provided for @syncOtherValues.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 other value} other{{count} other values}}'**
  String syncOtherValues(int count);

  /// No description provided for @syncChanged.
  ///
  /// In en, this message translates to:
  /// **'different'**
  String get syncChanged;

  /// No description provided for @syncOff.
  ///
  /// In en, this message translates to:
  /// **'off'**
  String get syncOff;

  /// No description provided for @confirmShowOnlyPrepared.
  ///
  /// In en, this message translates to:
  /// **'Only in the show · {count, plural, =1{1 change} other{{count} changes}} on this page, not sent yet'**
  String confirmShowOnlyPrepared(int count);

  /// No description provided for @ovPrepared.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 change prepared} other{{count} changes prepared}}'**
  String ovPrepared(int count);

  /// No description provided for @channelBarNotConnected.
  ///
  /// In en, this message translates to:
  /// **'not connected'**
  String get channelBarNotConnected;

  /// No description provided for @offlineAddHint.
  ///
  /// In en, this message translates to:
  /// **'Adding amps only works when the amps are connected.'**
  String get offlineAddHint;

  /// No description provided for @outShowSum.
  ///
  /// In en, this message translates to:
  /// **'Show sum'**
  String get outShowSum;

  /// No description provided for @outSumExplain.
  ///
  /// In en, this message translates to:
  /// **'Sum = both outputs added electrically, with their whole paths (input filters, matrix, crossover, EQ, FIR, delay, polarity and level). Without speakers and room.'**
  String get outSumExplain;

  /// No description provided for @outSumExplainShort.
  ///
  /// In en, this message translates to:
  /// **'added electrically, without speakers and room'**
  String get outSumExplainShort;

  /// No description provided for @outSumOnlyResponse.
  ///
  /// In en, this message translates to:
  /// **'The sum is shown in the frequency response only.'**
  String get outSumOnlyResponse;

  /// No description provided for @outPathFrom.
  ///
  /// In en, this message translates to:
  /// **'Path from input {input}'**
  String outPathFrom(String input);

  /// No description provided for @outPathFromLoudest.
  ///
  /// In en, this message translates to:
  /// **'Path from input {input} (loudest of {count})'**
  String outPathFromLoudest(String input, int count);

  /// No description provided for @outPathNoInput.
  ///
  /// In en, this message translates to:
  /// **'No input routed: output alone'**
  String get outPathNoInput;

  /// No description provided for @legendWholePath.
  ///
  /// In en, this message translates to:
  /// **'{channel} whole path'**
  String legendWholePath(String channel);

  /// No description provided for @legendSum.
  ///
  /// In en, this message translates to:
  /// **'Sum'**
  String get legendSum;

  /// No description provided for @legendGroupBands.
  ///
  /// In en, this message translates to:
  /// **'Bands of group {group}'**
  String legendGroupBands(String group);

  /// No description provided for @outMarkerPhase.
  ///
  /// In en, this message translates to:
  /// **'Crossover {freq} · difference {deg}°'**
  String outMarkerPhase(String freq, String deg);

  /// No description provided for @outMarkerDelay.
  ///
  /// In en, this message translates to:
  /// **'Crossover {freq} · {channel} {ms} ms later'**
  String outMarkerDelay(String freq, String channel, String ms);

  /// No description provided for @outMarkerSame.
  ///
  /// In en, this message translates to:
  /// **'Crossover {freq} · same delay'**
  String outMarkerSame(String freq);

  /// No description provided for @outPhaseFootnote.
  ///
  /// In en, this message translates to:
  /// **'Phase incl. delay and polarity from the bar above. {path}. Computed, not measured · 48 kHz'**
  String outPhaseFootnote(String path);

  /// No description provided for @outDelayFootnote.
  ///
  /// In en, this message translates to:
  /// **'Delay incl. delay from the bar above, FIR latency compensated. {path}. Computed, not measured · 48 kHz'**
  String outDelayFootnote(String path);

  /// No description provided for @outPhaseRange.
  ///
  /// In en, this message translates to:
  /// **'±180°'**
  String get outPhaseRange;

  /// No description provided for @outDelayRange.
  ///
  /// In en, this message translates to:
  /// **'0 … {ms} ms'**
  String outDelayRange(String ms);

  /// No description provided for @peqColGroup.
  ///
  /// In en, this message translates to:
  /// **'Belongs to'**
  String get peqColGroup;

  /// No description provided for @groupChip.
  ///
  /// In en, this message translates to:
  /// **'Group {group}'**
  String groupChip(String group);

  /// No description provided for @eqGroupAskDetachNote.
  ///
  /// In en, this message translates to:
  /// **'“Only this channel” takes all group bands of {channel} out of the group. They keep their values and then belong to this channel.'**
  String eqGroupAskDetachNote(String channel);

  /// No description provided for @xoPresetLocked.
  ///
  /// In en, this message translates to:
  /// **'The crossover belongs to speaker preset “{name}”. To change it, unlock above.'**
  String xoPresetLocked(String name);

  /// No description provided for @outViewSemantics.
  ///
  /// In en, this message translates to:
  /// **'{view} of {channel}, {path}, computed'**
  String outViewSemantics(String view, String channel, String path);

  /// No description provided for @outViewLabel.
  ///
  /// In en, this message translates to:
  /// **'View'**
  String get outViewLabel;

  /// No description provided for @firInfoLine.
  ///
  /// In en, this message translates to:
  /// **'{taps} taps · {ms} ms long · stored in the amp'**
  String firInfoLine(int taps, String ms);

  /// No description provided for @firTapsUnverified.
  ///
  /// In en, this message translates to:
  /// **'How exactly the amp uses the taps is not yet checked on an amp.'**
  String get firTapsUnverified;

  /// No description provided for @legendFir.
  ///
  /// In en, this message translates to:
  /// **'FIR'**
  String get legendFir;

  /// No description provided for @legendWholeChannelFir.
  ///
  /// In en, this message translates to:
  /// **'whole channel (crossover, PEQ, FIR)'**
  String get legendWholeChannelFir;

  /// No description provided for @firGraphSemantics.
  ///
  /// In en, this message translates to:
  /// **'FIR curve of {channel}, {name}, computed'**
  String firGraphSemantics(String channel, String name);

  /// No description provided for @firViewSemantics.
  ///
  /// In en, this message translates to:
  /// **'{view} of the FIR of {channel}, computed'**
  String firViewSemantics(String view, String channel);

  /// No description provided for @firStatusMatches.
  ///
  /// In en, this message translates to:
  /// **'Read back: matches the file'**
  String get firStatusMatches;

  /// No description provided for @firStatusRead.
  ///
  /// In en, this message translates to:
  /// **'Read from the amp'**
  String get firStatusRead;

  /// No description provided for @firOffTitle.
  ///
  /// In en, this message translates to:
  /// **'Switch off the FIR of {channel}?'**
  String firOffTitle(String channel);

  /// No description provided for @firOffWarn.
  ///
  /// In en, this message translates to:
  /// **'“{name}” is active right now. If the FIR contains protective filtering for the speaker, it is gone and the sound changes audibly.'**
  String firOffWarn(String name);

  /// No description provided for @firOffHold.
  ///
  /// In en, this message translates to:
  /// **'Hold 2 s: switch off'**
  String get firOffHold;

  /// No description provided for @firRemoveHold.
  ///
  /// In en, this message translates to:
  /// **'Hold 2 s: remove'**
  String get firRemoveHold;

  /// No description provided for @firSceneNoteUnmanaged.
  ///
  /// In en, this message translates to:
  /// **'The FIR is stored in the amp. The amp\'s scenes do not change it, and this show file does not take this amp\'s FIR along.'**
  String get firSceneNoteUnmanaged;

  /// No description provided for @firMaxBoostLabel.
  ///
  /// In en, this message translates to:
  /// **'Largest boost'**
  String get firMaxBoostLabel;

  /// No description provided for @firMaxBoost.
  ///
  /// In en, this message translates to:
  /// **'{db} dB at {freq}'**
  String firMaxBoost(String db, String freq);

  /// No description provided for @firNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Name in the amp'**
  String get firNameLabel;

  /// No description provided for @firNameHint.
  ///
  /// In en, this message translates to:
  /// **'at most 32 characters'**
  String get firNameHint;

  /// No description provided for @firBoostWarn.
  ///
  /// In en, this message translates to:
  /// **'This FIR boosts by more than 6 dB. If the file is not meant for this speaker, that can overload it.'**
  String get firBoostWarn;

  /// No description provided for @firBoostHold.
  ///
  /// In en, this message translates to:
  /// **'Hold 2 s: load'**
  String get firBoostHold;

  /// No description provided for @problemChDeqActiveTitle.
  ///
  /// In en, this message translates to:
  /// **'Dyn. EQ on'**
  String get problemChDeqActiveTitle;

  /// No description provided for @problemChDeqActiveCause.
  ///
  /// In en, this message translates to:
  /// **'The dynamic EQ of this output is switched on. What it does to the signal is not checked on any amp.'**
  String get problemChDeqActiveCause;

  /// No description provided for @problemChDeqActiveAction.
  ///
  /// In en, this message translates to:
  /// **'If you do not need it, switch it off on the “Dyn. EQ” page of the output.'**
  String get problemChDeqActiveAction;

  /// No description provided for @chainDeqOn.
  ///
  /// In en, this message translates to:
  /// **'on · unchecked'**
  String get chainDeqOn;

  /// No description provided for @deqSummaryOn.
  ///
  /// In en, this message translates to:
  /// **'on · effect not checked'**
  String get deqSummaryOn;

  /// No description provided for @deqOnInAmp.
  ///
  /// In en, this message translates to:
  /// **'switched on in the amp'**
  String get deqOnInAmp;

  /// No description provided for @deqOffInAmp.
  ///
  /// In en, this message translates to:
  /// **'off (factory state)'**
  String get deqOffInAmp;

  /// No description provided for @deqWarn.
  ///
  /// In en, this message translates to:
  /// **'What this block does to the signal is not checked on any amp. It can make the output quieter unnoticed.'**
  String get deqWarn;

  /// No description provided for @deqTurnOff.
  ///
  /// In en, this message translates to:
  /// **'Switch off'**
  String get deqTurnOff;

  /// No description provided for @deqBandsLabel.
  ///
  /// In en, this message translates to:
  /// **'Bands'**
  String get deqBandsLabel;

  /// No description provided for @deqCrossoversLabel.
  ///
  /// In en, this message translates to:
  /// **'Crossover frequencies'**
  String get deqCrossoversLabel;

  /// No description provided for @deqCurveLabel.
  ///
  /// In en, this message translates to:
  /// **'Curve per band'**
  String get deqCurveLabel;

  /// No description provided for @deqCurveUnknown.
  ///
  /// In en, this message translates to:
  /// **'Meaning unknown'**
  String get deqCurveUnknown;

  /// No description provided for @deqUnverifiedNote.
  ///
  /// In en, this message translates to:
  /// **'The dyn. EQ is off from the factory. The amp stores these values, their effect is not yet checked on an amp.'**
  String get deqUnverifiedNote;

  /// No description provided for @limiterSummary.
  ///
  /// In en, this message translates to:
  /// **'RMS {rms} Vrms · Peak {peak} Vp'**
  String limiterSummary(String rms, String peak);

  /// No description provided for @limiterSummaryOff.
  ///
  /// In en, this message translates to:
  /// **'{name} off'**
  String limiterSummaryOff(String name);

  /// No description provided for @limiterGrActive.
  ///
  /// In en, this message translates to:
  /// **'{value} dB · limiting'**
  String limiterGrActive(String value);

  /// No description provided for @limiterGrIdle.
  ///
  /// In en, this message translates to:
  /// **'{value} dB · not limiting'**
  String limiterGrIdle(String value);

  /// No description provided for @limiterPowerAt.
  ///
  /// In en, this message translates to:
  /// **'≈ {watts} W into {ohms} Ω'**
  String limiterPowerAt(String watts, String ohms);

  /// No description provided for @limiterPeakFromRms.
  ///
  /// In en, this message translates to:
  /// **'= {rms} Vrms × 1.41'**
  String limiterPeakFromRms(String rms);

  /// No description provided for @limiterScaleMax.
  ///
  /// In en, this message translates to:
  /// **'max {value} {unit}'**
  String limiterScaleMax(String value, String unit);

  /// No description provided for @limiterLimitMark.
  ///
  /// In en, this message translates to:
  /// **'Speaker'**
  String get limiterLimitMark;

  /// No description provided for @limiterReleaseUnit.
  ///
  /// In en, this message translates to:
  /// **'× Attack'**
  String get limiterReleaseUnit;

  /// No description provided for @limiterReleaseMs.
  ///
  /// In en, this message translates to:
  /// **'= {ms} ms'**
  String limiterReleaseMs(String ms);

  /// No description provided for @limiterAutoSets.
  ///
  /// In en, this message translates to:
  /// **'sets Attack {attack} ms and Release {release} × Attack'**
  String limiterAutoSets(int attack, int release);

  /// No description provided for @limiterInDsp.
  ///
  /// In en, this message translates to:
  /// **'In the DSP'**
  String get limiterInDsp;

  /// No description provided for @limiterNotAssigned.
  ///
  /// In en, this message translates to:
  /// **'not confirmed'**
  String get limiterNotAssigned;

  /// No description provided for @limiterDeviation.
  ///
  /// In en, this message translates to:
  /// **'Amp holds {device}, sent {sent}'**
  String limiterDeviation(String device, String sent);

  /// No description provided for @limiterResend.
  ///
  /// In en, this message translates to:
  /// **'Send again'**
  String get limiterResend;

  /// No description provided for @limiterCalcTitle.
  ///
  /// In en, this message translates to:
  /// **'Calculate from speaker data'**
  String get limiterCalcTitle;

  /// No description provided for @limiterCalcFormula.
  ///
  /// In en, this message translates to:
  /// **'U = √(P × R), Peak = U × 1.41 · changes nothing until you apply'**
  String get limiterCalcFormula;

  /// No description provided for @limiterCalcPower.
  ///
  /// In en, this message translates to:
  /// **'Power handling'**
  String get limiterCalcPower;

  /// No description provided for @limiterRatingContinuous.
  ///
  /// In en, this message translates to:
  /// **'Continuous (AES)'**
  String get limiterRatingContinuous;

  /// No description provided for @limiterRatingProgram.
  ///
  /// In en, this message translates to:
  /// **'Program'**
  String get limiterRatingProgram;

  /// No description provided for @limiterRatingPeak.
  ///
  /// In en, this message translates to:
  /// **'Peak'**
  String get limiterRatingPeak;

  /// No description provided for @limiterCalcImpedance.
  ///
  /// In en, this message translates to:
  /// **'Impedance'**
  String get limiterCalcImpedance;

  /// No description provided for @limiterCalcApply.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get limiterCalcApply;

  /// No description provided for @limiterCalcNote.
  ///
  /// In en, this message translates to:
  /// **'Apply sets both thresholds and the speaker limit (mark on the sliders). A speaker preset saves it too.'**
  String get limiterCalcNote;

  /// No description provided for @limiterCalcRatingNote.
  ///
  /// In en, this message translates to:
  /// **'Program and peak power are converted to continuous power (÷ 2, ÷ 4), the usual data sheet convention.'**
  String get limiterCalcRatingNote;

  /// No description provided for @limiterCalcSemantics.
  ///
  /// In en, this message translates to:
  /// **'Calculated: {rms} Vrms, {peak} Vp'**
  String limiterCalcSemantics(String rms, String peak);

  /// No description provided for @limiterOffTitle.
  ///
  /// In en, this message translates to:
  /// **'Switch off the {limiter} of {channel}?'**
  String limiterOffTitle(String limiter, String channel);

  /// No description provided for @limiterRmsOffWarnPower.
  ///
  /// In en, this message translates to:
  /// **'Then only the peak limiter limits. Continuous power above {rms} Vrms (≈ {watts} W into {ohms} Ω) reaches the speaker unchecked and can damage it.'**
  String limiterRmsOffWarnPower(String rms, String watts, String ohms);

  /// No description provided for @limiterRmsOffWarn.
  ///
  /// In en, this message translates to:
  /// **'Then only the peak limiter limits. Continuous power above {rms} Vrms reaches the speaker unchecked and can damage it.'**
  String limiterRmsOffWarn(String rms);

  /// No description provided for @limiterPeakOffWarn.
  ///
  /// In en, this message translates to:
  /// **'Then only the RMS limiter limits. Short peaks above {peak} Vp reach the speaker unchecked and can damage it.'**
  String limiterPeakOffWarn(String peak);

  /// No description provided for @limiterOffHold.
  ///
  /// In en, this message translates to:
  /// **'Hold 2 s: switch off'**
  String get limiterOffHold;

  /// No description provided for @limiterRaiseTitle.
  ///
  /// In en, this message translates to:
  /// **'Raise above the speaker limit?'**
  String get limiterRaiseTitle;

  /// No description provided for @limiterRaiseWhat.
  ///
  /// In en, this message translates to:
  /// **'{channel} · {what} {from} → {to}'**
  String limiterRaiseWhat(String channel, String what, String from, String to);

  /// No description provided for @limiterRmsThresholdName.
  ///
  /// In en, this message translates to:
  /// **'RMS threshold'**
  String get limiterRmsThresholdName;

  /// No description provided for @limiterPeakThresholdName.
  ///
  /// In en, this message translates to:
  /// **'Peak threshold'**
  String get limiterPeakThresholdName;

  /// No description provided for @limiterRaiseWarnPower.
  ///
  /// In en, this message translates to:
  /// **'The limit from the speaker data is {limit} ({limitWatts} W into {ohms} Ω). {value} is about {watts} W, roughly {percent} % more than the speaker handles continuously.'**
  String limiterRaiseWarnPower(
    String limit,
    String limitWatts,
    String ohms,
    String value,
    String watts,
    String percent,
  );

  /// No description provided for @limiterRaiseWarn.
  ///
  /// In en, this message translates to:
  /// **'The limit from the speaker data is {limit}. {value} is roughly {percent} % more power than the speaker handles.'**
  String limiterRaiseWarn(String limit, String value, String percent);

  /// No description provided for @limiterRaiseHold.
  ///
  /// In en, this message translates to:
  /// **'Hold 2 s: raise'**
  String get limiterRaiseHold;

  /// No description provided for @limiterLimitSemantics.
  ///
  /// In en, this message translates to:
  /// **'Speaker limit {value}'**
  String limiterLimitSemantics(String value);

  /// No description provided for @limiterCalcAboveMax.
  ///
  /// In en, this message translates to:
  /// **'More than the amp can do: the thresholds are set to the amp maximum ({rms} Vrms · {peak} Vp).'**
  String limiterCalcAboveMax(String rms, String peak);

  /// No description provided for @outputModeExplain.
  ///
  /// In en, this message translates to:
  /// **'Low-Z for normal speakers (2–16 Ω), 70 V and 100 V only for distributed-line speakers with a transformer.'**
  String get outputModeExplain;

  /// No description provided for @outputLoadHint.
  ///
  /// In en, this message translates to:
  /// **'The limiter calculator suggests this value. What the amp does with it is not yet checked on an amp.'**
  String get outputLoadHint;

  /// No description provided for @outputMeasured.
  ///
  /// In en, this message translates to:
  /// **'Load measured'**
  String get outputMeasured;

  /// No description provided for @outputMeasuredValue.
  ///
  /// In en, this message translates to:
  /// **'≈ {ohms} Ω'**
  String outputMeasuredValue(String ohms);

  /// No description provided for @outputMeasuredFits.
  ///
  /// In en, this message translates to:
  /// **'in the usual range'**
  String get outputMeasuredFits;

  /// No description provided for @outputMeasuredOff.
  ///
  /// In en, this message translates to:
  /// **'far from the nominal impedance: wrong speaker or broken cable?'**
  String get outputMeasuredOff;

  /// No description provided for @outputMeasuredNone.
  ///
  /// In en, this message translates to:
  /// **'only with signal'**
  String get outputMeasuredNone;

  /// No description provided for @outputCondition.
  ///
  /// In en, this message translates to:
  /// **'Condition'**
  String get outputCondition;

  /// No description provided for @outputModeAskTitle.
  ///
  /// In en, this message translates to:
  /// **'Set {channel} to {mode}?'**
  String outputModeAskTitle(String channel, String mode);

  /// No description provided for @outputModeWarnLine.
  ///
  /// In en, this message translates to:
  /// **'{mode} is only for distributed-line speakers with a transformer. The amp changes the gain of this output. On a normal speaker (here {ohms} Ω) level and protection no longer fit.'**
  String outputModeWarnLine(String mode, String ohms);

  /// No description provided for @outputModeWarnLineNoLoad.
  ///
  /// In en, this message translates to:
  /// **'{mode} is only for distributed-line speakers with a transformer. The amp changes the gain of this output. On a normal speaker level and protection no longer fit.'**
  String outputModeWarnLineNoLoad(String mode);

  /// No description provided for @outputModeWarnLowZ.
  ///
  /// In en, this message translates to:
  /// **'Low-Z is for normal speakers. The amp changes the gain of this output; on distributed-line speakers with a transformer level and protection no longer fit.'**
  String get outputModeWarnLowZ;

  /// No description provided for @outputModeAlsoChanges.
  ///
  /// In en, this message translates to:
  /// **'What else changes'**
  String get outputModeAlsoChanges;

  /// No description provided for @outputModeHpChange.
  ///
  /// In en, this message translates to:
  /// **'The amp sets the high-pass of this output to 100 Hz.'**
  String get outputModeHpChange;

  /// No description provided for @outputModeLimiterChange.
  ///
  /// In en, this message translates to:
  /// **'The limiter thresholds stay in volts. Check them afterwards.'**
  String get outputModeLimiterChange;

  /// No description provided for @outputModeDropChange.
  ///
  /// In en, this message translates to:
  /// **'While sending, the sound of all outputs can drop for about 1 second.'**
  String get outputModeDropChange;

  /// No description provided for @outputModeHold.
  ///
  /// In en, this message translates to:
  /// **'Hold 2 s: set to {mode}'**
  String outputModeHold(String mode);

  /// No description provided for @bridgeCardTitle.
  ///
  /// In en, this message translates to:
  /// **'Bridge Out {a} + {b}'**
  String bridgeCardTitle(int a, int b);

  /// No description provided for @bridgeCardOff.
  ///
  /// In en, this message translates to:
  /// **'Stereo · {a} and {b} separate'**
  String bridgeCardOff(String a, String b);

  /// No description provided for @bridgeCardParallel.
  ///
  /// In en, this message translates to:
  /// **'parallel · {a} and {b} carry the same signal'**
  String bridgeCardParallel(String a, String b);

  /// No description provided for @bridgeCardOn.
  ///
  /// In en, this message translates to:
  /// **'bridged · {a} and {b} together'**
  String bridgeCardOn(String a, String b);

  /// No description provided for @bridgeCardNote.
  ///
  /// In en, this message translates to:
  /// **'This is how the amp stores it; the meaning is derived and not yet checked on an amp. Switching works on the amp only.'**
  String get bridgeCardNote;

  /// No description provided for @fieldPrepared.
  ///
  /// In en, this message translates to:
  /// **'prepared, not yet sent'**
  String get fieldPrepared;

  /// No description provided for @limiterOfflineHint.
  ///
  /// In en, this message translates to:
  /// **'Offline the app does not ask here. The questions (turning off, raising above the speaker limit) come when sending in the comparison.'**
  String get limiterOfflineHint;

  /// No description provided for @outputOfflineHint.
  ///
  /// In en, this message translates to:
  /// **'Offline the app does not ask here. The question about the output mode comes when sending in the comparison.'**
  String get outputOfflineHint;

  /// No description provided for @syncDangerOutputMode.
  ///
  /// In en, this message translates to:
  /// **'{channel}: the output mode changes. The amp changes the gain of this output; level and protection must fit the connected speakers.'**
  String syncDangerOutputMode(String channel);

  /// No description provided for @problemResendOutputMode.
  ///
  /// In en, this message translates to:
  /// **'Send again changes the output mode: the amp changes the gain of this output.'**
  String get problemResendOutputMode;

  /// No description provided for @liveSwitchOffline.
  ///
  /// In en, this message translates to:
  /// **'Offline: the show changes, nothing is sent.'**
  String get liveSwitchOffline;

  /// No description provided for @liveInspectorBands.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{no bands} =1{Band {list}} other{Bands {list}}}'**
  String liveInspectorBands(int count, String list);

  /// No description provided for @liveChannelCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 channel} other{{count} channels}}'**
  String liveChannelCount(int count);

  /// No description provided for @liveSceneNoChange.
  ///
  /// In en, this message translates to:
  /// **'unchanged'**
  String get liveSceneNoChange;

  /// No description provided for @liveInspectorBand.
  ///
  /// In en, this message translates to:
  /// **'Band {slot}'**
  String liveInspectorBand(int slot);

  /// No description provided for @liveSceneChanges.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 change} other{{count} changes}}'**
  String liveSceneChanges(int count);

  /// No description provided for @liveLimitingMember.
  ///
  /// In en, this message translates to:
  /// **'Limiter active · {value}'**
  String liveLimitingMember(String value);

  /// No description provided for @liveMutedOf.
  ///
  /// In en, this message translates to:
  /// **'{muted} of {total} muted'**
  String liveMutedOf(int muted, int total);

  /// No description provided for @liveNoActiveScene.
  ///
  /// In en, this message translates to:
  /// **'no scene active'**
  String get liveNoActiveScene;

  /// No description provided for @liveAmpsOk.
  ///
  /// In en, this message translates to:
  /// **'{ok} of {total} amps ok'**
  String liveAmpsOk(int ok, int total);

  /// No description provided for @liveSceneLabel.
  ///
  /// In en, this message translates to:
  /// **'Scene'**
  String get liveSceneLabel;

  /// No description provided for @sceneDiffValues.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 value} other{{count} values}} in {amps, plural, =1{1 amp} other{{amps} amps}} differ'**
  String sceneDiffValues(int count, int amps);

  /// No description provided for @liveSwitchHold.
  ///
  /// In en, this message translates to:
  /// **'Hold 2 s: recall “{name}”'**
  String liveSwitchHold(String name);

  /// No description provided for @liveSceneSince.
  ///
  /// In en, this message translates to:
  /// **'since {time}'**
  String liveSceneSince(String time);

  /// No description provided for @sceneDiffNone.
  ///
  /// In en, this message translates to:
  /// **'same as now'**
  String get sceneDiffNone;

  /// No description provided for @liveSwitchSkipped.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{names} is offline and is skipped.} other{{names} are offline and are skipped.}}'**
  String liveSwitchSkipped(int count, String names);

  /// No description provided for @liveSwitchTitle.
  ///
  /// In en, this message translates to:
  /// **'Change scene'**
  String get liveSwitchTitle;

  /// No description provided for @liveGroupsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'{groups, plural, =1{1 group} other{{groups} groups}} · {channels, plural, =1{1 channel} other{{channels} channels}}'**
  String liveGroupsSubtitle(int groups, int channels);

  /// No description provided for @sceneDiffGroupLevels.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 group level differs} other{{count} group levels differ}}'**
  String sceneDiffGroupLevels(int count);

  /// No description provided for @liveGrLabel.
  ///
  /// In en, this message translates to:
  /// **'GR'**
  String get liveGrLabel;

  /// No description provided for @sceneDiffGroups.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 group differs} other{{count} groups differ}}'**
  String sceneDiffGroups(int count);

  /// No description provided for @liveSwitchImport.
  ///
  /// In en, this message translates to:
  /// **'{names}: complete transfer because the memory slot does not match. Sound may drop out for about 1 second.'**
  String liveSwitchImport(String names);

  /// No description provided for @liveFaderScale.
  ///
  /// In en, this message translates to:
  /// **'Level dB'**
  String get liveFaderScale;

  /// No description provided for @liveSwitchViaSlots.
  ///
  /// In en, this message translates to:
  /// **'Recalled from the memory slots in the amps.'**
  String get liveSwitchViaSlots;

  /// No description provided for @liveSceneSwitch.
  ///
  /// In en, this message translates to:
  /// **'Change scene …'**
  String get liveSceneSwitch;

  /// No description provided for @sceneDangerLimiter.
  ///
  /// In en, this message translates to:
  /// **'{place}: the {kind} rises from {from} to {to}. The speaker is then less protected.'**
  String sceneDangerLimiter(String place, String kind, String from, String to);

  /// No description provided for @pvLevel.
  ///
  /// In en, this message translates to:
  /// **'Level'**
  String get pvLevel;

  /// No description provided for @sceneDangerHighPass.
  ///
  /// In en, this message translates to:
  /// **'{place}: the high-pass goes. The speaker then also gets the lowest frequencies.'**
  String sceneDangerHighPass(String place);

  /// No description provided for @scenesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'{scenes, plural, =0{no scenes} =1{1 scene} other{{scenes} scenes}} · {amps, plural, =1{1 amp} other{{amps} amps}}'**
  String scenesSubtitle(int scenes, int amps);

  /// No description provided for @sceneRecallNothing.
  ///
  /// In en, this message translates to:
  /// **'Nothing changes: the amps already have this state.'**
  String get sceneRecallNothing;

  /// No description provided for @pvMute.
  ///
  /// In en, this message translates to:
  /// **'Mute'**
  String get pvMute;

  /// No description provided for @sceneResultRecalledChecked.
  ///
  /// In en, this message translates to:
  /// **'“{name}” recalled and checked in {count, plural, =0{no amp} =1{1 amp} other{{count} amps}}'**
  String sceneResultRecalledChecked(String name, int count);

  /// No description provided for @sceneColScene.
  ///
  /// In en, this message translates to:
  /// **'Scene'**
  String get sceneColScene;

  /// No description provided for @sceneAmpsMissing.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{names} missing} other{{names} missing}}'**
  String sceneAmpsMissing(int count, String names);

  /// No description provided for @sceneColSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get sceneColSaved;

  /// No description provided for @sceneRecallMore.
  ///
  /// In en, this message translates to:
  /// **'+ {count} more'**
  String sceneRecallMore(int count);

  /// No description provided for @pvLowPass.
  ///
  /// In en, this message translates to:
  /// **'Low-pass'**
  String get pvLowPass;

  /// No description provided for @pvMatrix.
  ///
  /// In en, this message translates to:
  /// **'Matrix In {input}'**
  String pvMatrix(int input);

  /// No description provided for @sceneDangerLimiterOff.
  ///
  /// In en, this message translates to:
  /// **'{place}: the {kind} is switched off. The speaker is then no longer protected.'**
  String sceneDangerLimiterOff(String place, String kind);

  /// No description provided for @pvInverted.
  ///
  /// In en, this message translates to:
  /// **'inverted'**
  String get pvInverted;

  /// No description provided for @sceneRecallGroups.
  ///
  /// In en, this message translates to:
  /// **'Groups'**
  String get sceneRecallGroups;

  /// No description provided for @sceneColSlot.
  ///
  /// In en, this message translates to:
  /// **'Slot'**
  String get sceneColSlot;

  /// No description provided for @sceneDiffValuesShort.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 value} other{{count} values}} in {amps, plural, =1{1 amp} other{{amps} amps}}'**
  String sceneDiffValuesShort(int count, int amps);

  /// No description provided for @pvDelay.
  ///
  /// In en, this message translates to:
  /// **'Delay'**
  String get pvDelay;

  /// No description provided for @sceneFreeSlots.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No memory slot free} =1{1 memory slot free} other{{count} memory slots free}}'**
  String sceneFreeSlots(int count);

  /// No description provided for @pvNormal.
  ///
  /// In en, this message translates to:
  /// **'normal'**
  String get pvNormal;

  /// No description provided for @sceneHoldRecall.
  ///
  /// In en, this message translates to:
  /// **'Hold 2 s: recall'**
  String get sceneHoldRecall;

  /// No description provided for @pvPeakLimiter.
  ///
  /// In en, this message translates to:
  /// **'Peak limiter'**
  String get pvPeakLimiter;

  /// No description provided for @sceneRecallValues.
  ///
  /// In en, this message translates to:
  /// **'Single values'**
  String get sceneRecallValues;

  /// No description provided for @sceneDiffGroupsShort.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 group} other{{count} groups}}'**
  String sceneDiffGroupsShort(int count);

  /// No description provided for @sceneDiffGroupLevelsShort.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 group level} other{{count} group levels}}'**
  String sceneDiffGroupLevelsShort(int count);

  /// No description provided for @sceneChangesSinceRecall.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 change since recall} other{{count} changes since recall}}'**
  String sceneChangesSinceRecall(int count);

  /// No description provided for @sceneRecallChanges.
  ///
  /// In en, this message translates to:
  /// **'Changes {what}. Everything else stays as it is.'**
  String sceneRecallChanges(String what);

  /// No description provided for @sceneRecallSkipped.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{names} is offline and is skipped. It keeps its state.} other{{names} are offline and are skipped. They keep their state.}}'**
  String sceneRecallSkipped(int count, String names);

  /// No description provided for @pvRmsLimiter.
  ///
  /// In en, this message translates to:
  /// **'RMS limiter'**
  String get pvRmsLimiter;

  /// No description provided for @sceneInAmps.
  ///
  /// In en, this message translates to:
  /// **'{count} of {total}'**
  String sceneInAmps(int count, int total);

  /// No description provided for @pvPeq.
  ///
  /// In en, this message translates to:
  /// **'PEQ {slot}'**
  String pvPeq(int slot);

  /// No description provided for @sceneResultSkippedAmp.
  ///
  /// In en, this message translates to:
  /// **'{name} offline, skipped'**
  String sceneResultSkippedAmp(String name);

  /// No description provided for @sceneColDiff.
  ///
  /// In en, this message translates to:
  /// **'Difference to now'**
  String get sceneColDiff;

  /// No description provided for @pvPolarity.
  ///
  /// In en, this message translates to:
  /// **'Polarity'**
  String get pvPolarity;

  /// No description provided for @pvGate.
  ///
  /// In en, this message translates to:
  /// **'Gate'**
  String get pvGate;

  /// No description provided for @sceneColAmps.
  ///
  /// In en, this message translates to:
  /// **'In the amps'**
  String get sceneColAmps;

  /// No description provided for @sceneDiffNoneShort.
  ///
  /// In en, this message translates to:
  /// **'none'**
  String get sceneDiffNoneShort;

  /// No description provided for @pvHighPass.
  ///
  /// In en, this message translates to:
  /// **'High-pass'**
  String get pvHighPass;

  /// No description provided for @ampAddIpIntro.
  ///
  /// In en, this message translates to:
  /// **'For amps the search does not find, e.g. in another network.'**
  String get ampAddIpIntro;

  /// No description provided for @ampAddIpLabel.
  ///
  /// In en, this message translates to:
  /// **'IP address'**
  String get ampAddIpLabel;

  /// No description provided for @ampAddIpCheck.
  ///
  /// In en, this message translates to:
  /// **'Check'**
  String get ampAddIpCheck;

  /// No description provided for @ampAddIpChecking.
  ///
  /// In en, this message translates to:
  /// **'Asking the amp …'**
  String get ampAddIpChecking;

  /// No description provided for @ampAddIpAnswers.
  ///
  /// In en, this message translates to:
  /// **'Answers · firmware {firmware} · {inputs} inputs and {outputs} outputs'**
  String ampAddIpAnswers(String firmware, int inputs, int outputs);

  /// No description provided for @ampAddIpAnswersShort.
  ///
  /// In en, this message translates to:
  /// **'Answers · firmware {firmware}'**
  String ampAddIpAnswersShort(String firmware);

  /// No description provided for @ampAddIpNoAnswer.
  ///
  /// In en, this message translates to:
  /// **'No answer. Check cable, network and address.'**
  String get ampAddIpNoAnswer;

  /// No description provided for @ampAddIpAnywayNote.
  ///
  /// In en, this message translates to:
  /// **'You can add it anyway. The app connects as soon as the amp answers.'**
  String get ampAddIpAnywayNote;

  /// No description provided for @ampAddIpAnyway.
  ///
  /// In en, this message translates to:
  /// **'Add anyway'**
  String get ampAddIpAnyway;

  /// No description provided for @ampAddIpInShow.
  ///
  /// In en, this message translates to:
  /// **'This address is already in the show.'**
  String get ampAddIpInShow;

  /// No description provided for @ampRemoveIntro.
  ///
  /// In en, this message translates to:
  /// **'Nothing changes on the amp, it keeps playing. The show loses:'**
  String get ampRemoveIntro;

  /// No description provided for @ampRemoveChannels.
  ///
  /// In en, this message translates to:
  /// **'All {count} inputs and {count} outputs with their names and prepared values'**
  String ampRemoveChannels(int count);

  /// No description provided for @ampRemoveGroupFirst.
  ///
  /// In en, this message translates to:
  /// **'{group} loses {count, plural, =1{1 channel} other{{count} channels}}'**
  String ampRemoveGroupFirst(String group, int count);

  /// No description provided for @ampRemoveGroupMore.
  ///
  /// In en, this message translates to:
  /// **'{group} {count, plural, =1{1 channel} other{{count} channels}}'**
  String ampRemoveGroupMore(String group, int count);

  /// No description provided for @ampRemoveGroups.
  ///
  /// In en, this message translates to:
  /// **'Groups: {list}'**
  String ampRemoveGroups(String list);

  /// No description provided for @ampRemoveScenes.
  ///
  /// In en, this message translates to:
  /// **'Scenes: {amp} is then in no scene any more'**
  String ampRemoveScenes(String amp);

  /// No description provided for @ampRemoveUndo.
  ///
  /// In en, this message translates to:
  /// **'Undo with {shortcut}.'**
  String ampRemoveUndo(String shortcut);

  /// No description provided for @settingsSubtitleComputer.
  ///
  /// In en, this message translates to:
  /// **'apply to this computer'**
  String get settingsSubtitleComputer;

  /// No description provided for @settingsSubtitleIpad.
  ///
  /// In en, this message translates to:
  /// **'apply to this iPad'**
  String get settingsSubtitleIpad;

  /// No description provided for @settingsGeneral.
  ///
  /// In en, this message translates to:
  /// **'General'**
  String get settingsGeneral;

  /// No description provided for @languageSystemCurrent.
  ///
  /// In en, this message translates to:
  /// **'Follow system ({language})'**
  String languageSystemCurrent(String language);

  /// No description provided for @settingsKeepScreenOn.
  ///
  /// In en, this message translates to:
  /// **'Keep the screen on while a show is open'**
  String get settingsKeepScreenOn;

  /// No description provided for @settingsAmpNetwork.
  ///
  /// In en, this message translates to:
  /// **'Network for the amps'**
  String get settingsAmpNetwork;

  /// No description provided for @settingsAmpNetworkAuto.
  ///
  /// In en, this message translates to:
  /// **'Automatic (all)'**
  String get settingsAmpNetworkAuto;

  /// No description provided for @settingsAmpNetworkAutoShort.
  ///
  /// In en, this message translates to:
  /// **'Automatic'**
  String get settingsAmpNetworkAutoShort;

  /// No description provided for @settingsAmpNetworkFound.
  ///
  /// In en, this message translates to:
  /// **'Found: {list}'**
  String settingsAmpNetworkFound(String list);

  /// No description provided for @settingsAmpNetworkNone.
  ///
  /// In en, this message translates to:
  /// **'No network connection found'**
  String get settingsAmpNetworkNone;

  /// No description provided for @settingsAmpNetworkMissing.
  ///
  /// In en, this message translates to:
  /// **'{name} is not connected. Only manual IP addresses are asked.'**
  String settingsAmpNetworkMissing(String name);

  /// No description provided for @settingsAmpNetworkNotConnected.
  ///
  /// In en, this message translates to:
  /// **'{name} (not connected)'**
  String settingsAmpNetworkNotConnected(String name);

  /// No description provided for @netKindWifi.
  ///
  /// In en, this message translates to:
  /// **'Wi-Fi'**
  String get netKindWifi;

  /// No description provided for @netKindEthernet.
  ///
  /// In en, this message translates to:
  /// **'Ethernet'**
  String get netKindEthernet;

  /// No description provided for @settingsLockSection.
  ///
  /// In en, this message translates to:
  /// **'Operating lock'**
  String get settingsLockSection;

  /// No description provided for @settingsOperateAllowed.
  ///
  /// In en, this message translates to:
  /// **'Allowed in Operate'**
  String get settingsOperateAllowed;

  /// No description provided for @settingsOperateAllowedHint.
  ///
  /// In en, this message translates to:
  /// **'Everything else is view only in Operate. Switch with the lock at the top.'**
  String get settingsOperateAllowedHint;

  /// No description provided for @settingsOperateAllowedValue.
  ///
  /// In en, this message translates to:
  /// **'Level · Mute · Recall scenes'**
  String get settingsOperateAllowedValue;

  /// No description provided for @settingsUnlock.
  ///
  /// In en, this message translates to:
  /// **'Unlock'**
  String get settingsUnlock;

  /// No description provided for @settingsUnlockHint.
  ///
  /// In en, this message translates to:
  /// **'Applies to Operate and Locked'**
  String get settingsUnlockHint;

  /// No description provided for @settingsUnlockValue.
  ///
  /// In en, this message translates to:
  /// **'Hold 2 s'**
  String get settingsUnlockValue;

  /// No description provided for @settingsSendSafety.
  ///
  /// In en, this message translates to:
  /// **'Safety when sending'**
  String get settingsSendSafety;

  /// No description provided for @settingsFirMuteHint.
  ///
  /// In en, this message translates to:
  /// **'Recommended. Prevents clicks during the transfer.'**
  String get settingsFirMuteHint;

  /// No description provided for @settingsShowUnconfirmedConfirm.
  ///
  /// In en, this message translates to:
  /// **'These functions are not yet checked on an amp. They may behave differently there than shown here. They are marked with the violet ?.'**
  String get settingsShowUnconfirmedConfirm;

  /// No description provided for @settingsShowUnconfirmedOn.
  ///
  /// In en, this message translates to:
  /// **'Show'**
  String get settingsShowUnconfirmedOn;

  /// No description provided for @settingsSpeakerPresets.
  ///
  /// In en, this message translates to:
  /// **'Speaker presets'**
  String get settingsSpeakerPresets;

  /// No description provided for @settingsLibrary.
  ///
  /// In en, this message translates to:
  /// **'Library'**
  String get settingsLibrary;

  /// No description provided for @settingsLibraryCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 preset} other{{count} presets}}'**
  String settingsLibraryCount(int count);

  /// No description provided for @settingsTransfer.
  ///
  /// In en, this message translates to:
  /// **'Transfer'**
  String get settingsTransfer;

  /// No description provided for @settingsExport.
  ///
  /// In en, this message translates to:
  /// **'Export …'**
  String get settingsExport;

  /// No description provided for @settingsImport.
  ///
  /// In en, this message translates to:
  /// **'Import …'**
  String get settingsImport;

  /// No description provided for @settingsExportEmpty.
  ///
  /// In en, this message translates to:
  /// **'The library is empty'**
  String get settingsExportEmpty;

  /// No description provided for @settingsExported.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 preset exported} other{{count} presets exported}}'**
  String settingsExported(int count);

  /// No description provided for @settingsImported.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No new presets} =1{1 preset imported} other{{count} presets imported}}'**
  String settingsImported(int count);

  /// No description provided for @settingsImportedKnown.
  ///
  /// In en, this message translates to:
  /// **'{count} already there'**
  String settingsImportedKnown(int count);

  /// No description provided for @settingsImportedRenamed.
  ///
  /// In en, this message translates to:
  /// **'{count} under a new name because the name was taken'**
  String settingsImportedRenamed(int count);

  /// No description provided for @settingsImportBadFile.
  ///
  /// In en, this message translates to:
  /// **'This file is not a preset library.'**
  String get settingsImportBadFile;

  /// No description provided for @settingsExportFailed.
  ///
  /// In en, this message translates to:
  /// **'The file could not be saved.'**
  String get settingsExportFailed;

  /// No description provided for @settingsDiagnosticsFile.
  ///
  /// In en, this message translates to:
  /// **'Diagnostic file'**
  String get settingsDiagnosticsFile;

  /// No description provided for @settingsDiagnosticsFileHint.
  ///
  /// In en, this message translates to:
  /// **'For support. Contains the log and amp states, no shows.'**
  String get settingsDiagnosticsFileHint;

  /// No description provided for @settingsSave.
  ///
  /// In en, this message translates to:
  /// **'Save …'**
  String get settingsSave;

  /// No description provided for @settingsLog.
  ///
  /// In en, this message translates to:
  /// **'Log'**
  String get settingsLog;

  /// No description provided for @settingsCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get settingsCopy;

  /// No description provided for @settingsApp.
  ///
  /// In en, this message translates to:
  /// **'App'**
  String get settingsApp;

  /// No description provided for @settingsAbout.
  ///
  /// In en, this message translates to:
  /// **'About the app'**
  String get settingsAbout;

  /// No description provided for @settingsAboutValue.
  ///
  /// In en, this message translates to:
  /// **'Version {version} · Licences'**
  String settingsAboutValue(String version);

  /// No description provided for @presetLibraryManageTitle.
  ///
  /// In en, this message translates to:
  /// **'Speaker presets'**
  String get presetLibraryManageTitle;

  /// No description provided for @outputModeUnverified.
  ///
  /// In en, this message translates to:
  /// **'Only Low-Z is proven. 70 V and 100 V are not yet checked on an amp.'**
  String get outputModeUnverified;

  /// No description provided for @outputMeasuredInfo.
  ///
  /// In en, this message translates to:
  /// **'Estimated from voltage and current. Music and resonances move the value; only clear misfits turn orange.'**
  String get outputMeasuredInfo;

  /// No description provided for @peakLimiterUnchecked.
  ///
  /// In en, this message translates to:
  /// **'Peak limiter not checked'**
  String get peakLimiterUnchecked;

  /// No description provided for @groupRelativeInfo.
  ///
  /// In en, this message translates to:
  /// **'Relative: the fader moves every channel by the same step, their differences stay.'**
  String get groupRelativeInfo;

  /// No description provided for @keyCtrl.
  ///
  /// In en, this message translates to:
  /// **'Ctrl'**
  String get keyCtrl;

  /// No description provided for @keyShift.
  ///
  /// In en, this message translates to:
  /// **'Shift'**
  String get keyShift;

  /// No description provided for @outputModeTooHigh.
  ///
  /// In en, this message translates to:
  /// **'This amp delivers at most {volts} Vrms, not enough for this line.'**
  String outputModeTooHigh(String volts);

  /// No description provided for @undoDangerTitle.
  ///
  /// In en, this message translates to:
  /// **'Undo {what}?'**
  String undoDangerTitle(String what);

  /// No description provided for @redoDangerTitle.
  ///
  /// In en, this message translates to:
  /// **'Redo {what}?'**
  String redoDangerTitle(String what);

  /// No description provided for @undoDangerHold.
  ///
  /// In en, this message translates to:
  /// **'Hold 2 s: undo'**
  String get undoDangerHold;

  /// No description provided for @redoDangerHold.
  ///
  /// In en, this message translates to:
  /// **'Hold 2 s: redo'**
  String get redoDangerHold;

  /// No description provided for @undoDangerFirOff.
  ///
  /// In en, this message translates to:
  /// **'{channel}: the active FIR goes away, with any protection filtering in it.'**
  String undoDangerFirOff(String channel);

  /// No description provided for @undoWhatRemoveAmp.
  ///
  /// In en, this message translates to:
  /// **'Remove amp'**
  String get undoWhatRemoveAmp;

  /// No description provided for @undoWhatPaste.
  ///
  /// In en, this message translates to:
  /// **'Paste channel settings'**
  String get undoWhatPaste;

  /// No description provided for @undoWhatDeleteGroup.
  ///
  /// In en, this message translates to:
  /// **'Delete group'**
  String get undoWhatDeleteGroup;

  /// No description provided for @undoWhatRemoveChannel.
  ///
  /// In en, this message translates to:
  /// **'Remove channel'**
  String get undoWhatRemoveChannel;

  /// No description provided for @eqReset.
  ///
  /// In en, this message translates to:
  /// **'Reset PEQ'**
  String get eqReset;

  /// No description provided for @eqResetDone.
  ///
  /// In en, this message translates to:
  /// **'PEQ of {channel} reset'**
  String eqResetDone(String channel);

  /// No description provided for @eqFileOpen.
  ///
  /// In en, this message translates to:
  /// **'Open EQ from file …'**
  String get eqFileOpen;

  /// No description provided for @eqFileSave.
  ///
  /// In en, this message translates to:
  /// **'Save EQ as file …'**
  String get eqFileSave;

  /// No description provided for @eqFileSaved.
  ///
  /// In en, this message translates to:
  /// **'EQ saved as file'**
  String get eqFileSaved;

  /// No description provided for @eqFileBad.
  ///
  /// In en, this message translates to:
  /// **'This file is not an EQ of this app.'**
  String get eqFileBad;

  /// No description provided for @eqAsFir.
  ///
  /// In en, this message translates to:
  /// **'Use EQ as FIR …'**
  String get eqAsFir;

  /// No description provided for @eqAsFirTitle.
  ///
  /// In en, this message translates to:
  /// **'Use the EQ of {channel} as FIR'**
  String eqAsFirTitle(String channel);

  /// No description provided for @eqAsFirLinear.
  ///
  /// In en, this message translates to:
  /// **'Linear phase'**
  String get eqAsFirLinear;

  /// No description provided for @eqAsFirLikeEq.
  ///
  /// In en, this message translates to:
  /// **'Like the EQ'**
  String get eqAsFirLikeEq;

  /// No description provided for @eqAsFirPhaseTip.
  ///
  /// In en, this message translates to:
  /// **'Linear phase: changes the level only and does not shift the phase, but plays 5.33 ms later. Like the EQ: same level and phase as the bands, without added delay.'**
  String get eqAsFirPhaseTip;

  /// No description provided for @eqAsFirGraph.
  ///
  /// In en, this message translates to:
  /// **'FIR made from the EQ of {channel}, computed'**
  String eqAsFirGraph(String channel);

  /// No description provided for @eqAsFirGood.
  ///
  /// In en, this message translates to:
  /// **'Follows the EQ within {db} dB (computed)'**
  String eqAsFirGood(String db);

  /// No description provided for @eqAsFirBad.
  ///
  /// In en, this message translates to:
  /// **'Up to {db} dB off at {freq}: 512 taps are not enough for bands this low or narrow. Better leave them in the EQ.'**
  String eqAsFirBad(String db, String freq);

  /// No description provided for @eqAsFirNothingChosen.
  ///
  /// In en, this message translates to:
  /// **'Choose at least one band.'**
  String get eqAsFirNothingChosen;

  /// No description provided for @eqAsFirNoBands.
  ///
  /// In en, this message translates to:
  /// **'No band is on that could go into a FIR.'**
  String get eqAsFirNoBands;

  /// No description provided for @eqAsFirDoubled.
  ///
  /// In en, this message translates to:
  /// **'The bands stay on in the EQ and then work twice.'**
  String get eqAsFirDoubled;

  /// No description provided for @eqAsFirReplaces.
  ///
  /// In en, this message translates to:
  /// **'Replaces the loaded FIR “{name}”.'**
  String eqAsFirReplaces(String name);

  /// No description provided for @eqAsFirBandsOff.
  ///
  /// In en, this message translates to:
  /// **'Switch these bands off in the EQ'**
  String get eqAsFirBandsOff;

  /// No description provided for @eqAsFirDelayOthers.
  ///
  /// In en, this message translates to:
  /// **'Delay the other outputs of this amp by {ms} ms'**
  String eqAsFirDelayOthers(String ms);

  /// No description provided for @eqAsFirDelayTip.
  ///
  /// In en, this message translates to:
  /// **'This output then plays {ms} ms later. With the delay all outputs of the amp stay together. Outputs of other amps are not changed.'**
  String eqAsFirDelayTip(String ms);

  /// No description provided for @eqAsFirSending.
  ///
  /// In en, this message translates to:
  /// **'Sending …'**
  String get eqAsFirSending;

  /// No description provided for @eqAsFirDone.
  ///
  /// In en, this message translates to:
  /// **'EQ loaded as FIR and confirmed'**
  String get eqAsFirDone;

  /// No description provided for @eqAsFirUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Not possible right now, nothing was sent'**
  String get eqAsFirUnavailable;

  /// No description provided for @eqAsFirFailed.
  ///
  /// In en, this message translates to:
  /// **'The amp did not confirm the FIR. The EQ is unchanged.'**
  String get eqAsFirFailed;

  /// No description provided for @eqAsFirPartly.
  ///
  /// In en, this message translates to:
  /// **'The FIR is loaded, but not every change was confirmed. Check the FIR and the EQ of this output.'**
  String get eqAsFirPartly;

  /// No description provided for @firSaveFile.
  ///
  /// In en, this message translates to:
  /// **'Save as file …'**
  String get firSaveFile;

  /// No description provided for @firSaved.
  ///
  /// In en, this message translates to:
  /// **'FIR saved as file'**
  String get firSaved;

  /// No description provided for @undoWhatEqAsFir.
  ///
  /// In en, this message translates to:
  /// **'EQ as FIR'**
  String get undoWhatEqAsFir;

  /// No description provided for @presetWithLevel.
  ///
  /// In en, this message translates to:
  /// **'Include the level ({db} dB)'**
  String presetWithLevel(String db);

  /// No description provided for @presetWithDelay.
  ///
  /// In en, this message translates to:
  /// **'Include the delay ({ms} ms)'**
  String presetWithDelay(String ms);

  /// No description provided for @presetWithPolarity.
  ///
  /// In en, this message translates to:
  /// **'Include the polarity ({state})'**
  String presetWithPolarity(String state);

  /// No description provided for @presetStartValuesTip.
  ///
  /// In en, this message translates to:
  /// **'Level, delay and polarity are starting values: applying the preset sends them, afterwards they stay free for the place.'**
  String get presetStartValuesTip;

  /// No description provided for @presetSumLevel.
  ///
  /// In en, this message translates to:
  /// **'Level {db} dB'**
  String presetSumLevel(String db);

  /// No description provided for @presetSumDelay.
  ///
  /// In en, this message translates to:
  /// **'Delay {ms} ms'**
  String presetSumDelay(String ms);

  /// No description provided for @presetLevelRises.
  ///
  /// In en, this message translates to:
  /// **'The level rises from {now} to {next} dB.'**
  String presetLevelRises(String now, String next);

  /// No description provided for @menuBarShow.
  ///
  /// In en, this message translates to:
  /// **'Show'**
  String get menuBarShow;

  /// No description provided for @menuBarEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get menuBarEdit;

  /// No description provided for @menuBarView.
  ///
  /// In en, this message translates to:
  /// **'View'**
  String get menuBarView;

  /// No description provided for @menuBarAmp.
  ///
  /// In en, this message translates to:
  /// **'Amp'**
  String get menuBarAmp;

  /// No description provided for @menuBarControl.
  ///
  /// In en, this message translates to:
  /// **'Control'**
  String get menuBarControl;

  /// No description provided for @menuBarWindow.
  ///
  /// In en, this message translates to:
  /// **'Window'**
  String get menuBarWindow;

  /// No description provided for @menuBarHelp.
  ///
  /// In en, this message translates to:
  /// **'Help'**
  String get menuBarHelp;

  /// No description provided for @menuAboutApp.
  ///
  /// In en, this message translates to:
  /// **'About Open DSP Controller'**
  String get menuAboutApp;

  /// No description provided for @menuSettingsItem.
  ///
  /// In en, this message translates to:
  /// **'Settings …'**
  String get menuSettingsItem;

  /// No description provided for @menuBarOpenShow.
  ///
  /// In en, this message translates to:
  /// **'Open show …'**
  String get menuBarOpenShow;

  /// No description provided for @menuBarSaveAs.
  ///
  /// In en, this message translates to:
  /// **'Save as …'**
  String get menuBarSaveAs;

  /// No description provided for @menuBarDifferences.
  ///
  /// In en, this message translates to:
  /// **'Review differences …'**
  String get menuBarDifferences;

  /// No description provided for @menuBarQuit.
  ///
  /// In en, this message translates to:
  /// **'Quit'**
  String get menuBarQuit;

  /// No description provided for @menuBarUndo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get menuBarUndo;

  /// No description provided for @menuBarRedo.
  ///
  /// In en, this message translates to:
  /// **'Redo'**
  String get menuBarRedo;

  /// No description provided for @menuBarCut.
  ///
  /// In en, this message translates to:
  /// **'Cut'**
  String get menuBarCut;

  /// No description provided for @menuBarCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get menuBarCopy;

  /// No description provided for @menuBarPaste.
  ///
  /// In en, this message translates to:
  /// **'Paste'**
  String get menuBarPaste;

  /// No description provided for @menuBarSelectAll.
  ///
  /// In en, this message translates to:
  /// **'Select all'**
  String get menuBarSelectAll;

  /// No description provided for @menuBarCopyChannel.
  ///
  /// In en, this message translates to:
  /// **'Copy channel values'**
  String get menuBarCopyChannel;

  /// No description provided for @menuBarPasteChannel.
  ///
  /// In en, this message translates to:
  /// **'Paste channel values …'**
  String get menuBarPasteChannel;

  /// No description provided for @menuBarSidebar.
  ///
  /// In en, this message translates to:
  /// **'Sidebar'**
  String get menuBarSidebar;

  /// No description provided for @menuBarInspector.
  ///
  /// In en, this message translates to:
  /// **'Inspector'**
  String get menuBarInspector;

  /// No description provided for @menuBarLog.
  ///
  /// In en, this message translates to:
  /// **'Log'**
  String get menuBarLog;

  /// No description provided for @menuBarProblems.
  ///
  /// In en, this message translates to:
  /// **'Problems'**
  String get menuBarProblems;

  /// No description provided for @menuBarFullScreen.
  ///
  /// In en, this message translates to:
  /// **'Full screen'**
  String get menuBarFullScreen;

  /// No description provided for @menuBarFindAmps.
  ///
  /// In en, this message translates to:
  /// **'Find amps on the network …'**
  String get menuBarFindAmps;

  /// No description provided for @menuBarAddIp.
  ///
  /// In en, this message translates to:
  /// **'Add by IP address …'**
  String get menuBarAddIp;

  /// No description provided for @menuBarReadAgain.
  ///
  /// In en, this message translates to:
  /// **'Read again from the amp'**
  String get menuBarReadAgain;

  /// No description provided for @menuBarNetwork.
  ///
  /// In en, this message translates to:
  /// **'Change network …'**
  String get menuBarNetwork;

  /// No description provided for @menuBarImportSd.
  ///
  /// In en, this message translates to:
  /// **'Import .sd file …'**
  String get menuBarImportSd;

  /// No description provided for @menuBarExportSd.
  ///
  /// In en, this message translates to:
  /// **'Export .sd file …'**
  String get menuBarExportSd;

  /// No description provided for @menuBarSlots.
  ///
  /// In en, this message translates to:
  /// **'Memory slots in the amp …'**
  String get menuBarSlots;

  /// No description provided for @menuBarAssign.
  ///
  /// In en, this message translates to:
  /// **'Assign another amp …'**
  String get menuBarAssign;

  /// No description provided for @menuBarMuteAll.
  ///
  /// In en, this message translates to:
  /// **'Mute all …'**
  String get menuBarMuteAll;

  /// No description provided for @menuBarRestoreMutes.
  ///
  /// In en, this message translates to:
  /// **'Restore mutes …'**
  String get menuBarRestoreMutes;

  /// No description provided for @menuBarRecall.
  ///
  /// In en, this message translates to:
  /// **'Recall scene'**
  String get menuBarRecall;

  /// No description provided for @menuBarRecallItem.
  ///
  /// In en, this message translates to:
  /// **'{name} …'**
  String menuBarRecallItem(String name);

  /// No description provided for @menuBarUpdateScene.
  ///
  /// In en, this message translates to:
  /// **'Update active scene …'**
  String get menuBarUpdateScene;

  /// No description provided for @menuBarNewScene.
  ///
  /// In en, this message translates to:
  /// **'New scene …'**
  String get menuBarNewScene;

  /// No description provided for @menuBarLocked.
  ///
  /// In en, this message translates to:
  /// **'Locked (view only)'**
  String get menuBarLocked;

  /// No description provided for @menuBarDiagnostics.
  ///
  /// In en, this message translates to:
  /// **'Save diagnostic file'**
  String get menuBarDiagnostics;

  /// No description provided for @menuBarLicences.
  ///
  /// In en, this message translates to:
  /// **'Licences'**
  String get menuBarLicences;

  /// No description provided for @showAllSaved.
  ///
  /// In en, this message translates to:
  /// **'Everything is saved'**
  String get showAllSaved;

  /// No description provided for @restoreMutesTitle.
  ///
  /// In en, this message translates to:
  /// **'Restore the mutes?'**
  String get restoreMutesTitle;

  /// No description provided for @showVersionsMenu.
  ///
  /// In en, this message translates to:
  /// **'Earlier versions …'**
  String get showVersionsMenu;

  /// No description provided for @showVersionsTitle.
  ///
  /// In en, this message translates to:
  /// **'Earlier versions of {name}'**
  String showVersionsTitle(String name);

  /// No description provided for @showVersionsTip.
  ///
  /// In en, this message translates to:
  /// **'The app keeps the previous version when it saves, at most every 10 minutes: the last 20, before that one per day for 30 days.'**
  String get showVersionsTip;

  /// No description provided for @showVersionsNone.
  ///
  /// In en, this message translates to:
  /// **'No earlier version yet.'**
  String get showVersionsNone;

  /// No description provided for @showVersionsOffline.
  ///
  /// In en, this message translates to:
  /// **'The show opens offline with this version. Nothing changes on the amps, and the current version is kept.'**
  String get showVersionsOffline;

  /// No description provided for @showVersionsOpen.
  ///
  /// In en, this message translates to:
  /// **'Open this version'**
  String get showVersionsOpen;

  /// No description provided for @evShowRestored.
  ///
  /// In en, this message translates to:
  /// **'Earlier version of the show opened'**
  String get evShowRestored;

  /// No description provided for @settingsShows.
  ///
  /// In en, this message translates to:
  /// **'Shows'**
  String get settingsShows;

  /// No description provided for @settingsAllShows.
  ///
  /// In en, this message translates to:
  /// **'All shows'**
  String get settingsAllShows;

  /// No description provided for @settingsAllShowsTip.
  ///
  /// In en, this message translates to:
  /// **'All shows in one file, as a backup or for another computer. Import adds the shows that are not there yet and replaces none.'**
  String get settingsAllShowsTip;

  /// No description provided for @settingsShowsExported.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 show exported} other{{count} shows exported}}'**
  String settingsShowsExported(int count);

  /// No description provided for @settingsShowsImported.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No new shows} =1{1 show imported} other{{count} shows imported}}'**
  String settingsShowsImported(int count);

  /// No description provided for @settingsShowsUnreadable.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 show could not be read} other{{count} shows could not be read}}'**
  String settingsShowsUnreadable(int count);

  /// No description provided for @settingsShowsBadFile.
  ///
  /// In en, this message translates to:
  /// **'This is not a file with all shows.'**
  String get settingsShowsBadFile;

  /// No description provided for @limiterReducingShort.
  ///
  /// In en, this message translates to:
  /// **'Limiter · {value}'**
  String limiterReducingShort(String value);

  /// No description provided for @eqLarge.
  ///
  /// In en, this message translates to:
  /// **'Large curve'**
  String get eqLarge;

  /// No description provided for @eqLargeTip.
  ///
  /// In en, this message translates to:
  /// **'The curve fills the page. The list folds into one row; click again to bring it back.'**
  String get eqLargeTip;

  /// No description provided for @eqDividerTip.
  ///
  /// In en, this message translates to:
  /// **'Drag: height of the curve · double click: standard height'**
  String get eqDividerTip;

  /// No description provided for @eqDividerSemantics.
  ///
  /// In en, this message translates to:
  /// **'Height of the curve'**
  String get eqDividerSemantics;

  /// No description provided for @eqPhaseOverlay.
  ///
  /// In en, this message translates to:
  /// **'Overlay phase'**
  String get eqPhaseOverlay;

  /// No description provided for @eqPhaseOverlayOn.
  ///
  /// In en, this message translates to:
  /// **'Phase overlaid'**
  String get eqPhaseOverlayOn;

  /// No description provided for @eqPhaseOverlayTip.
  ///
  /// In en, this message translates to:
  /// **'Draws the phase of this curve over it, ±180° on the right. Without delay, polarity and FIR; the whole path is under Phase.'**
  String get eqPhaseOverlayTip;

  /// No description provided for @legendPhase.
  ///
  /// In en, this message translates to:
  /// **'Phase (right axis)'**
  String get legendPhase;

  /// No description provided for @xoPhase.
  ///
  /// In en, this message translates to:
  /// **'Correct crossover phase …'**
  String get xoPhase;

  /// No description provided for @xoPhaseTitle.
  ///
  /// In en, this message translates to:
  /// **'Correct the phase of the crossover'**
  String get xoPhaseTitle;

  /// No description provided for @xoPhaseTip.
  ///
  /// In en, this message translates to:
  /// **'High-pass and low-pass shift the phase. A FIR on every way takes that shift back; slopes and level stay. The filters stay on in the EQ. After a change of the crossover, correct it again.'**
  String get xoPhaseTip;

  /// No description provided for @xoPhaseNoFilters.
  ///
  /// In en, this message translates to:
  /// **'No output has a high-pass or low-pass switched on.'**
  String get xoPhaseNoFilters;

  /// No description provided for @xoPhaseOthers.
  ///
  /// In en, this message translates to:
  /// **'Other amps ({count} outputs)'**
  String xoPhaseOthers(int count);

  /// No description provided for @xoPhaseMorePairs.
  ///
  /// In en, this message translates to:
  /// **'Also {count} more pairs.'**
  String xoPhaseMorePairs(int count);

  /// No description provided for @xoPhaseLatency.
  ///
  /// In en, this message translates to:
  /// **'Latency'**
  String get xoPhaseLatency;

  /// No description provided for @xoPhaseShort.
  ///
  /// In en, this message translates to:
  /// **'Short · {ms} ms'**
  String xoPhaseShort(String ms);

  /// No description provided for @xoPhaseLong.
  ///
  /// In en, this message translates to:
  /// **'Long · {ms} ms'**
  String xoPhaseLong(String ms);

  /// No description provided for @xoPhaseLatencyTip.
  ///
  /// In en, this message translates to:
  /// **'Everything plays this much later. Short works from about 150 Hz, long from about 80 Hz (24 dB/oct). Steeper crossovers need higher frequencies.'**
  String get xoPhaseLatencyTip;

  /// No description provided for @xoPhaseLeft.
  ///
  /// In en, this message translates to:
  /// **'±{deg}° left'**
  String xoPhaseLeft(String deg);

  /// No description provided for @xoPhaseNotChosen.
  ///
  /// In en, this message translates to:
  /// **'not corrected'**
  String get xoPhaseNotChosen;

  /// No description provided for @xoPhaseLocked.
  ///
  /// In en, this message translates to:
  /// **'Preset locked'**
  String get xoPhaseLocked;

  /// No description provided for @xoPhaseGraphCaption.
  ///
  /// In en, this message translates to:
  /// **'Crossover phase of {channel}: corrected (line) and before (dashed), computed'**
  String xoPhaseGraphCaption(String channel);

  /// No description provided for @xoPhaseNothingChosen.
  ///
  /// In en, this message translates to:
  /// **'Choose at least one filter.'**
  String get xoPhaseNothingChosen;

  /// No description provided for @xoPhaseTooLow.
  ///
  /// In en, this message translates to:
  /// **'Up to {deg}° left at {freq}, level up to {db} dB off: 512 taps are not enough for a filter this low or steep.'**
  String xoPhaseTooLow(String deg, String freq, String db);

  /// No description provided for @xoPhaseTryLong.
  ///
  /// In en, this message translates to:
  /// **'The long latency reaches lower.'**
  String get xoPhaseTryLong;

  /// No description provided for @xoPhaseCancels.
  ///
  /// In en, this message translates to:
  /// **'{low} and {high} then work against each other at {freq} ({db} dB). Correct both ways or check the polarity.'**
  String xoPhaseCancels(String low, String high, String freq, String db);

  /// No description provided for @xoPhaseRises.
  ///
  /// In en, this message translates to:
  /// **'{low} and {high} together get {db} dB louder at {freq}. Linkwitz-Riley adds up flat.'**
  String xoPhaseRises(String low, String high, String db, String freq);

  /// No description provided for @xoPhaseInPhase.
  ///
  /// In en, this message translates to:
  /// **'The ways are in phase at the crossover (computed)'**
  String get xoPhaseInPhase;

  /// No description provided for @xoPhaseReplaces.
  ///
  /// In en, this message translates to:
  /// **'{channel}: replaces the loaded FIR “{name}”.'**
  String xoPhaseReplaces(String channel, String name);

  /// No description provided for @xoPhaseDelayRange.
  ///
  /// In en, this message translates to:
  /// **'The delay does not fit any more: {names}. Without “Keep the timing” it can be loaded.'**
  String xoPhaseDelayRange(String names);

  /// No description provided for @xoPhaseUnreachable.
  ///
  /// In en, this message translates to:
  /// **'{names}: takes no changes now and then plays {ms} ms early.'**
  String xoPhaseUnreachable(String names, String ms);

  /// No description provided for @xoPhaseTiming.
  ///
  /// In en, this message translates to:
  /// **'Keep the timing between all outputs'**
  String get xoPhaseTiming;

  /// No description provided for @xoPhaseTimingCount.
  ///
  /// In en, this message translates to:
  /// **'Keep the timing between all outputs (adds delay to {count})'**
  String xoPhaseTimingCount(int count);

  /// No description provided for @xoPhaseTimingTip.
  ///
  /// In en, this message translates to:
  /// **'The FIRs play later. The other outputs of all amps in the show get as much delay, so the whole system plays {ms} ms later and stays together.'**
  String xoPhaseTimingTip(String ms);

  /// No description provided for @xoPhaseMute.
  ///
  /// In en, this message translates to:
  /// **'Mute the corrected outputs during the transfer'**
  String get xoPhaseMute;

  /// No description provided for @xoPhaseDone.
  ///
  /// In en, this message translates to:
  /// **'Phase correction loaded and confirmed'**
  String get xoPhaseDone;

  /// No description provided for @xoPhaseReverted.
  ///
  /// In en, this message translates to:
  /// **'An amp did not confirm the change. Everything is back as it was.'**
  String get xoPhaseReverted;

  /// No description provided for @xoPhaseInconsistent.
  ///
  /// In en, this message translates to:
  /// **'Not every change was confirmed. Check FIR, delay and mute of the outputs.'**
  String get xoPhaseInconsistent;

  /// No description provided for @undoWhatCrossoverPhase.
  ///
  /// In en, this message translates to:
  /// **'Crossover phase'**
  String get undoWhatCrossoverPhase;
}

class _AppLocalizationsDelegate extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>['de', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'de':
      return AppLocalizationsDe();
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
