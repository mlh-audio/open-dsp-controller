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

  /// No description provided for @demoBanner.
  ///
  /// In en, this message translates to:
  /// **'DEMO – no real amp'**
  String get demoBanner;

  /// No description provided for @lockUi.
  ///
  /// In en, this message translates to:
  /// **'Lock controls (view only)'**
  String get lockUi;

  /// No description provided for @unlockHold.
  ///
  /// In en, this message translates to:
  /// **'Hold to unlock'**
  String get unlockHold;

  /// No description provided for @uiLockedBanner.
  ///
  /// In en, this message translates to:
  /// **'View only – controls are locked'**
  String get uiLockedBanner;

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

  /// No description provided for @summaryAllInSync.
  ///
  /// In en, this message translates to:
  /// **'{count}/{total} in sync'**
  String summaryAllInSync(int count, int total);

  /// No description provided for @summaryWorst.
  ///
  /// In en, this message translates to:
  /// **'{count} {state}'**
  String summaryWorst(int count, String state);

  /// No description provided for @healthInSync.
  ///
  /// In en, this message translates to:
  /// **'in sync'**
  String get healthInSync;

  /// No description provided for @healthSending.
  ///
  /// In en, this message translates to:
  /// **'sending'**
  String get healthSending;

  /// No description provided for @healthDeviating.
  ///
  /// In en, this message translates to:
  /// **'deviating'**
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
  /// **'telemetry stale'**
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
  /// **'deviating'**
  String get paramDeviating;

  /// No description provided for @paramUnverified.
  ///
  /// In en, this message translates to:
  /// **'unverified'**
  String get paramUnverified;

  /// No description provided for @paramChangedOnDevice.
  ///
  /// In en, this message translates to:
  /// **'changed on device'**
  String get paramChangedOnDevice;

  /// No description provided for @unconfirmedFunction.
  ///
  /// In en, this message translates to:
  /// **'Unconfirmed function: not yet checked on a real amp'**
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
  /// **'Protect / fault'**
  String get condFault;

  /// No description provided for @condOpenLoad.
  ///
  /// In en, this message translates to:
  /// **'Open load (hint)'**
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
  /// **'Idle'**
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
  /// **'Older platform'**
  String get platformOlder;

  /// No description provided for @platformNewer.
  ///
  /// In en, this message translates to:
  /// **'Newer platform'**
  String get platformNewer;

  /// No description provided for @platformUnknown.
  ///
  /// In en, this message translates to:
  /// **'Platform unknown'**
  String get platformUnknown;

  /// No description provided for @emptyLiveTitle.
  ///
  /// In en, this message translates to:
  /// **'No amps yet'**
  String get emptyLiveTitle;

  /// No description provided for @emptyLiveBody.
  ///
  /// In en, this message translates to:
  /// **'Search the network or add an amp by its IP address.'**
  String get emptyLiveBody;

  /// No description provided for @emptyLiveTryDemo.
  ///
  /// In en, this message translates to:
  /// **'Try the demo'**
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

  /// No description provided for @comingLater.
  ///
  /// In en, this message translates to:
  /// **'This area follows in a later version.'**
  String get comingLater;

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
  /// **'Peak limiter unverified'**
  String get scenarioUnverifiedPeak;

  /// No description provided for @scenarioForeignLock.
  ///
  /// In en, this message translates to:
  /// **'Import by another controller'**
  String get scenarioForeignLock;

  /// No description provided for @scenarioTelemetryStale.
  ///
  /// In en, this message translates to:
  /// **'Telemetry stale'**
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

  /// No description provided for @languageSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get languageSystem;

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

  /// No description provided for @settingsNetworkInterface.
  ///
  /// In en, this message translates to:
  /// **'Network interface for discovery'**
  String get settingsNetworkInterface;

  /// No description provided for @settingsNetworkInterfaceAuto.
  ///
  /// In en, this message translates to:
  /// **'Automatic (selection follows)'**
  String get settingsNetworkInterfaceAuto;

  /// No description provided for @settingsManualHosts.
  ///
  /// In en, this message translates to:
  /// **'Manual IPs'**
  String get settingsManualHosts;

  /// No description provided for @settingsFunctions.
  ///
  /// In en, this message translates to:
  /// **'Functions'**
  String get settingsFunctions;

  /// No description provided for @settingsShowUnconfirmed.
  ///
  /// In en, this message translates to:
  /// **'Show unconfirmed functions'**
  String get settingsShowUnconfirmed;

  /// No description provided for @settingsShowUnconfirmedHint.
  ///
  /// In en, this message translates to:
  /// **'For example the dynamic EQ editor. Off by default.'**
  String get settingsShowUnconfirmedHint;

  /// No description provided for @settingsOutputLevel.
  ///
  /// In en, this message translates to:
  /// **'Output level column in the overview'**
  String get settingsOutputLevel;

  /// No description provided for @settingsFirMute.
  ///
  /// In en, this message translates to:
  /// **'Mute channel during FIR load'**
  String get settingsFirMute;

  /// No description provided for @settingsLegacyConversion.
  ///
  /// In en, this message translates to:
  /// **'Older-platform files on the newer platform'**
  String get settingsLegacyConversion;

  /// No description provided for @conversionFirmware.
  ///
  /// In en, this message translates to:
  /// **'Firmware converts'**
  String get conversionFirmware;

  /// No description provided for @conversionLiteral.
  ///
  /// In en, this message translates to:
  /// **'Take values literally'**
  String get conversionLiteral;

  /// No description provided for @settingsKeepAwake.
  ///
  /// In en, this message translates to:
  /// **'Keep screen awake (iPad)'**
  String get settingsKeepAwake;

  /// No description provided for @settingsUiLockPin.
  ///
  /// In en, this message translates to:
  /// **'PIN for the control lock'**
  String get settingsUiLockPin;

  /// No description provided for @settingsFollows.
  ///
  /// In en, this message translates to:
  /// **'follows'**
  String get settingsFollows;

  /// No description provided for @settingsDiagnostics.
  ///
  /// In en, this message translates to:
  /// **'Diagnostics'**
  String get settingsDiagnostics;

  /// No description provided for @settingsCopyLog.
  ///
  /// In en, this message translates to:
  /// **'Copy event log'**
  String get settingsCopyLog;

  /// No description provided for @logCopied.
  ///
  /// In en, this message translates to:
  /// **'Event log copied'**
  String get logCopied;

  /// No description provided for @settingsHardwareCheck.
  ///
  /// In en, this message translates to:
  /// **'Hardware check status'**
  String get settingsHardwareCheck;

  /// No description provided for @settingsAboutLicences.
  ///
  /// In en, this message translates to:
  /// **'About and licences'**
  String get settingsAboutLicences;

  /// No description provided for @settingsSessionOnly.
  ///
  /// In en, this message translates to:
  /// **'Settings are kept until the app closes; saving them follows.'**
  String get settingsSessionOnly;

  /// No description provided for @aboutDescription.
  ///
  /// In en, this message translates to:
  /// **'Controller for 4-channel DSP power amplifiers.'**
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
  /// **'Event log'**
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
  /// **'Clear'**
  String get eventLogClear;

  /// No description provided for @eventLogShow.
  ///
  /// In en, this message translates to:
  /// **'Show event log'**
  String get eventLogShow;

  /// No description provided for @eventLogHide.
  ///
  /// In en, this message translates to:
  /// **'Hide event log'**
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
  /// **'Online'**
  String get evDeviceOnline;

  /// No description provided for @evDeviceUnsupported.
  ///
  /// In en, this message translates to:
  /// **'Platform not supported, nothing is sent'**
  String get evDeviceUnsupported;

  /// No description provided for @evUiLocked.
  ///
  /// In en, this message translates to:
  /// **'Controls locked'**
  String get evUiLocked;

  /// No description provided for @evUiUnlocked.
  ///
  /// In en, this message translates to:
  /// **'Controls unlocked'**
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

  /// No description provided for @discoveryNetOnline.
  ///
  /// In en, this message translates to:
  /// **'network online'**
  String get discoveryNetOnline;

  /// No description provided for @discoveryNetOffline.
  ///
  /// In en, this message translates to:
  /// **'network offline'**
  String get discoveryNetOffline;

  /// No description provided for @discoveryIpProblem.
  ///
  /// In en, this message translates to:
  /// **'Check IP configuration'**
  String get discoveryIpProblem;

  /// No description provided for @discoveryIpProblemHint.
  ///
  /// In en, this message translates to:
  /// **'The amp reports a problem with its IP address (for example a link-local address or another subnet). The app still opens it and never changes IP settings.'**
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
  /// **'Hold 2 s to mute all outputs'**
  String get muteAllHold;

  /// No description provided for @unmuteAllHold.
  ///
  /// In en, this message translates to:
  /// **'Hold 2 s to unmute all outputs'**
  String get unmuteAllHold;

  /// No description provided for @muteAllResult.
  ///
  /// In en, this message translates to:
  /// **'Mute all: {ok}/{total} amps confirmed'**
  String muteAllResult(int ok, int total);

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

  /// No description provided for @colChannel.
  ///
  /// In en, this message translates to:
  /// **'CH'**
  String get colChannel;

  /// No description provided for @colName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get colName;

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
  /// **'Vpk'**
  String get colVpk;

  /// No description provided for @colAmps.
  ///
  /// In en, this message translates to:
  /// **'A'**
  String get colAmps;

  /// No description provided for @colLoad.
  ///
  /// In en, this message translates to:
  /// **'Ω est.'**
  String get colLoad;

  /// No description provided for @colTemp.
  ///
  /// In en, this message translates to:
  /// **'Temp'**
  String get colTemp;

  /// No description provided for @colStatus.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get colStatus;

  /// No description provided for @colVolume.
  ///
  /// In en, this message translates to:
  /// **'Vol'**
  String get colVolume;

  /// No description provided for @colMute.
  ///
  /// In en, this message translates to:
  /// **'M'**
  String get colMute;

  /// No description provided for @loadEstimateHint.
  ///
  /// In en, this message translates to:
  /// **'Load estimate V/A, only above 0.1 A; unconfirmed'**
  String get loadEstimateHint;

  /// No description provided for @tempUnitHint.
  ///
  /// In en, this message translates to:
  /// **'Unit not confirmed on hardware'**
  String get tempUnitHint;

  /// No description provided for @grHint.
  ///
  /// In en, this message translates to:
  /// **'Limiter gain reduction in dB (0 = none)'**
  String get grHint;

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

  /// No description provided for @gainClass.
  ///
  /// In en, this message translates to:
  /// **'Class G{value}'**
  String gainClass(int value);

  /// No description provided for @ioLayout.
  ///
  /// In en, this message translates to:
  /// **'{inputs} in / {outputs} out'**
  String ioLayout(int inputs, int outputs);

  /// No description provided for @sceneLabel.
  ///
  /// In en, this message translates to:
  /// **'Scene “{name}”'**
  String sceneLabel(String name);

  /// No description provided for @psuTemp.
  ///
  /// In en, this message translates to:
  /// **'PSU {value}°'**
  String psuTemp(String value);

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

  /// No description provided for @connectingBody.
  ///
  /// In en, this message translates to:
  /// **'Reading the amp\'s state (read only)…'**
  String get connectingBody;

  /// No description provided for @offlineSince.
  ///
  /// In en, this message translates to:
  /// **'offline since {time}'**
  String offlineSince(String time);

  /// No description provided for @noAnswerBody.
  ///
  /// In en, this message translates to:
  /// **'No answer from {host}. Check IP address, cable and power.'**
  String noAnswerBody(String host);

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @evWriteConfirmed.
  ///
  /// In en, this message translates to:
  /// **'Confirmed'**
  String get evWriteConfirmed;

  /// No description provided for @evWriteDeviating.
  ///
  /// In en, this message translates to:
  /// **'Device kept another value'**
  String get evWriteDeviating;

  /// No description provided for @evWriteFailed.
  ///
  /// In en, this message translates to:
  /// **'Not confirmed'**
  String get evWriteFailed;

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
  /// **'Open channel workspace'**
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

  /// No description provided for @workspaceChannels.
  ///
  /// In en, this message translates to:
  /// **'Channel'**
  String get workspaceChannels;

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

  /// No description provided for @priorityTitle.
  ///
  /// In en, this message translates to:
  /// **'Priority chain'**
  String get priorityTitle;

  /// No description provided for @priorityFirst.
  ///
  /// In en, this message translates to:
  /// **'First'**
  String get priorityFirst;

  /// No description provided for @prioritySecond.
  ///
  /// In en, this message translates to:
  /// **'Second'**
  String get prioritySecond;

  /// No description provided for @priorityBackup.
  ///
  /// In en, this message translates to:
  /// **'Backup'**
  String get priorityBackup;

  /// No description provided for @priorityThreshold.
  ///
  /// In en, this message translates to:
  /// **'Switch below'**
  String get priorityThreshold;

  /// No description provided for @priorityFlow.
  ///
  /// In en, this message translates to:
  /// **'{first} → {second} → {backup} · switch below {threshold} dB'**
  String priorityFlow(String first, String second, String backup, String threshold);

  /// No description provided for @priorityThresholdHint.
  ///
  /// In en, this message translates to:
  /// **'Unit dB assumed, not confirmed on hardware'**
  String get priorityThresholdHint;

  /// No description provided for @gainMatchTitle.
  ///
  /// In en, this message translates to:
  /// **'Gain matching per source'**
  String get gainMatchTitle;

  /// No description provided for @gainMatchSemantics.
  ///
  /// In en, this message translates to:
  /// **'{source} {field}'**
  String gainMatchSemantics(String source, String field);

  /// No description provided for @importHint.
  ///
  /// In en, this message translates to:
  /// **'Name, source, priorities and gain matching have no known single command. They are sent as a full verified import (workaround): the amp is locked for about a second, and active peak limiters are marked unverified afterwards.'**
  String get importHint;

  /// No description provided for @readOnlyPriorities.
  ///
  /// In en, this message translates to:
  /// **'This platform does not take the priority chain from an import and no single command is known, so it is shown read only.'**
  String get readOnlyPriorities;

  /// No description provided for @matrixTitle.
  ///
  /// In en, this message translates to:
  /// **'Matrix 4×4'**
  String get matrixTitle;

  /// No description provided for @matrixHint.
  ///
  /// In en, this message translates to:
  /// **'Inputs across, outputs down. Tap a cell to change its level and mute.'**
  String get matrixHint;

  /// No description provided for @matrixCellSemantics.
  ///
  /// In en, this message translates to:
  /// **'{input} to {output}, {value}, {muted}, {state}'**
  String matrixCellSemantics(String input, String output, String value, String muted, String state);

  /// No description provided for @matrixMutedWord.
  ///
  /// In en, this message translates to:
  /// **'muted'**
  String get matrixMutedWord;

  /// No description provided for @matrixOpenWord.
  ///
  /// In en, this message translates to:
  /// **'open'**
  String get matrixOpenWord;

  /// No description provided for @matrixCellTitle.
  ///
  /// In en, this message translates to:
  /// **'{input} → {output}'**
  String matrixCellTitle(String input, String output);

  /// No description provided for @stepDown.
  ///
  /// In en, this message translates to:
  /// **'−{step} dB'**
  String stepDown(String step);

  /// No description provided for @stepUp.
  ///
  /// In en, this message translates to:
  /// **'+{step} dB'**
  String stepUp(String step);

  /// No description provided for @evChannelWrite.
  ///
  /// In en, this message translates to:
  /// **'Channel setting'**
  String get evChannelWrite;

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

  /// No description provided for @sidebarShow.
  ///
  /// In en, this message translates to:
  /// **'Show'**
  String get sidebarShow;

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

  /// No description provided for @livePageLater.
  ///
  /// In en, this message translates to:
  /// **'The live page is built from your groups. Both follow in a later version.'**
  String get livePageLater;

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

  /// No description provided for @connectionNone.
  ///
  /// In en, this message translates to:
  /// **'No amp connected'**
  String get connectionNone;

  /// No description provided for @connectionConnected.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Connected to 1 amp} other{Connected to {count} amps}}'**
  String connectionConnected(int count);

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

  /// No description provided for @unmuteAllShort.
  ///
  /// In en, this message translates to:
  /// **'Unmute all'**
  String get unmuteAllShort;

  /// No description provided for @unmuteRestore.
  ///
  /// In en, this message translates to:
  /// **'Muted · restore'**
  String get unmuteRestore;

  /// No description provided for @unmuteRestoreHold.
  ///
  /// In en, this message translates to:
  /// **'Hold 2 s: restore the mute states from before mute all'**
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
  /// **'Changed on the device'**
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

  /// No description provided for @blockInput.
  ///
  /// In en, this message translates to:
  /// **'Input'**
  String get blockInput;

  /// No description provided for @blockMatrix.
  ///
  /// In en, this message translates to:
  /// **'Matrix'**
  String get blockMatrix;

  /// No description provided for @blockHpLp.
  ///
  /// In en, this message translates to:
  /// **'HP / LP'**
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

  /// No description provided for @blockReadOnly.
  ///
  /// In en, this message translates to:
  /// **'{block}: values as read from the amp. Editing follows in a later version.'**
  String blockReadOnly(String block);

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
  /// **'active'**
  String get chainFirActive;

  /// No description provided for @chainFirBypassed.
  ///
  /// In en, this message translates to:
  /// **'bypassed'**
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

  /// No description provided for @startSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Start a new show or open one you worked on before.'**
  String get startSubtitle;

  /// No description provided for @newShow.
  ///
  /// In en, this message translates to:
  /// **'New show'**
  String get newShow;

  /// No description provided for @newShowHint.
  ///
  /// In en, this message translates to:
  /// **'Empty show; add amps whenever you like.'**
  String get newShowHint;

  /// No description provided for @findAmps.
  ///
  /// In en, this message translates to:
  /// **'Find amps'**
  String get findAmps;

  /// No description provided for @findAmpsHint.
  ///
  /// In en, this message translates to:
  /// **'New show that searches the network for amps right away.'**
  String get findAmpsHint;

  /// No description provided for @recentShows.
  ///
  /// In en, this message translates to:
  /// **'Shows'**
  String get recentShows;

  /// No description provided for @noShowsYet.
  ///
  /// In en, this message translates to:
  /// **'No shows yet. Every show is saved automatically.'**
  String get noShowsYet;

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
  /// **'Demo, not saved'**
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

  /// No description provided for @ampLocationSemantics.
  ///
  /// In en, this message translates to:
  /// **'Location, {location}. Double-click or long press to edit.'**
  String ampLocationSemantics(String location);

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
  /// **'add the amps of this show.'**
  String get hintFindAmps;

  /// No description provided for @hintNameAmps.
  ///
  /// In en, this message translates to:
  /// **'give your amps names. Double-click a name to rename it.'**
  String get hintNameAmps;

  /// No description provided for @hintAddLocations.
  ///
  /// In en, this message translates to:
  /// **'note where each amp is. Double-click “Add location”.'**
  String get hintAddLocations;

  /// No description provided for @hintNameOutputs.
  ///
  /// In en, this message translates to:
  /// **'name the outputs, for example “Sub L”. Double-click a channel name.'**
  String get hintNameOutputs;

  /// No description provided for @settingsNextStepHints.
  ///
  /// In en, this message translates to:
  /// **'Show next-step hints'**
  String get settingsNextStepHints;

  /// No description provided for @settingsNextStepHintsHint.
  ///
  /// In en, this message translates to:
  /// **'One line at the bottom of the work area'**
  String get settingsNextStepHintsHint;

  /// No description provided for @settingsHostsInShow.
  ///
  /// In en, this message translates to:
  /// **'Manual IPs belong to the open show (+ in the sidebar).'**
  String get settingsHostsInShow;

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
