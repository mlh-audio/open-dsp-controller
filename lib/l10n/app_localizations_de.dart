// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for German (`de`).
class AppLocalizationsDe extends AppLocalizations {
  AppLocalizationsDe([String locale = 'de']) : super(locale);

  @override
  String get appTitle => 'Open DSP Controller';

  @override
  String get navOverview => 'Übersicht';

  @override
  String get navGroups => 'Gruppen';

  @override
  String get navPresets => 'Presets & Dateien';

  @override
  String get navSettings => 'Einstellungen';

  @override
  String get modeLive => 'Live';

  @override
  String get modeDemo => 'Demo';

  @override
  String get modeSwitchLabel => 'Modus';

  @override
  String get demoBanner => 'DEMO – kein echter Verstärker';

  @override
  String get lockUi => 'Bedienung sperren (nur ansehen)';

  @override
  String get unlockHold => 'Zum Entsperren halten';

  @override
  String get uiLockedBanner => 'Nur ansehen – Bedienung ist gesperrt';

  @override
  String get moreMenu => 'Mehr';

  @override
  String get about => 'Über';

  @override
  String get summaryNoDevices => 'Keine Verstärker';

  @override
  String summaryAllInSync(int count, int total) {
    return '$count/$total synchron';
  }

  @override
  String summaryWorst(int count, String state) {
    return '$count $state';
  }

  @override
  String get healthInSync => 'synchron';

  @override
  String get healthSending => 'sendet';

  @override
  String get healthDeviating => 'abweichend';

  @override
  String get healthError => 'Fehler';

  @override
  String get healthLocked => 'gesperrt';

  @override
  String get healthTelemetryStale => 'Telemetrie veraltet';

  @override
  String get healthOffline => 'offline';

  @override
  String get healthConnecting => 'verbinde…';

  @override
  String get healthNoAnswer => 'keine Antwort';

  @override
  String get healthUnsupported => 'nicht unterstützt';

  @override
  String get paramUnknown => 'noch nicht gelesen';

  @override
  String get paramConfirmed => 'bestätigt';

  @override
  String get paramSending => 'wird gesendet';

  @override
  String get paramDeviating => 'abweichend';

  @override
  String get paramUnverified => 'nicht verifiziert';

  @override
  String get paramChangedOnDevice => 'am Gerät geändert';

  @override
  String get unconfirmedFunction =>
      'Nicht bestätigte Funktion: noch nicht an einem echten Verstärker geprüft';

  @override
  String get condActive => 'Aktiv';

  @override
  String get condStandby => 'Standby';

  @override
  String get condFault => 'Schutz / Fehler';

  @override
  String get condOpenLoad => 'Keine Last (Hinweis)';

  @override
  String get condWarning => 'Warnung';

  @override
  String get condShortCircuit => 'Kurzschluss / Überlast';

  @override
  String get condOverload => 'Überlast';

  @override
  String get condClip => 'Clip';

  @override
  String get condDcProtect => 'DC-Schutz';

  @override
  String get condPowerError => 'Netzteilfehler';

  @override
  String get condIdle => 'Leerlauf';

  @override
  String get condOverTemperature => 'Übertemperatur';

  @override
  String get condLimiting => 'Begrenzung aktiv';

  @override
  String get condSleep => 'Ruhezustand';

  @override
  String condUnknown(int code) {
    return 'Status $code';
  }

  @override
  String channelOut(int number) {
    return 'Aus $number';
  }

  @override
  String get platformOlder => 'Ältere Plattform';

  @override
  String get platformNewer => 'Neuere Plattform';

  @override
  String get platformUnknown => 'Plattform unbekannt';

  @override
  String get emptyLiveTitle => 'Noch keine Verstärker';

  @override
  String get emptyLiveBody =>
      'Füge einen Verstärker über seine IP-Adresse hinzu. Die Netzwerksuche folgt in der nächsten Version.';

  @override
  String get emptyLiveTryDemo => 'Demo ausprobieren';

  @override
  String get manualIpLabel => 'Manuelle IP';

  @override
  String get manualIpHint => 'z. B. 192.168.1.20 oder 127.0.0.2';

  @override
  String get addHost => 'Hinzufügen';

  @override
  String get invalidIp => 'Keine gültige IPv4-Adresse';

  @override
  String removeHost(String host) {
    return '$host entfernen';
  }

  @override
  String transportFailed(String detail) {
    return 'Das Netzwerk konnte nicht geöffnet werden: $detail';
  }

  @override
  String get comingLater => 'Dieser Bereich folgt in einer späteren Version.';

  @override
  String get demoScenario => 'Szenario';

  @override
  String get scenarioNormal => 'Normal';

