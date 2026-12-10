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

  /// No description provided for @navPresets.
  ///
  /// In en, this message translates to:
  /// **'Presets & files'**
  String get navPresets;

  /// No description provided for @navSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get navSettings;

  /// No description provided for @modeLive.
  ///
  /// In en, this message translates to:
  /// **'Live'**
  String get modeLive;

  /// No description provided for @modeDemo.
  ///
  /// In en, this message translates to:
  /// **'Demo'**
  String get modeDemo;

  /// No description provided for @modeSwitchLabel.
  ///
  /// In en, this message translates to:
  /// **'Mode'**
  String get modeSwitchLabel;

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
  /// **'Add an amp by its IP address. Searching the network follows in the next version.'**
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

  /// No description provided for @settingsNoManualHosts.
  ///
  /// In en, this message translates to:
  /// **'No manual IPs'**
  String get settingsNoManualHosts;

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