  @override
  String get scenarioDeviating => 'Abweichende Werte';

  @override
  String get scenarioUnverifiedPeak => 'Peak-Limiter nicht verifiziert';

  @override
  String get scenarioForeignLock => 'Import durch anderes Steuerprogramm';

  @override
  String get scenarioTelemetryStale => 'Telemetrie veraltet';

  @override
  String get scenarioOffline => 'Offline';

  @override
  String scenarioChannelStatus(String status) {
    return 'Aus 2: $status';
  }

  @override
  String meterSemantics(String channel) {
    return '$channel Signal';
  }

  @override
  String get settingsLanguage => 'Sprache';

  @override
  String get languageSystem => 'System';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageGerman => 'Deutsch';

  @override
  String get settingsTheme => 'Darstellung';

  @override
  String get themeDark => 'Dunkel';

  @override
  String get themeLight => 'Hell';

  @override
  String get themeSystem => 'Wie System';

  @override
  String get settingsNetwork => 'Netzwerk';

  @override
  String get settingsNetworkInterface => 'Netzwerkschnittstelle für die Suche';

  @override
  String get settingsNetworkInterfaceAuto => 'Automatisch (Auswahl folgt)';

  @override
  String get settingsManualHosts => 'Manuelle IPs';

  @override
  String get settingsNoManualHosts => 'Keine manuellen IPs';

  @override
  String get settingsFunctions => 'Funktionen';

  @override
  String get settingsShowUnconfirmed => 'Nicht bestätigte Funktionen anzeigen';

  @override
  String get settingsShowUnconfirmedHint =>
      'Zum Beispiel den Dynamic-EQ-Editor. Standardmäßig aus.';

  @override
  String get settingsOutputLevel => 'Spalte Ausgangspegel in der Übersicht';

  @override
  String get settingsFirMute => 'Kanal beim Laden eines FIR stummschalten';

  @override
  String get settingsLegacyConversion => 'Dateien der älteren Plattform auf der neueren';

  @override
  String get conversionFirmware => 'Firmware konvertiert';

  @override
  String get conversionLiteral => 'Werte wörtlich übernehmen';

  @override
  String get settingsKeepAwake => 'Bildschirm aktiv halten (iPad)';

  @override
  String get settingsUiLockPin => 'PIN für die Bediensperre';

  @override
  String get settingsFollows => 'folgt';

  @override
  String get settingsDiagnostics => 'Diagnose';

  @override
  String get settingsCopyLog => 'Ereignisprotokoll kopieren';

  @override
  String get logCopied => 'Ereignisprotokoll kopiert';

  @override
  String get settingsHardwareCheck => 'Status der Hardware-Prüfung';

  @override
  String get settingsAboutLicences => 'Über und Lizenzen';

  @override
  String get settingsSessionOnly =>
      'Einstellungen bleiben bis zum Beenden der App erhalten; Speichern folgt.';

  @override
  String get aboutDescription => 'Steuerung für 4-Kanal-DSP-Endstufen.';

  @override
  String aboutVersion(String version, String build) {
    return 'Version $version (Build $build)';
  }

  @override
  String get aboutPreRelease => 'Vorabversion';

  @override
  String aboutCopyright(String year, String holder) {
    return '© $year $holder. Alle Rechte vorbehalten.';
  }

  @override
  String get aboutLicences => 'Lizenzen';

  @override
  String get eventLogTitle => 'Ereignisprotokoll';

  @override
  String get eventLogEmpty => 'Keine Ereignisse';

  @override
  String get eventLogOnlyProblems => 'Nur Probleme';

  @override
  String get eventLogClear => 'Leeren';

  @override
  String get eventLogShow => 'Ereignisprotokoll anzeigen';

  @override
  String get eventLogHide => 'Ereignisprotokoll ausblenden';

  @override
  String get evModeLive => 'Live-Modus gestartet';

  @override
  String get evModeDemo => 'Demo-Modus gestartet';

  @override
  String get evHostAdded => 'Manuelle IP hinzugefügt';

  @override
  String get evHostRemoved => 'Manuelle IP entfernt';

  @override
  String get evTransportFailed => 'Netzwerk konnte nicht geöffnet werden';

  @override
  String get evDeviceOnline => 'Online';

  @override
  String get evDeviceUnsupported => 'Plattform nicht unterstützt, es wird nichts gesendet';

  @override
  String get evUiLocked => 'Bedienung gesperrt';

  @override
  String get evUiUnlocked => 'Bedienung entsperrt';

  @override
  String get severityInfo => 'Info';

  @override
  String get severityWarning => 'Warnung';

  @override
  String get severityError => 'Fehler';
}
