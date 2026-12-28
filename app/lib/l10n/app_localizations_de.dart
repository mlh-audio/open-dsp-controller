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
  String get navSettings => 'Einstellungen';

  @override
  String get moreMenu => 'Mehr';

  @override
  String get about => 'Über';

  @override
  String get summaryNoDevices => 'Keine Amps';

  @override
  String get healthInSync => 'bestätigt';

  @override
  String get healthSending => 'sendet';

  @override
  String get healthDeviating => 'weicht ab';

  @override
  String get healthError => 'Fehler';

  @override
  String get healthLocked => 'gesperrt';

  @override
  String get healthTelemetryStale => 'Live-Werte nicht aktuell';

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
  String get paramDeviating => 'weicht ab';

  @override
  String get paramUnverified => 'nicht geprüft';

  @override
  String get paramChangedOnDevice => 'am Amp geändert';

  @override
  String get unconfirmedFunction => 'Noch nicht am Amp geprüft';

  @override
  String get condActive => 'Aktiv';

  @override
  String get condStandby => 'Standby';

  @override
  String get condFault => 'Störung';

  @override
  String get condOpenLoad => 'Keine Last';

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
  String get condIdle => 'Bereit';

  @override
  String get condOverTemperature => 'Übertemperatur';

  @override
  String get condLimiting => 'Limiter greift';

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
  String get platformOlder => 'Firmware 1.18';

  @override
  String get platformNewer => 'Firmware 1.19';

  @override
  String get platformUnknown => 'Firmware unbekannt';

  @override
  String get emptyLiveTitle => 'Noch keine Amps';

  @override
  String get emptyLiveBody =>
      'Suche im Netzwerk oder füge einen Amp über seine IP-Adresse hinzu. Beim Hinzufügen liest die App nur, sie sendet nichts.';

  @override
  String get emptyLiveTryDemo => 'Kein Amp zur Hand? Demo ausprobieren';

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
  String get demoScenario => 'Szenario';

  @override
  String get scenarioNormal => 'Normal';

  @override
  String get scenarioDeviating => 'Abweichende Werte';

  @override
  String get scenarioUnverifiedPeak => 'Peak-Limiter nicht geprüft';

  @override
  String get scenarioForeignLock => 'Andere Software überträgt gerade';

  @override
  String get scenarioTelemetryStale => 'Live-Werte nicht aktuell';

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
  String get settingsShowUnconfirmed => 'Noch nicht am Amp geprüfte Funktionen zeigen';

  @override
  String get settingsShowUnconfirmedHint => 'Zum Beispiel den Dyn.-EQ-Editor. Standard: aus';

  @override
  String get settingsFirMute => 'Kanal beim Laden eines FIR stummschalten';

  @override
  String get settingsDiagnostics => 'Diagnose';

  @override
  String get logCopied => 'Protokoll kopiert';

  @override
  String get aboutDescription => 'Steuerung für DSP-Amps mit 4 Kanälen.';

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
  String get eventLogTitle => 'Protokoll';

  @override
  String get eventLogEmpty => 'Keine Ereignisse';

  @override
  String get eventLogOnlyProblems => 'Nur Probleme';

  @override
  String get eventLogClear => 'Ansicht leeren';

  @override
  String get eventLogShow => 'Protokoll öffnen';

  @override
  String get eventLogHide => 'Protokoll schließen';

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
  String get evDeviceOnline => 'Wieder online, Zustand neu gelesen';

  @override
  String get evDeviceUnsupported => 'Firmware nicht unterstützt, es wird nichts gesendet';

  @override
  String get evUiLocked => 'Bediensperre: Gesperrt (nur ansehen)';

  @override
  String get evUiUnlocked => 'Bediensperre: Bearbeiten';

  @override
  String get severityInfo => 'Info';

  @override
  String get severityWarning => 'Warnung';

  @override
  String get severityError => 'Fehler';

  @override
  String get discoveryTitle => 'Amps im Netzwerk';

  @override
  String get discoveryToggle => 'Amps suchen';

  @override
  String get discoveryScan => 'Jetzt suchen';

  @override
  String get discoveryClose => 'Liste schließen';

  @override
  String get discoveryRefreshing => 'Aktualisiert alle 4 s, solange geöffnet';

  @override
  String get discoverySearching => 'Suche läuft…';

  @override
  String get discoveryEmptyTitle => 'Kein Amp hat geantwortet';

  @override
  String get discoveryEmptySubnet => 'Computer und Amps im selben Subnetz (z. B. 192.168.1.x)';

  @override
  String get discoveryEmptyFirewall =>
      'Firewall lässt UDP durch; unter macOS und auf dem iPad darf diese App das lokale Netzwerk nutzen';

  @override
  String get discoveryEmptyCable => 'Netzwerkkabel und Switch verbunden, Amp eingeschaltet';

  @override
  String get discoveryEmptyManual => 'Oder den Amp unten über seine IP-Adresse hinzufügen';

  @override
  String get discoveryNoMac => 'keine MAC';

  @override
  String get discoveryIpStatic => 'feste IP';

  @override
  String get discoveryIpDhcp => 'DHCP';

  @override
  String get discoveryIpProblem => 'IP-Konfiguration prüfen';

  @override
  String get discoveryIpProblemHint =>
      'Der Amp meldet ein Problem mit seiner IP-Adresse (z. B. link-lokale Adresse oder anderes Subnetz). Die App versucht trotzdem, ihn zu öffnen; ein Amp mit Firmware 1.19 kann mit „Netzwerk einrichten“ eine neue Einstellung bekommen.';

  @override
  String discoveryLastSeen(int seconds) {
    return 'vor $seconds s gesehen';
  }

  @override
  String discoveryNotSeenSince(String time) {
    return 'nicht gesehen seit $time';
  }

  @override
  String discoveryIpChanged(String host) {
    return 'derselbe Amp wie $host (IP geändert)';
  }

  @override
  String get discoveryOpen => 'Öffnen';

  @override
  String get discoveryOpened => 'Geöffnet';

  @override
  String get discNormal => 'Normal';

  @override
  String get discUnknown => 'Status ?';

  @override
  String get emptyLiveSearch => 'Netzwerk durchsuchen';

  @override
  String get muteAllHold => '1 s halten: alle Ausgänge stummschalten';

  @override
  String get unmuteAllHold => '2 s halten: Alle wieder laut';

  @override
  String unmuteAllResult(int ok, int total) {
    return 'Alle laut: $ok/$total Amps bestätigt';
  }

  @override
  String muteAllFailed(String names) {
    return 'Nicht bestätigt: $names';
  }

  @override
  String get muteAllNone => 'Kein Amp ist online';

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
      'Last geschätzt aus Spannung und Strom, erst ab 0,1 A. Noch nicht am Amp geprüft.';

  @override
  String get tempUnitHint => 'Einheit noch nicht am Amp geprüft';

  @override
  String volumeLabel(String channel) {
    return '$channel Pegel';
  }

  @override
  String muteSemantics(String channel, String value, String state) {
    return '$channel stumm, $value, $state';
  }

  @override
  String get valueOn => 'an';

  @override
  String get valueOff => 'aus';

  @override
  String get standby => 'Standby';

  @override
  String standbySemantics(String amp, String value, String state) {
    return '$amp Standby, $value, $state';
  }

  @override
  String standbyConfirmTitle(String amp) {
    return '$amp in Standby schalten?';
  }

  @override
  String get standbyConfirmBody =>
      'Ausgänge dieses Amps führen gerade Signal. Standby schaltet alle vier Ausgänge still.';

  @override
  String get cancel => 'Abbrechen';

  @override
  String offlineSince(String time) {
    return 'offline seit $time';
  }

  @override
  String get retry => 'Erneut versuchen';

  @override
  String evWriteConfirmed(String what) {
    return '$what am Amp bestätigt';
  }

  @override
  String evWriteDeviating(String what) {
    return '$what: Wert weicht ab';
  }

  @override
  String evWriteFailed(String what) {
    return '$what: nicht bestätigt';
  }

  @override
  String get evMuteAll => 'Alle Ausgänge stumm';

  @override
  String get evUnmuteAll => 'Alle Ausgänge wieder laut';

  @override
  String channelIn(int number) {
    return 'Ein $number';
  }

  @override
  String openChannel(String channel) {
    return '$channel öffnen';
  }

  @override
  String get openWorkspace => 'Amp-Seite öffnen';

  @override
  String get workspaceBack => 'Übersicht';

  @override
  String get workspaceUnavailable => 'Dieser Amp ist nicht mehr geöffnet.';

  @override
  String get fieldName => 'Name';

  @override
  String get fieldLevel => 'Pegel';

  @override
  String get fieldMute => 'Stumm';

  @override
  String get fieldDelay => 'Delay';

  @override
  String get fieldPolarity => 'Polarität';

  @override
  String get polarityNormal => 'Normal';

  @override
  String get polarityInverted => 'Invertiert';

  @override
  String channelField(String channel, String field) {
    return '$channel $field';
  }

  @override
  String delayMetres(String metres) {
    return '≈ $metres m bei 343 m/s';
  }

  @override
  String toggleSemantics(String label, String value, String state) {
    return '$label, $value, $state';
  }

  @override
  String nameDialogTitle(String channel) {
    return '$channel umbenennen';
  }

  @override
  String nameDialogHint(int max) {
    return 'Bis zu $max Zeichen: Buchstaben, Ziffern, Leerzeichen und Satzzeichen ohne Umlaute (ASCII).';
  }

  @override
  String get save => 'Speichern';

  @override
  String get close => 'Schließen';

  @override
  String get sourceLabel => 'Quelle';

  @override
  String get sourceAnalog => 'Analog';

  @override
  String get sourceNetwork => 'Dante';

  @override
  String get sourceAes => 'AES';

  @override
  String sourceUnknown(int code) {
    return 'Quelle $code';
  }

  @override
  String sourceNotOffered(String source) {
    return '$source (bei diesem Amp nicht vorhanden)';
  }

  @override
  String get priorityFirst => '1. Quelle';

  @override
  String get prioritySecond => '2. Quelle';

  @override
  String get priorityBackup => 'Reserve';

  @override
  String get priorityThreshold => 'Schwelle';

  @override
  String get priorityBackupHint =>
      'An/aus, wie der Amp es speichert. Was es bei Signalausfall ändert, ist noch nicht am Amp geprüft.';

  @override
  String priorityFlow(String first, String second) {
    return '$first → $second';
  }

  @override
  String get priorityThresholdHint => 'Einheit dB angenommen, noch nicht am Amp geprüft.';

  @override
  String get gainMatchTitle => 'Quellenabgleich';

  @override
  String gainMatchSemantics(String source, String field) {
    return '$source $field';
  }

  @override
  String get matrixHint =>
      'Feld wählen zum Einstellen. Doppelklick oder langes Drücken schaltet den Weg an oder aus.';

  @override
  String matrixCellSemantics(
    String input,
    String output,
    String value,
    String muted,
    String state,
  ) {
    return '$input auf $output, $value, $muted, $state';
  }

  @override
  String matrixCellTitle(String input, String output) {
    return '$input → $output';
  }

  @override
  String get navLivePage => 'Live-Seite';

  @override
  String get navScenes => 'Szenen';

  @override
  String get sidebarAmps => 'Amps';

  @override
  String get sidebarNoAmps => 'Noch kein Amp in dieser Show';

  @override
  String get sidebarNoGroups => 'Noch keine Gruppen';

  @override
  String get sidebarOpen => 'Seitenleiste zeigen';

  @override
  String ampsInShow(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Amps',
      one: '1 Amp',
      zero: 'Keine Amps',
    );
    return '$_temp0';
  }

  @override
  String get connectionDemo => 'Demo-Show';

  @override
  String get menuOpenDemo => 'Demo-Show öffnen';

  @override
  String get menuLeaveDemo => 'Demo-Show verlassen';

  @override
  String get inspectorToggle => 'Inspector ein- oder ausblenden';

  @override
  String get inspectorEmpty => 'Wähle einen Kanal, um hier seine Details zu sehen.';

  @override
  String get signalFlow => 'Signalfluss';

  @override
  String get liveValues => 'Live-Werte';

  @override
  String faderSemantics(String channel) {
    return '$channel Pegelregler';
  }

  @override
  String get muteAllShort => 'Alle stummschalten';

  @override
  String get unmuteRestoreHold => '2 s halten: Wiederherstellen';

  @override
  String get evMutesRestored => 'Stummschaltungen wiederhergestellt';

  @override
  String get evUndone => 'Rückgängig gemacht';

  @override
  String get evRedone => 'Wiederhergestellt';

  @override
  String get undoNothing => 'Nichts rückgängig zu machen';

  @override
  String get redoNothing => 'Nichts wiederherzustellen';

  @override
  String undoTooltip(String what) {
    return 'Rückgängig: $what';
  }

  @override
  String redoTooltip(String what) {
    return 'Wiederholen: $what';
  }

  @override
  String get undoConflictTitle => 'Am Amp geändert';

  @override
  String undoConflictBody(String fields) {
    return '$fields wurde inzwischen außerhalb dieser App geändert. Trotzdem den früheren Wert schreiben?';
  }

  @override
  String get undoConflictOverwrite => 'Trotzdem schreiben';

  @override
  String get undoRefused =>
      'Schritt übersprungen: Ein Wert liegt außerhalb des Bereichs dieser App. Es wurde nichts gesendet.';

  @override
  String get undoFailed => 'Rückgängig wurde vom Amp nicht bestätigt';

  @override
  String get blockSource => 'Quelle';

  @override
  String get blockMatrix => 'Matrix';

  @override
  String get blockHpLp => 'Weiche';

  @override
  String get blockPeq => 'PEQ';

  @override
  String get blockFir => 'FIR';

  @override
  String get blockLimiter => 'Limiter';

  @override
  String get blockOutput => 'Ausgang';

  @override
  String blockSemantics(String block, String summary, String state) {
    return '$block, $summary, $state';
  }

  @override
  String get chainNoRoute => 'kein Weg';

  @override
  String chainHpLp(String hp, String lp) {
    return 'HP $hp · LP $lp';
  }

  @override
  String chainPeq(int on, int total) {
    return '$on von $total aktiv';
  }

  @override
  String get chainFirActive => 'an';

  @override
  String get chainFirBypassed => 'aus';

  @override
  String chainLimiter(String rms, String peak) {
    return 'RMS $rms · Peak $peak';
  }

  @override
  String get outputModeLowZ => 'Low-Z';

  @override
  String get filterHighPass => 'Hochpass';

  @override
  String get filterLowPass => 'Tiefpass';

  @override
  String filterBand(int n) {
    return 'Band $n';
  }

  @override
  String get limiterRms => 'RMS-Limiter';

  @override
  String get limiterPeak => 'Peak-Limiter';

  @override
  String get untitledShow => 'Unbenannte Show';

  @override
  String get newShow => 'Neue Show';

  @override
  String get findAmps => 'Amps suchen';

  @override
  String get recentShows => 'Zuletzt geöffnet';

  @override
  String groupsInShow(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Gruppen',
      one: '1 Gruppe',
      zero: 'keine Gruppen',
    );
    return '$_temp0';
  }

  @override
  String scenesInShow(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Szenen',
      one: '1 Szene',
      zero: 'keine Szenen',
    );
    return '$_temp0';
  }

  @override
  String get deleteShow => 'Show löschen';

  @override
  String deleteShowTitle(String name) {
    return '„$name“ löschen?';
  }

  @override
  String get deleteShowBody =>
      'Die Show wird von diesem Computer entfernt. Die Amps behalten ihre Einstellungen.';

  @override
  String get menuCloseShow => 'Show schließen';

  @override
  String get showDemoNotSaved => 'Wird nicht gespeichert';

  @override
  String get showAutosave => 'Wird automatisch gespeichert';

  @override
  String showSavedAt(String time) {
    return 'Gespeichert $time';
  }

  @override
  String showNameSemantics(String name) {
    return 'Show-Name, $name. Doppelklick oder lange drücken zum Umbenennen.';
  }

  @override
  String ampNameSemantics(String name) {
    return 'Amp-Name, $name. Doppelklick oder lange drücken zum Umbenennen.';
  }

  @override
  String get addLocation => 'Standort hinzufügen';

  @override
  String get nextStep => 'Nächster Schritt';

  @override
  String nextStepSemantics(String text) {
    return 'Nächster Schritt: $text';
  }

  @override
  String get nextStepDismiss => 'Hinweis ausblenden';

  @override
  String get hintFindAmps => 'Füge die Amps dieser Show hinzu.';

  @override
  String get hintNameAmps => 'Gib deinen Amps Namen. Ein Doppelklick auf den Namen benennt ihn um.';

  @override
  String get hintAddLocations =>
      'Trage ein, wo jeder Amp steht: Menü „…“ am Amp, dann „Standort ändern …“.';

  @override
  String get hintNameOutputs =>
      'Benenne die Ausgänge, zum Beispiel „Sub L“: Doppelklick auf den Kanalnamen.';

  @override
  String get settingsNextStepHints => 'Hinweise zum nächsten Schritt';

  @override
  String get evShowOpened => 'Show geöffnet';

  @override
  String get evShowOpenFailed => 'Show konnte nicht geöffnet werden';

  @override
  String get evShowSaveFailed => 'Show konnte nicht gespeichert werden';

  @override
  String get evProblem => 'Problem';

  @override
  String get problemNetPortInUseTitle => 'Netzwerk-Port belegt';

  @override
  String get problemNetPortInUseCause =>
      'Ein anderes Programm auf diesem Rechner nutzt den Steuer-Port schon, oft die Software des Herstellers oder ein zweites Fenster dieser App.';

  @override
  String get problemNetPortInUseAction =>
      'Beende das andere Programm und wähle dann „Erneut versuchen“.';

  @override
  String get problemNetBindFailedTitle => 'Netzwerk konnte nicht geöffnet werden';

  @override
  String get problemNetBindFailedCause =>
      'Das Betriebssystem hat die Netzwerkverbindung zu den Amps nicht geöffnet.';

  @override
  String get problemNetBindFailedAction =>
      'Prüfe, ob ein Netzwerk verbunden ist, und wähle „Erneut versuchen“. Passiert es wieder, speichere eine Diagnosedatei und schicke sie an den Support.';

  @override
  String get problemNetNoInterfaceTitle => 'Kein Netzwerk verbunden';

  @override
  String get problemNetNoInterfaceCause =>
      'Dieser Rechner hat keine aktive Netzwerkverbindung (Kabel oder WLAN), über die Amps erreichbar sind.';

  @override
  String get problemNetNoInterfaceAction =>
      'Verbinde den Rechner mit dem Netzwerk der Amps und suche erneut.';

  @override
  String get problemNetPermissionDeniedTitle => 'Zugriff auf lokales Netzwerk nicht erlaubt';

  @override
  String get problemNetPermissionDeniedCause =>
      'Das Betriebssystem sperrt diese App für das lokale Netzwerk.';

  @override
  String get problemNetPermissionDeniedAction =>
      'Erlaube der App den Zugriff auf das lokale Netzwerk in den Systemeinstellungen (Datenschutz, Lokales Netzwerk) und starte die App neu.';

  @override
  String get problemNetSendFailedTitle => 'Nachricht konnte nicht gesendet werden';

  @override
  String get problemNetSendFailedCause =>
      'Das Betriebssystem hat eine Nachricht an diesen Amp abgelehnt, zum Beispiel weil das Netzwerk gerade getrennt wurde.';

  @override
  String get problemNetSendFailedAction =>
      'Prüfe die Netzwerkverbindung. Die App versucht es bei der nächsten Änderung erneut.';

  @override
  String get problemNetSocketLostTitle => 'Netzwerkverbindung verloren';

  @override
  String get problemNetSocketLostCause =>
      'Das Betriebssystem hat die Netzwerkverbindung der App zu den Amps geschlossen, zum Beispiel nach dem Ruhezustand oder einem Netzwerkwechsel.';

  @override
  String get problemNetSocketLostAction =>
      'Wähle „Erneut versuchen“, um das Netzwerk neu zu öffnen. Deine Show bleibt offen.';

  @override
  String get problemDiscNothingFoundTitle => 'Keine Amps gefunden';

  @override
  String get problemDiscNothingFoundCause =>
      'Die Suche hat keine Antwort bekommen. Amps antworten nur im selben Netzwerksegment und nur, wenn sie eingeschaltet sind.';

  @override
  String get problemDiscNothingFoundAction =>
      'Prüfe Strom, Kabel und ob der Rechner im selben Netzwerk ist. Oder füge einen Amp über seine IP-Adresse hinzu.';

  @override
  String get problemDiscMultiNicTitle => 'Mehrere Netzwerke verbunden';

  @override
  String get problemDiscMultiNicCause =>
      'Dieser Rechner ist mit mehr als einem Netzwerk verbunden. Die Suche erreicht eventuell nicht alle.';

  @override
  String get problemDiscMultiNicAction =>
      'Fehlt ein Amp, füge ihn über seine IP-Adresse hinzu oder trenne das nicht benötigte Netzwerk.';

  @override
  String get problemDiscIpProblemTitle => 'Amp meldet IP-Problem';

  @override
  String get problemDiscIpProblemCause =>
      'Der Amp meldet selbst, dass seine Netzwerkadresse nicht zum Netzwerk passt.';

  @override
  String get problemDiscIpProblemAction =>
      'Gib dem Amp eine Adresse, die zum Netzwerk passt: auf seiner Amp-Seite (Netzwerk) oder, wenn er sich nicht öffnen lässt, mit „Netzwerk einrichten“ in der Suche (Firmware 1.19).';

  @override
  String get problemDiscDuplicateIpTitle => 'Zwei Amps mit derselben IP-Adresse';

  @override
  String get problemDiscDuplicateIpCause =>
      'Zwei Geräte antworten mit derselben IP-Adresse. Nachrichten können beim falschen Amp ankommen.';

  @override
  String get problemDiscDuplicateIpAction =>
      'Gib jedem Amp eine eigene IP-Adresse, bevor du Einstellungen änderst.';

  @override
  String get problemDiscInvalidIpTitle => 'Keine gültige IP-Adresse';

  @override
  String get problemDiscInvalidIpCause =>
      'Die eingegebene Adresse ist keine IPv4-Adresse wie 192.168.1.20.';

  @override
  String get problemDiscInvalidIpAction =>
      'Gib vier Zahlen von 0 bis 255 ein, getrennt durch Punkte.';

  @override
  String get problemDevNoAnswerTitle => 'Amp antwortet nicht';

  @override
  String get problemDevNoAnswerCause =>
      'Der Amp unter dieser Adresse hat nicht geantwortet. Er ist vielleicht aus, in einem anderen Netzwerk oder hat eine andere IP-Adresse.';

  @override
  String get problemDevNoAnswerAction =>
      'Prüfe Strom, Kabel und IP-Adresse und wähle dann „Erneut verbinden“.';

  @override
  String get problemDevConnectSlowTitle => 'Verbinden dauert lange';

  @override
  String get problemDevConnectSlowCause =>
      'Der Amp antwortet, aber das Lesen seines Zustands dauert länger als üblich. Das Netzwerk ist vielleicht ausgelastet oder verliert Nachrichten.';

  @override
  String get problemDevConnectSlowAction =>
      'Warte einen Moment. Bleibt es so, prüfe Kabel und Switches zwischen Rechner und Amp.';

  @override
  String get problemDevOfflineTitle => 'Amp offline';

  @override
  String get problemDevOfflineCause =>
      'Der Amp antwortet nicht mehr. Er wurde ausgeschaltet, ausgesteckt oder das Netzwerk dazwischen ist unterbrochen.';

  @override
  String get problemDevOfflineAction =>
      'Prüfe Strom und Kabel. Die App verbindet sich von selbst neu und liest den Zustand wieder, ohne etwas zu senden.';

  @override
  String get problemDevBackOnlineTitle => 'Amp wieder online';

  @override
  String get problemDevBackOnlineCause =>
      'Der Amp antwortet wieder. Sein Zustand wurde neu gelesen; zwischendurch geänderte Werte sind als am Amp geändert markiert.';

  @override
  String get problemDevBackOnlineAction => 'Nichts zu tun.';

  @override
  String get problemDevTelemetryStaleTitle => 'Live-Werte nicht aktuell';

  @override
  String get problemDevTelemetryStaleCause =>
      'Der Amp antwortet, aber seine Live-Werte (Pegel, Temperatur) sind seit über einer Sekunde nicht aktualisiert.';

  @override
  String get problemDevTelemetryStaleAction =>
      'Meist verschwindet das von selbst. Bleibt es, prüfe Netzwerklast und Kabel.';

  @override
  String get problemDevHeartbeatFailedTitle => 'Abfrage der Live-Werte fehlgeschlagen';

  @override
  String get problemDevHeartbeatFailedCause =>
      'Eine Abfrage der Live-Werte blieb ohne Antwort. Einzelne Verluste sind in einem ausgelasteten Netzwerk normal.';

  @override
  String get problemDevHeartbeatFailedAction =>
      'Nichts zu tun, solange der Amp nicht offline geht.';

  @override
  String get problemDevHeartbeatMalformedTitle => 'Live-Werte nicht lesbar';

  @override
  String get problemDevHeartbeatMalformedCause =>
      'Der Amp sendet Live-Werte in einer Form, die diese App nicht lesen kann. Pegel und Kanalstatus werden nicht angezeigt.';

  @override
  String get problemDevHeartbeatMalformedAction =>
      'Einstellungen funktionieren weiter. Speichere eine Diagnosedatei und schicke sie mit der Firmware-Version des Amps an den Support.';

  @override
  String get problemDevUnsupportedFirmwareTitle => 'Firmware nicht unterstützt';

  @override
  String get problemDevUnsupportedFirmwareCause =>
      'Dieser Amp hat eine Firmware, die diese App nicht kennt. Zum Schutz des Amps sendet die App nichts an ihn.';

  @override
  String get problemDevUnsupportedFirmwareAction =>
      'Nutze für diesen Amp die Software des Herstellers oder schicke eine Diagnosedatei, damit der Support die Firmware prüfen kann.';

  @override
  String get problemDevUnsupportedLayoutTitle => 'Amp-Modell nicht unterstützt';

  @override
  String get problemDevUnsupportedLayoutCause =>
      'Der Amp meldet einen Kanalaufbau oder ein Modell, das diese App nicht unterstützt. Zum Schutz des Amps sendet die App nichts an ihn.';

  @override
  String get problemDevUnsupportedLayoutAction =>
      'Nutze für diesen Amp die Software des Herstellers oder schicke eine Diagnosedatei an den Support.';

  @override
  String get problemDevClassMismatchTitle => 'Leistung des Amps passt nicht';

  @override
  String get problemDevClassMismatchCause =>
      'Die Leistung des Amps (maximale Ausgangsspannung) weicht von der in der Show oder im Preset ab. Limiter- und Pegelwerte passen eventuell nicht.';

  @override
  String get problemDevClassMismatchAction =>
      'Prüfe, ob der richtige Amp unter dieser Adresse ist, und prüfe dann die Limiter.';

  @override
  String get problemDevLockedForeignTitle => 'Von anderem Steuerrechner belegt';

  @override
  String get problemDevLockedForeignCause =>
      'Ein anderer Rechner überträgt gerade ein Preset oder FIR-Filter an diesen Amp. Änderungen von hier werden so lange zurückgehalten.';

  @override
  String get problemDevLockedForeignAction =>
      'Warte, bis die andere Übertragung fertig ist. Die Sperre endet von selbst.';

  @override
  String get problemDevLockedOwnTitle => 'Übertragung läuft';

  @override
  String get problemDevLockedOwnCause =>
      'Diese App überträgt gerade ein Preset oder FIR-Filter an den Amp. Andere Änderungen warten, bis sie fertig ist.';

  @override
  String get problemDevLockedOwnAction => 'Warte, bis die Übertragung fertig ist.';

  @override
  String get problemDevChangedOnDeviceTitle => 'Am Amp geändert';

  @override
  String get problemDevChangedOnDeviceCause =>
      'Dieser Wert wurde außerhalb dieser App geändert, am Amp selbst oder von einem anderen Steuerrechner. Die App zeigt den Wert des Amps.';

  @override
  String get problemDevChangedOnDeviceAction =>
      'Nichts zu tun. Setze den Wert hier neu, wenn du deinen alten Wert zurück willst.';

  @override
  String get problemDevCommErrorTitle => 'Kommunikationsproblem';

  @override
  String get problemDevCommErrorCause =>
      'Mehrere Änderungen hintereinander blieben ohne Antwort, obwohl der Amp noch Live-Werte meldet. Nachrichten gehen unterwegs verloren.';

  @override
  String get problemDevCommErrorAction =>
      'Prüfe Kabel und Switches und dass kein anderes Programm mit dem Amp spricht. Die Meldung verschwindet mit der nächsten bestätigten Änderung.';

  @override
  String get problemDevStateUndecodableTitle => 'Zustand des Amps nicht lesbar';

  @override
  String get problemDevStateUndecodableCause =>
      'Der Zustand, den der Amp geschickt hat, konnte nicht vollständig gelesen werden. Die App ändert nichts, was sie nicht lesen konnte.';

  @override
  String get problemDevStateUndecodableAction =>
      'Warte einen Moment. Bleibt es, speichere eine Diagnosedatei und schicke sie an den Support.';

  @override
  String get problemDevResumedTitle => 'App fortgesetzt';

  @override
  String get problemDevResumedCause =>
      'Die App war im Hintergrund. Die Zustände der Amps wurden neu gelesen, um zwischenzeitliche Änderungen zu erkennen.';

  @override
  String get problemDevResumedAction => 'Nichts zu tun.';

  @override
  String get problemWriteNoAckTitle => 'Änderung nicht bestätigt';

  @override
  String get problemWriteNoAckCause =>
      'Der Amp hat die Änderung auch nach mehreren Versuchen nicht bestätigt. Sie ist vielleicht nicht angekommen.';

  @override
  String get problemWriteNoAckAction =>
      'Prüfe die Verbindung und setze den Wert erneut. Das Feld zeigt, was der Amp wirklich hat.';

  @override
  String get problemWriteNoReadbackTitle => 'Wert konnte nicht zurückgelesen werden';

  @override
  String get problemWriteNoReadbackCause =>
      'Die Änderung wurde gesendet, aber das Zurücklesen vom Amp ist fehlgeschlagen. Ob der Amp sie übernommen hat, ist unklar.';

  @override
  String get problemWriteNoReadbackAction =>
      'Setze den Wert erneut oder warte auf das nächste automatische Lesen.';

  @override
  String get problemWriteDeviatingTitle => 'Wert weicht ab';

  @override
  String get problemWriteDeviatingCause =>
      'Die App hat den Wert gesendet und danach zurückgelesen. Der Amp meldet einen anderen Wert. Der Amp arbeitet mit seinem Wert.';

  @override
  String get problemWriteDeviatingAction =>
      'Amp-Wert übernehmen, wenn sein Wert passt: dann zeigt die App ihn als bestätigt. Oder den Wert erneut senden. Ein Anheben über die Lautsprecher-Grenze fragt wie auf der Limiter-Seite nach.';

  @override
  String get problemWriteOutOfRangeTitle => 'Wert außerhalb des Bereichs';

  @override
  String get problemWriteOutOfRangeCause =>
      'Der Wert liegt außerhalb des Bereichs, den dieser Amp annimmt. Es wurde nichts gesendet.';

  @override
  String get problemWriteOutOfRangeAction =>
      'Gib einen Wert innerhalb des unten angezeigten Bereichs ein.';

  @override
  String get problemWriteInvalidTitle => 'Wert nicht angenommen';

  @override
  String get problemWriteInvalidCause =>
      'Die App hat diesen Wert vor dem Senden abgelehnt, weil er nicht zu diesem Parameter passt. Es wurde nichts gesendet.';

  @override
  String get problemWriteInvalidAction =>
      'Prüfe den Wert. Sieht er richtig aus, speichere eine Diagnosedatei und schicke sie an den Support.';

  @override
  String get problemWriteNameInvalidTitle => 'Name nicht möglich';

  @override
  String get problemWriteNameInvalidCause =>
      'Der Name ist zu lang oder enthält Zeichen, die der Amp nicht speichern kann. Es wurde nichts gesendet.';

  @override
  String get problemWriteNameInvalidAction =>
      'Verwende einen kürzeren Namen nur mit Buchstaben, Ziffern und einfachen Satzzeichen.';

  @override
  String get problemWriteBlockedPlatformTitle => 'Auf diesem Amp nicht verfügbar';

  @override
  String get problemWriteBlockedPlatformCause =>
      'Diese Einstellung gibt es nur bei der anderen Firmware (1.18 oder 1.19).';

  @override
  String get problemWriteBlockedPlatformAction => 'Nichts zu tun.';

  @override
  String get problemWriteNotTakenByImportTitle => 'Auf diesem Amp nur lesbar';

  @override
  String get problemWriteNotTakenByImportCause =>
      'Bei dieser Firmware kann die App die Einstellung nicht senden, ein Befehl dafür ist noch nicht bekannt. Die App zeigt den Wert, kann ihn aber nicht ändern.';

  @override
  String get problemWriteNotTakenByImportAction =>
      'Ändere ihn am Amp selbst oder mit der Software des Herstellers.';

  @override
  String get problemWriteNotNowTitle => 'Gerade nicht möglich';

  @override
  String get problemWriteNotNowCause =>
      'Der Amp ist offline, verbindet noch oder ist mit einer Übertragung beschäftigt, deshalb werden Änderungen zurückgehalten.';

  @override
  String get problemWriteNotNowAction =>
      'Warte, bis der Amp synchron ist, und versuche es dann erneut.';

  @override
  String get problemWriteViaImportTitle => 'Als komplette Übertragung gesendet';

  @override
  String get problemWriteViaImportCause =>
      'Für diese Einstellung gibt es keinen direkten Befehl, deshalb sendet die App den kompletten Zustand und prüft ihn danach. Das dauert einige Sekunden.';

  @override
  String get problemWriteViaImportAction =>
      'Nichts zu tun. Schalte den Amp während der Übertragung nicht aus.';

  @override
  String get problemMuteAllPartialTitle => 'Nicht alle Amps stumm';

  @override
  String get problemMuteAllPartialCause =>
      'Alle stumm hat nicht jeden Amp erreicht. Die unten genannten Amps spielen eventuell noch.';

  @override
  String get problemMuteAllPartialAction =>
      'Schalte diese Amps sofort von Hand stumm oder prüfe ihre Verbindung.';

  @override
  String get problemLimPeakUnverifiedTitle => 'Peak-Limiter nicht geprüft';

  @override
  String get problemLimPeakUnverifiedCause =>
      'Bekannte Einschränkung bei Firmware 1.18: Eine Änderung am Peak-Limiter lässt sich nicht zurücklesen, deshalb kann die App nicht bestätigen, dass sie wirkt.';

  @override
  String get problemLimPeakUnverifiedAction =>
      'Wähle „Erneut schreiben“ am Kanal, um den Limiter erneut zu senden. Prüfe die Ausgabe am Amp, wenn es darauf ankommt.';

  @override
  String get problemLimAboveClassMaxTitle => 'Limiter über dem Maximum';

  @override
  String get problemLimAboveClassMaxCause =>
      'Der Limiter-Wert liegt über dem, was die Leistung dieses Amps erlaubt. Es wurde nichts gesendet.';

  @override
  String get problemLimAboveClassMaxAction =>
      'Gib einen Wert bis zum unten angezeigten Maximum ein.';

  @override
  String get problemOutModeKeptTitle => 'Ausgangsmodus nicht geändert';

  @override
  String get problemOutModeKeptCause =>
      'Der Amp hat nach der Änderung seinen bisherigen Ausgangsmodus behalten.';

  @override
  String get problemOutModeKeptAction =>
      'Prüfe den Modus am Amp und versuche es erneut. Bleibt es, speichere eine Diagnosedatei und schicke sie an den Support.';

  @override
  String get problemChFaultTitle => 'Kanalschutz aktiv';

  @override
  String get problemChFaultCause =>
      'Der Amp meldet, dass er diesen Ausgang zum Schutz abgeschaltet hat. Meist ist die Last zu niedrig, ein Kabel hat einen Kurzschluss oder der Ausgang war zu lange übersteuert.';

  @override
  String get problemChFaultAction =>
      'Lautsprecher und Kabel an diesem Ausgang prüfen. Der Amp schaltet den Ausgang selbst wieder ein, wenn der Grund weg ist. Die App sendet dafür nichts.';

  @override
  String get problemChShortOverloadTitle => 'Kurzschluss oder Überlast';

  @override
  String get problemChShortOverloadCause =>
      'Der Amp erkennt einen Kurzschluss oder eine zu niedrige Impedanz an diesem Ausgang.';

  @override
  String get problemChShortOverloadAction =>
      'Prüfe das Lautsprecherkabel auf Kurzschluss und die Gesamtimpedanz der angeschlossenen Lautsprecher.';

  @override
  String get problemChDcProtectTitle => 'DC-Schutz';

  @override
  String get problemChDcProtectCause =>
      'Der Amp hat Gleichspannung an diesem Ausgang erkannt und ihn zum Schutz der Lautsprecher abgeschaltet.';

  @override
  String get problemChDcProtectAction =>
      'Trenne den Lautsprecher und lass den Amp prüfen, wenn das nicht verschwindet.';

  @override
  String get problemChPowerErrorTitle => 'Fehler im Netzteil';

  @override
  String get problemChPowerErrorCause =>
      'Der Amp meldet ein Problem mit der Stromversorgung an diesem Kanal.';

  @override
  String get problemChPowerErrorAction =>
      'Prüfe die Netzversorgung. Bleibt es, schalte den Amp aus und lass ihn prüfen.';

  @override
  String get problemChOverTempTitle => 'Übertemperatur';

  @override
  String get problemChOverTempCause =>
      'Dieser Kanal ist zu heiß, der Amp hat die Ausgabe reduziert oder gestoppt.';

  @override
  String get problemChOverTempAction =>
      'Prüfe Belüftung und Luftstrom und reduziere den Pegel. Der Kanal kommt zurück, wenn er abgekühlt ist.';

  @override
  String get problemChOpenLoadTitle => 'Keine Last erkannt';

  @override
  String get problemChOpenLoadCause =>
      'Der Amp erkennt keine Last an diesem Ausgang: kein Lautsprecher angeschlossen oder ein defektes Kabel.';

  @override
  String get problemChOpenLoadAction =>
      'Soll hier ein Lautsprecher hängen, prüfe Stecker und Kabel.';

  @override
  String get problemChClipTitle => 'Übersteuerung';

  @override
  String get problemChClipCause =>
      'Das Signal auf diesem Kanal ist zu laut und wird abgeschnitten.';

  @override
  String get problemChClipAction => 'Reduziere den Eingangspegel oder die Kanalverstärkung.';

  @override
  String get problemChLimitingTitle => 'Limiter aktiv';

  @override
  String get problemChLimitingCause =>
      'Der Limiter dieses Kanals reduziert den Pegel, wie eingestellt.';

  @override
  String get problemChLimitingAction =>
      'Nichts zu tun, außer er begrenzt dauernd; dann reduziere den Pegel.';

  @override
  String get problemChUnknownTitle => 'Unbekannter Kanalstatus';

  @override
  String get problemChUnknownCause =>
      'Der Amp meldet einen Kanalstatus, den diese App nicht kennt.';

  @override
  String get problemChUnknownAction =>
      'Sieh auf das Display des Amps. Schicke eine Diagnosedatei, damit der Support diesen Status ergänzen kann.';

  @override
  String get problemImportPlatformMismatchTitle => 'Preset ist für die andere Firmware';

  @override
  String get problemImportPlatformMismatchCause =>
      'Diese Preset-Datei wurde für die andere Firmware erstellt (1.18 oder 1.19). Es wurde nichts gesendet.';

  @override
  String get problemImportPlatformMismatchAction =>
      'Öffne ein Preset, das für die Firmware dieses Amps erstellt wurde.';

  @override
  String get problemImportV119AsV118Title => 'Preset zu neu für diesen Amp';

  @override
  String get problemImportV119AsV118Cause =>
      'Dieses Preset ist für Firmware 1.19 und lässt sich nicht für 1.18 umwandeln. Es wurde nichts gesendet.';

  @override
  String get problemImportV119AsV118Action => 'Nutze ein Preset für Firmware 1.18.';

  @override
  String get problemImportPresetInvalidTitle => 'Preset enthält ungültige Werte';

  @override
  String get problemImportPresetInvalidCause =>
      'Einige Werte im Preset liegen außerhalb dessen, was der Amp annimmt. Es wurde nichts gesendet.';

  @override
  String get problemImportPresetInvalidAction =>
      'Prüfe die unten genannten Felder im Preset oder nutze ein anderes Preset.';

  @override
  String get problemImportReadFailedTitle => 'Zustand des Amps nicht lesbar';

  @override
  String get problemImportReadFailedCause =>
      'Vor oder nach der Übertragung konnte der Zustand des Amps nicht gelesen werden, deshalb lässt sich die Übertragung nicht prüfen.';

  @override
  String get problemImportReadFailedAction => 'Prüfe die Verbindung und versuche es erneut.';

  @override
  String get problemImportReadbackDiffersTitle => 'Übertragung nicht vollständig übernommen';

  @override
  String get problemImportReadbackDiffersCause =>
      'Nach der Übertragung meldet der Amp für die unten genannten Felder andere Werte als gesendet.';

  @override
  String get problemImportReadbackDiffersAction =>
      'Versuche die Übertragung erneut. Weichen dieselben Felder wieder ab, speichere eine Diagnosedatei und schicke sie an den Support.';

  @override
  String get problemImportFieldsIgnoredTitle => 'Einige Felder werden nicht übertragen';

  @override
  String get problemImportFieldsIgnoredCause =>
      'Diese Firmware übernimmt einige Felder einer Preset-Übertragung nicht (bekannte Einschränkung). Sie behalten ihren aktuellen Wert am Amp.';

  @override
  String get problemImportFieldsIgnoredAction =>
      'Nichts zu tun. Stelle diese Felder bei Bedarf am Amp ein.';

  @override
  String get problemImportConvertedTitle => 'Preset wurde umgewandelt';

  @override
  String get problemImportConvertedCause =>
      'Das Preset ist für Firmware 1.18 und wurde für diesen Amp angepasst. Der Amp passt beim Übernehmen eventuell einige Pegel an.';

  @override
  String get problemImportConvertedAction => 'Prüfe Pegel und Limiter nach der Übertragung.';

  @override
  String get problemSceneDirUnreadableTitle => 'Speicherplätze nicht lesbar';

  @override
  String get problemSceneDirUnreadableCause =>
      'Die Liste der Speicherplätze im Amp konnte nicht gelesen werden.';

  @override
  String get problemSceneDirUnreadableAction => 'Prüfe die Verbindung und versuche es erneut.';

  @override
  String get problemSceneSlotEmptyTitle => 'Speicherplatz ist leer';

  @override
  String get problemSceneSlotEmptyCause =>
      'Auf diesem Speicherplatz ist am Amp nichts gespeichert. Es wurde nichts abgerufen.';

  @override
  String get problemSceneSlotEmptyAction =>
      'Wähle einen Speicherplatz, auf dem etwas gespeichert ist.';

  @override
  String get problemSceneSlotErasedRestoredTitle =>
      'Leerer Speicherplatz, Zustand wiederhergestellt';

  @override
  String get problemSceneSlotErasedRestoredCause =>
      'Der Speicherplatz war gelöscht und hätte die Limiter des Amps geleert. Die App hat den vorherigen Zustand wiederhergestellt.';

  @override
  String get problemSceneSlotErasedRestoredAction =>
      'Prüfe die Limiter des Amps und speichere dann einen gültigen Stand auf diesen Speicherplatz.';

  @override
  String get problemSceneSlotErasedNotRestoredTitle => 'Leerer Speicherplatz, Limiter evtl. aus';

  @override
  String get problemSceneSlotErasedNotRestoredCause =>
      'Der Speicherplatz war gelöscht, und das Wiederherstellen des vorherigen Zustands ist fehlgeschlagen. Die Limiter des Amps sind eventuell geleert.';

  @override
  String get problemSceneSlotErasedNotRestoredAction =>
      'Schalte den Amp jetzt stumm und prüfe die Limiter, bevor wieder gespielt wird.';

  @override
  String get problemSceneSaveUnconfirmedTitle => 'Speichern der Szene nicht bestätigt';

  @override
  String get problemSceneSaveUnconfirmedCause =>
      'Der Amp hat nicht bestätigt, dass die Szene gespeichert wurde.';

  @override
  String get problemSceneSaveUnconfirmedAction =>
      'Speichere die Szene erneut und prüfe die Speicherplätze im Amp.';

  @override
  String get problemFirFileInvalidTitle => 'FIR-Datei nicht nutzbar';

  @override
  String get problemFirFileInvalidCause =>
      'Die Datei ist kein gültiges FIR-Filter für diesen Amp (falsches Format oder falsche Anzahl Taps).';

  @override
  String get problemFirFileInvalidAction =>
      'Exportiere das Filter erneut mit der erwarteten Anzahl Taps und versuche es noch einmal.';

  @override
  String get problemFirNoReadbackTitle => 'FIR-Filter nicht geprüft';

  @override
  String get problemFirNoReadbackCause =>
      'Das FIR-Filter wurde gesendet, aber das Zurücklesen ist fehlgeschlagen. Ob der Amp es nutzt, ist unklar.';

  @override
  String get problemFirNoReadbackAction =>
      'Sende das Filter erneut. Lass den Kanal stumm, bis es geprüft ist.';

  @override
  String get problemFirReadbackDiffersTitle => 'FIR-Filter weicht am Amp ab';

  @override
  String get problemFirReadbackDiffersCause =>
      'Das vom Amp zurückgelesene FIR-Filter weicht vom gesendeten ab.';

  @override
  String get problemFirReadbackDiffersAction =>
      'Sende das Filter erneut. Weicht es weiter ab, speichere eine Diagnosedatei und schicke sie an den Support.';

  @override
  String get problemFileSdInvalidTitle => 'Preset-Datei nicht lesbar';

  @override
  String get problemFileSdInvalidCause =>
      'Die Datei ist keine Preset-Datei, die diese App lesen kann, oder sie ist beschädigt.';

  @override
  String get problemFileSdInvalidAction =>
      'Prüfe, ob du die richtige Datei gewählt hast, oder exportiere sie erneut.';

  @override
  String get problemFileShowInvalidTitle => 'Show-Datei beschädigt';

  @override
  String get problemFileShowInvalidCause =>
      'Die Show-Datei konnte nicht gelesen werden. Sie ist vielleicht beschädigt oder unvollständig.';

  @override
  String get problemFileShowInvalidAction =>
      'Öffne eine andere Show. Schicke eine Diagnosedatei an den Support, wenn die Show wichtig ist.';

  @override
  String get problemFileShowNewerTitle => 'Show aus neuerer App-Version';

  @override
  String get problemFileShowNewerCause =>
      'Diese Show wurde mit einer neueren Version der App gespeichert. Einige Einstellungen fehlen hier eventuell.';

  @override
  String get problemFileShowNewerAction =>
      'Aktualisiere die App, um die Show vollständig zu öffnen.';

  @override
  String get problemFileIoTitle => 'Datei nicht lesbar oder speicherbar';

  @override
  String get problemFileIoCause =>
      'Das Betriebssystem hat das Lesen oder Schreiben der Datei abgelehnt, zum Beispiel weil der Speicher voll ist oder der Zugriff verweigert wurde.';

  @override
  String get problemFileIoAction =>
      'Prüfe freien Speicherplatz und Zugriffsrechte und versuche es erneut.';

  @override
  String get problemAppUnexpectedTitle => 'Unerwarteter Fehler in der App';

  @override
  String get problemAppUnexpectedCause =>
      'In der App ist etwas schiefgegangen, womit sie nicht gerechnet hat. Die Amps behalten ihre aktuellen Einstellungen.';

  @override
  String get problemAppUnexpectedAction =>
      'Speichere eine Diagnosedatei und schicke sie an den Support. Verhält sich die App seltsam, starte sie neu; die Show wird automatisch gespeichert.';

  @override
  String get problemAppCrashNativeTitle => 'App wurde unerwartet beendet';

  @override
  String get problemAppCrashNativeCause =>
      'Die App wurde beim letzten Mal unerwartet beendet. Die Amps haben ihre Einstellungen behalten.';

  @override
  String get problemAppCrashNativeAction =>
      'Speichere eine Diagnosedatei und schicke sie an den Support.';

  @override
  String get problemAppSettingsResetTitle => 'Einstellungen zurückgesetzt';

  @override
  String get problemAppSettingsResetCause =>
      'Die App-Einstellungen konnten nicht gelesen werden und wurden auf die Standardwerte gesetzt. Deine Shows sind nicht betroffen.';

  @override
  String get problemAppSettingsResetAction =>
      'Prüfe Sprache, Darstellung und die übrigen Einstellungen.';

  @override
  String get problemAppAutosaveRecoveredTitle => 'Show wiederhergestellt';

  @override
  String get problemAppAutosaveRecoveredCause =>
      'Die Show wurde nicht normal geschlossen. Die App hat die zuletzt automatisch gespeicherte Version geöffnet.';

  @override
  String get problemAppAutosaveRecoveredAction => 'Prüfe die letzten Änderungen der Show.';

  @override
  String get problemAppUiPinWrongTitle => 'Falsche PIN';

  @override
  String get problemAppUiPinWrongCause => 'Die PIN zum Entsperren der App war nicht richtig.';

  @override
  String get problemAppUiPinWrongAction => 'Gib die PIN erneut ein.';

  @override
  String get problemGroupMemberFailedTitle => 'Gruppenänderung nicht vollständig';

  @override
  String get problemGroupMemberFailedCause =>
      'Eine Änderung für eine Gruppe hat nicht jeden Amp der Gruppe erreicht. Die unten genannten Amps haben andere Werte.';

  @override
  String get problemGroupMemberFailedAction =>
      'Prüfe die Verbindung dieser Amps und setze den Wert erneut.';

  @override
  String get problemGroupBandConflictTitle => 'Gruppenfilter-Konflikt';

  @override
  String get problemGroupBandConflictCause =>
      'Der Gruppenfilter kann nicht gesetzt werden, weil das nötige Filterband auf einem Kanal schon belegt ist.';

  @override
  String get problemGroupBandConflictAction =>
      'Gib auf diesem Kanal ein Filterband frei oder nimm ihn aus der Gruppe.';

  @override
  String get problemShowAmpMissingTitle => 'Amp der Show fehlt';

  @override
  String get problemShowAmpMissingCause =>
      'Ein in der Show gespeicherter Amp antwortet unter seiner Adresse nicht.';

  @override
  String get problemShowAmpMissingAction =>
      'Prüfe, ob der Amp an ist und dieselbe IP-Adresse hat. Entferne ihn aus der Show, wenn er nicht mehr genutzt wird.';

  @override
  String get problemShowSendPartialTitle => 'Show nicht an alle Amps gesendet';

  @override
  String get problemShowSendPartialCause =>
      'Das Senden der Show hat nicht auf jedem Amp geklappt. Die unten genannten Amps haben noch ihre alten Einstellungen.';

  @override
  String get problemShowSendPartialAction => 'Prüfe diese Amps und sende die Show erneut.';

  @override
  String get problemShowMacDuplicateTitle => 'Amp doppelt in der Show';

  @override
  String get problemShowMacDuplicateCause =>
      'Derselbe Amp (gleiche Hardware-Adresse) steht zweimal in der Show, unter zwei IP-Adressen.';

  @override
  String get problemShowMacDuplicateAction => 'Entferne den alten Eintrag aus der Show.';

  @override
  String get problemReportQueuedTitle => 'Bericht wartet auf Versand';

  @override
  String get problemReportQueuedCause =>
      'Der Problembericht ist gespeichert und wird gesendet, sobald eine Internetverbindung besteht.';

  @override
  String get problemReportQueuedAction => 'Nichts zu tun.';

  @override
  String get problemReportSentTitle => 'Bericht gesendet';

  @override
  String get problemReportSentCause => 'Der Problembericht wurde gesendet. Danke.';

  @override
  String get problemReportSentAction => 'Nichts zu tun.';

  @override
  String get problemReportFailedTitle => 'Bericht konnte nicht gesendet werden';

  @override
  String get problemReportFailedCause => 'Der Problembericht konnte nicht gesendet werden.';

  @override
  String get problemReportFailedAction =>
      'Speichere eine Diagnosedatei und schicke sie per E-Mail an den Support.';

  @override
  String problemsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Probleme',
      one: '1 Problem',
    );
    return '$_temp0';
  }

  @override
  String get problemsTitle => 'Probleme';

  @override
  String get problemsEmpty => 'Keine Probleme';

  @override
  String get problemsFullLog => 'Protokoll öffnen';

  @override
  String problemSince(String time) {
    return 'seit $time';
  }

  @override
  String get problemHelp => 'Hilfe';

  @override
  String get problemDismiss => 'Entfernen';

  @override
  String get problemWhatHappened => 'Was ist passiert';

  @override
  String get problemWhatToDo => 'Was du tun kannst';

  @override
  String get problemDetails => 'Details';

  @override
  String get problemTechnical => 'Für den Support';

  @override
  String get problemCopy => 'Kopieren';

  @override
  String get problemRetry => 'Erneut versuchen';

  @override
  String get problemShowMe => 'Zur Stelle';

  @override
  String get problemAcceptDevice => 'Amp-Wert übernehmen';

  @override
  String get problemSetAgain => 'Erneut senden';

  @override
  String get diagSave => 'Diagnosedatei speichern …';

  @override
  String diagSaved(String path) {
    return 'Diagnosedatei gespeichert: $path';
  }

  @override
  String get diagCopied =>
      'Kein Ordner zum Speichern. Die Diagnose wurde in die Zwischenablage kopiert.';

  @override
  String get factIp => 'IP-Adresse';

  @override
  String get factParameter => 'Einstellung';

  @override
  String get factRequested => 'Gesendet';

  @override
  String get factDeviceValue => 'Amp meldet';

  @override
  String get factRange => 'Erlaubt';

  @override
  String get factAttempts => 'Versuche';

  @override
  String get factFirmware => 'Firmware';

  @override
  String get factFields => 'Felder';

  @override
  String get factSlot => 'Speicherplatz';

  @override
  String get factCount => 'Anzahl';

  @override
  String get factAmps => 'Amps';

  @override
  String get factStatusCode => 'Statuscode';

  @override
  String get factOn => 'an';

  @override
  String get factOff => 'aus';

  @override
  String get eqComputed => 'berechnet, nicht gemessen · 48 kHz';

  @override
  String get eqComputedShort => 'berechnet';

  @override
  String get eqViewPhase => 'Phase';

  @override
  String get eqViewGroupDelay => 'Laufzeit';

  @override
  String get eqBypass => 'Filter überbrücken';

  @override
  String eqRange(int db) {
    return 'Bereich ±$db dB';
  }

  @override
  String get eqZoomReset => 'Zoom zurücksetzen';

  @override
  String get eqHpShort => 'HP';

  @override
  String get eqLpShort => 'LP';

  @override
  String get eqType => 'Typ';

  @override
  String get eqFreq => 'Frequenz';

  @override
  String get eqGain => 'Gain';

  @override
  String get eqQ => 'Q';

  @override
  String get eqNotInModel =>
      'Wirkt bei diesem Typ nicht in der berechneten Kurve (Wirkung im Amp noch nicht geprüft)';

  @override
  String get eqFamilyButterworth => 'Butterworth';

  @override
  String get eqFamilyBessel => 'Bessel';

  @override
  String get eqFamilyLr => 'Linkwitz-Riley';

  @override
  String eqPassName(String family, int slope) {
    return '$family $slope dB/Okt';
  }

  @override
  String eqPassShort(String family, int slope) {
    return '$family $slope';
  }

  @override
  String get eqPeqPeaking => 'Glocke';

  @override
  String get eqPeqLowShelf => 'Low-Shelf';

  @override
  String get eqPeqHighShelf => 'High-Shelf';

  @override
  String get eqPeqAllpass1 => 'Allpass 1. Ordnung';

  @override
  String get eqPeqAllpass2 => 'Allpass 2. Ordnung';

  @override
  String get eqPeqGenericLow => 'Tiefpass (Q)';

  @override
  String get eqPeqGenericHigh => 'Hochpass (Q)';

  @override
  String get eqPeqBwLow => 'Butterworth-Tiefpass';

  @override
  String get eqPeqBwHigh => 'Butterworth-Hochpass';

  @override
  String get eqPeqBesselLow => 'Bessel-Tiefpass';

  @override
  String get eqPeqBesselHigh => 'Bessel-Hochpass';

  @override
  String eqDeviating(String set, String amp) {
    return 'Gesendet $set · Amp hält $amp';
  }

  @override
  String get eqUnknown => 'noch nicht gelesen';

  @override
  String get eqAb => 'A/B';

  @override
  String get eqAbStartTip => 'Zwei Band-Sätze vergleichen: B startet als Kopie von A';

  @override
  String eqAbSwitch(String name) {
    return 'Zu $name wechseln';
  }

  @override
  String eqAbKeep(String name) {
    return '$name behalten';
  }

  @override
  String eqAbHint(String name) {
    return '$name ist im Amp. Umschalten schreibt die Bänder nacheinander und liest sie zurück; das ist nicht klickfrei.';
  }

  @override
  String get eqCopy => 'EQ kopieren';

  @override
  String get eqPaste => 'EQ einfügen';

  @override
  String eqCopied(String source) {
    return 'EQ von $source kopiert';
  }

  @override
  String eqPasteTitle(String source) {
    return 'EQ von $source einfügen?';
  }

  @override
  String eqPasteBody(int count, String target) {
    return '$count Bänder von $target werden geschrieben und zurückgelesen.';
  }

  @override
  String get eqPasteHpLp => 'Weiche einschließen (Hoch- und Tiefpass)';

  @override
  String get eqPasteNothing => 'Die Bänder sind schon gleich.';

  @override
  String get eqPasteConfirm => 'Einfügen';

  @override
  String get eqEditValues => 'Werte eingeben';

  @override
  String eqGraphSemantics(String channel, int count) {
    return 'EQ-Kurve von $channel, berechnet, $count Bänder aktiv';
  }

  @override
  String eqHandleSemantics(String band, String value, String state) {
    return '$band, $value, $state';
  }

  @override
  String get eqResponse => 'Frequenzgang';

  @override
  String get blockNoiseGate => 'Gate';

  @override
  String get blockDynamicEq => 'Dyn. EQ';

  @override
  String get rangesPlaceholder => 'Wertebereiche noch nicht am Amp geprüft.';

  @override
  String get limiterActive => 'an';

  @override
  String get limiterBypassed => 'aus';

  @override
  String get limiterThresholdVrms => 'Schwelle';

  @override
  String get limiterThresholdVp => 'Schwelle';

  @override
  String get limiterAuto => 'Auto';

  @override
  String get limiterAttack => 'Attack';

  @override
  String get limiterRelease => 'Release';

  @override
  String get limiterHold => 'Halten';

  @override
  String get limiterDecay => 'Abfall';

  @override
  String limiterAutoNote(int attack, int release) {
    return 'Auto setzt Attack $attack ms und Release $release × Attack; beide sind gesperrt, solange Auto an ist.';
  }

  @override
  String get limiterPeakOvershoot =>
      'Lässt eventuell bis etwa 2 dB mehr durch als eingestellt (noch nicht am Amp geprüft). Als Hauptschutz den RMS-Limiter nutzen.';

  @override
  String get peakUnverifiedText =>
      'Der Amp kann nicht belegen, dass diese Peak-Schwelle im DSP aktiv ist (nach Szenen-Abruf, Import oder Einschalten). Erneut schreiben oder nach einer Messung bestätigen.';

  @override
  String get peakWriteAgain => 'Erneut schreiben';

  @override
  String get peakMeasured => 'Gemessen, passt';

  @override
  String get limiterReduction => 'Pegelreduktion';

  @override
  String limiterReductionSemantics(String value, String state) {
    return 'Pegelreduktion, $value, $state';
  }

  @override
  String get limiting => 'Limiter greift ein';

  @override
  String get notLimiting => 'greift nicht ein';

  @override
  String limiterReducing(String value) {
    return 'Limiter greift ein · $value';
  }

  @override
  String get noiseGateThreshold => 'Schwelle';

  @override
  String get noiseGateFixed =>
      'Schwelle und Zeiten sind fest im Amp, Schwelle etwa −84 dBFS (noch nicht am Amp geprüft). Bei diesem Amp nicht einstellbar.';

  @override
  String get outputMode => 'Ausgangsmodus';

  @override
  String get outputLoad => 'Nennimpedanz';

  @override
  String get outputModeDone => 'Ausgangsmodus gesetzt und zurückgelesen';

  @override
  String outputModeFailed(String reason) {
    return 'Ausgangsmodus nicht bestätigt: $reason';
  }

  @override
  String deqBand(int n) {
    return 'Band $n';
  }

  @override
  String get deqUnconfirmed =>
      'Noch nicht am Amp geprüft: Der Amp speichert diese Werte, aber ihre Wirkung ist unbekannt. Punkte und Trennfrequenzen werden roh angezeigt.';

  @override
  String get deqPoints => 'Punkte';

  @override
  String get deqCrossovers => 'Trennfrequenzen (nur lesen)';

  @override
  String get deqRelease => 'Release';

  @override
  String get deqKnee => 'Knee';

  @override
  String get deviceSegment => 'Amp';

  @override
  String get rotaryLock => 'Drehgeber-Sperre';

  @override
  String ampField(String amp, String field) {
    return '$amp $field';
  }

  @override
  String get deviceNotControllable =>
      'Der Amp kann gerade nicht geändert werden (offline, gesperrt oder noch beim Verbinden).';

  @override
  String get identifyTitle => 'Identifizieren';

  @override
  String get identifyStart => 'Amp blinken lassen';

  @override
  String get identifyStop => 'Blinken beenden';

  @override
  String get identifyOn => 'blinkt';

  @override
  String identifyOnFor(int seconds) {
    return 'blinkt · aus nach $seconds s';
  }

  @override
  String identifySemantics(String amp, String status) {
    return '$amp identifizieren, $status';
  }

  @override
  String get identifyFailed => 'Der Amp hat Identifizieren nicht bestätigt.';

  @override
  String get deviceInfoTitle => 'Amp-Daten';

  @override
  String get deviceSerial => 'Seriennummer';

  @override
  String get deviceSerialUnset => 'nicht gesetzt';

  @override
  String get deviceRunTime => 'Betriebsstunden';

  @override
  String get deviceMac => 'MAC';

  @override
  String get readAgain => 'Erneut lesen';

  @override
  String get deviceInfoFailed => 'Amp-Daten konnten nicht gelesen werden.';

  @override
  String get evFirLoaded => 'FIR geladen';

  @override
  String get evFirRemoved => 'FIR entfernt';

  @override
  String get evFirFailed => 'FIR-Übertragung fehlgeschlagen';

  @override
  String get firNone => 'Kein FIR (Durchlass)';

  @override
  String get firUnknown => 'Noch nicht gelesen';

  @override
  String firTaps(int taps, String ms) {
    return '$taps Taps · $ms ms bei 48 kHz (angenommen)';
  }

  @override
  String get firBypassedHint => 'Aus: Der geladene FIR wirkt erst, wenn du ihn einschaltest.';

  @override
  String get firLoadFile => 'Datei laden …';

  @override
  String get firRemove => 'Entfernen';

  @override
  String get firReadBack => 'Zurücklesen';

  @override
  String firRestore(String name) {
    return 'Vorherigen laden: $name';
  }

  @override
  String get firReading => 'FIR wird vom Amp gelesen …';

  @override
  String get firLoading => 'FIR wird gesendet und zurückgelesen …';

  @override
  String get firRemoving => 'Wird auf Durchlass zurückgesetzt und zurückgelesen …';

  @override
  String get firMutedDuring => 'Ausgang während der Übertragung stumm';

  @override
  String get firResultRemoved => 'Entfernt und zurückgelesen: Durchlass.';

  @override
  String get firResend => 'Erneut senden';

  @override
  String get firFileHelp =>
      'Text oder CSV: ein Koeffizient pro Zeile oder durch Kommas getrennt, bis 512 Werte.';

  @override
  String firFileError(String file) {
    return '$file kann nicht geladen werden';
  }

  @override
  String firFileDetail(String reason) {
    return 'Details: $reason';
  }

  @override
  String get firExcelHint =>
      'Excel-Dateien kann die App noch nicht lesen. Speichere die Tabelle als CSV (eine Spalte mit Koeffizienten) und lade diese Datei.';

  @override
  String firConfirmTitle(String channel) {
    return 'FIR in $channel laden?';
  }

  @override
  String firConfirmBody(String device, String channel) {
    return '$device · $channel. Der FIR im Amp wird ersetzt; Szenen ändern ihn nicht.';
  }

  @override
  String get firNameInvalid => 'Nur Buchstaben, Ziffern und einfache Zeichen, höchstens 32';

  @override
  String firValues(int count) {
    return '$count Werte';
  }

  @override
  String firPadded(int count) {
    return '$count Werte, mit Nullen auf 512 aufgefüllt';
  }

  @override
  String get firMuteDuring => 'Ausgang während der Übertragung stummschalten';

  @override
  String get firConfirmLoad => 'Laden';

  @override
  String firRemoveTitle(String channel) {
    return 'FIR aus $channel entfernen?';
  }

  @override
  String firRemoveBody(String device, String channel) {
    return '$device · $channel. Der Ausgang wird auf Durchlass zurückgesetzt (kein FIR).';
  }

  @override
  String firRestoreTitle(String channel) {
    return 'Vorherigen FIR in $channel laden?';
  }

  @override
  String get firComputed => 'Berechnet, nicht gemessen';

  @override
  String get firStillBypassed => 'Der FIR ist noch aus. Schalte ihn ein, damit er wirkt.';

  @override
  String get networkTitle => 'Netzwerk';

  @override
  String get networkModeLabel => 'Adressvergabe';

  @override
  String get networkModeDhcp => 'DHCP (automatisch)';

  @override
  String get networkModeStatic => 'Statisch';

  @override
  String networkModeUnknown(int code) {
    return 'Unbekannt ($code)';
  }

  @override
  String get networkIp => 'IP-Adresse';

  @override
  String get networkMask => 'Subnetzmaske';

  @override
  String get networkGateway => 'Gateway';

  @override
  String get networkEdit => 'Netzwerk ändern …';

  @override
  String get networkReadFailed =>
      'Die Netzwerkeinstellung konnte nicht gelesen werden. Zum Ändern braucht die App die aktuelle Einstellung als Weg zurück.';

  @override
  String get networkIpProblemNote =>
      'Der Amp meldet ein IP-Problem: Seine Adresse passt nicht zum Netzwerk.';

  @override
  String networkDialogTitle(String amp) {
    return 'Netzwerk · $amp';
  }

  @override
  String get networkDhcpNote =>
      'Der DHCP-Server im Netzwerk vergibt die Adresse. Ohne DHCP-Server ist der Amp eventuell unter 169.254.x.x erreichbar (noch nicht am Amp geprüft).';

  @override
  String get networkGatewayHint => '0.0.0.0 = kein Gateway';

  @override
  String get networkErrInvalid => 'Keine IPv4-Adresse (vier Zahlen 0–255)';

  @override
  String get networkErrMask => 'Keine verwendbare Subnetzmaske';

  @override
  String get networkErrNetOrBroadcast => 'Netz- oder Broadcastadresse dieses Subnetzes';

  @override
  String get networkErrReserved => 'Diese Adresse kann kein Gerät haben';

  @override
  String get networkErrGatewayOutside => 'Das Gateway liegt außerhalb des Subnetzes';

  @override
  String get networkErrGatewaySelf => 'Das Gateway ist die eigene Adresse des Amps';

  @override
  String networkErrInUse(String amp) {
    return 'Schon vergeben an $amp';
  }

  @override
  String get networkSubnetWarning =>
      'Dieser Computer hat keine Adresse in diesem Subnetz. Die App erreicht den Amp danach eventuell nicht; dann sendet sie die aktuelle Einstellung zurück.';

  @override
  String get networkUnchanged => 'Das ist die aktuelle Einstellung.';

  @override
  String get networkNext => 'Weiter';

  @override
  String get networkBack => 'Zurück';

  @override
  String networkConfirmTitle(String amp) {
    return 'Netzwerk von $amp ändern?';
  }

  @override
  String get networkNow => 'Jetzt';

  @override
  String get networkNew => 'Neu';

  @override
  String get networkUnknown => 'aktuelle Einstellung unbekannt';

  @override
  String get networkConfirmLoss =>
      'Die Verbindung zum Amp ist kurz weg. Danach öffnet die App ihn unter der neuen Adresse.';

  @override
  String get networkConfirmOthers =>
      'Andere Steuersoftware muss den Amp unter der neuen Adresse suchen.';

  @override
  String networkConfirmWayBack(int seconds) {
    return 'Antwortet der Amp dort nicht innerhalb von $seconds s, sendet die App die alte Einstellung zurück.';
  }

  @override
  String get networkConfirmUnconfirmed =>
      'Noch nicht am Amp geprüft: ob er die Einstellung sofort oder erst nach einem Neustart übernimmt.';

  @override
  String get networkNoWayBack =>
      'Die aktuelle Einstellung ist unbekannt, deshalb kann die App nicht automatisch dorthin zurück.';

  @override
  String get networkDhcpLater =>
      'Mit DHCP kann der Amp später eine andere Adresse bekommen; die Suche zeigt ihn dann unter der neuen Adresse.';

  @override
  String get networkApply => 'Netzwerk ändern';

  @override
  String get networkNewAddress => 'seiner neuen Adresse';

  @override
  String networkPhaseWaiting(String address) {
    return 'Gesendet. Warte auf den Amp unter $address …';
  }

  @override
  String get networkPhaseVerifying => 'Gefunden. Lese die Einstellung zurück …';

  @override
  String get networkPhaseReverting =>
      'Unter der neuen Adresse nicht gefunden. Sende die vorherige Einstellung zurück …';

  @override
  String get networkPhaseSearching => 'Suche den Amp …';

  @override
  String get networkAppliedTitle => 'Netzwerk geändert';

  @override
  String networkAppliedBody(String host) {
    return 'Der Amp antwortet unter $host und meldet die neue Einstellung.';
  }

  @override
  String get networkUnverifiedTitle => 'Netzwerk geändert, nicht zurückgelesen';

  @override
  String networkUnverifiedBody(String host) {
    return 'Der Amp antwortet unter $host, aber seine Einstellung konnte nicht zurückgelesen werden oder weicht ab. Prüfe sie auf der Amp-Seite.';
  }

  @override
  String get networkFoundTitle => 'Amp unter neuer Adresse gefunden';

  @override
  String networkFoundBody(String host) {
    return 'Der Amp antwortet unter $host. Öffne ihn, um mit ihm zu arbeiten.';
  }

  @override
  String get networkRevertedTitle => 'Vorherige Einstellung zurückgesendet';

  @override
  String networkRevertedBody(String host) {
    return 'Der Amp hat unter der neuen Adresse nicht geantwortet. Die App hat die vorherige Einstellung zurückgesendet; der Amp antwortet wieder unter $host.';
  }

  @override
  String get networkNotFoundTitle => 'Amp nicht gefunden';

  @override
  String get networkNotFoundBody =>
      'Der Amp antwortet weder unter der neuen noch unter der alten Adresse. Eventuell übernimmt er eine Einstellung erst nach einem Neustart (noch nicht am Amp geprüft). Starte ihn neu und suche dann erneut.';

  @override
  String get networkNotFoundNoWayBack =>
      'Der Amp antwortet nicht unter der neuen Adresse. Eventuell übernimmt er eine Einstellung erst nach einem Neustart (noch nicht am Amp geprüft). Starte ihn neu und suche dann erneut.';

  @override
  String get networkFailedTitle => 'Nichts gesendet';

  @override
  String get networkSearchAgain => 'Erneut suchen';

  @override
  String get networkOpenAmp => 'Amp öffnen';

  @override
  String get discoverySetupNetwork => 'Netzwerk einrichten …';

  @override
  String get evNetworkChanged => 'Netzwerkeinstellung geändert';

  @override
  String get evNetworkReverted => 'Vorherige Netzwerkeinstellung zurückgesendet';

  @override
  String get evNetworkNotFound => 'Amp nach Netzwerkänderung nicht gefunden';

  @override
  String get evHostMoved => 'Amp unter anderer Adresse';

  @override
  String groupTagSemantics(String name) {
    return 'Gruppe $name';
  }

  @override
  String get memberConfirmed => 'bestätigt';

  @override
  String get memberSending => 'wird gesendet';

  @override
  String memberDeviatingValues(String set, String device) {
    return 'weicht ab · gesendet $set / Amp $device dB';
  }

  @override
  String get memberDeviating => 'weicht ab';

  @override
  String get memberFailed => 'nicht erreicht';

  @override
  String get memberOffline => 'offline · nichts gesendet';

  @override
  String get memberClamped => 'am Bereichsende';

  @override
  String get groupNewTitle => 'Neue Gruppe';

  @override
  String get groupNameLabel => 'Name';

  @override
  String get groupCreate => 'Anlegen';

  @override
  String get groupMoveTitle => 'Kanäle in diese Gruppe verschieben?';

  @override
  String groupMoveBody(String list) {
    return 'Ein Kanal kann nur in einer Gruppe sein. Diese Kanäle verlassen ihre Gruppe: $list.';
  }

  @override
  String get groupMove => 'Verschieben';

  @override
  String groupDefaultName(int n) {
    return 'Gruppe $n';
  }

  @override
  String get groupsEmptyTitle => 'Noch keine Gruppen';

  @override
  String get groupsEmptyBody =>
      'Gruppen bewegen mehrere Kanäle gemeinsam, auch über mehrere Amps. Wähle Kanäle in der Übersicht oder nimm einen Vorschlag unten.';

  @override
  String groupMembersOnAmps(int count, int amps) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Kanäle',
      one: '1 Kanal',
      zero: 'keine Kanäle',
    );
    String _temp1 = intl.Intl.pluralLogic(
      amps,
      locale: localeName,
      other: '$amps Amps',
      one: '1 Amp',
      zero: 'keinem Amp',
    );
    return '$_temp0 auf $_temp1';
  }

  @override
  String get groupsSelectOnOverview => 'Kanäle in der Übersicht wählen';

  @override
  String get groupNewEmpty => 'Neue leere Gruppe';

  @override
  String get groupsSuggested => 'Vorschläge aus den Kanalnamen';

  @override
  String get groupDelete => 'Gruppe löschen';

  @override
  String groupDeleteTitle(String name) {
    return 'Gruppe „$name“ löschen?';
  }

  @override
  String groupDeleteBody(String names) {
    return '$names behalten ihre aktuellen Werte auf dem Amp, auch Pegel und die Bänder des Gruppen-EQ. Nur die gemeinsame Steuerung fällt weg.';
  }

  @override
  String get groupLevel => 'Gruppenpegel';

  @override
  String groupLevelSemantics(String name) {
    return '$name Gruppenpegel, relativ';
  }

  @override
  String groupMuteSemantics(String name) {
    return '$name Gruppe stumm';
  }

  @override
  String groupFaderSemantics(String name) {
    return '$name Gruppenfader, relativ';
  }

  @override
  String groupClamped(String list) {
    return 'Am Ende des Pegelbereichs, Abstand nicht gehalten: $list';
  }

  @override
  String get groupMuteMixed => 'teilweise stumm';

  @override
  String groupRetryAll(int count) {
    return 'Alle wiederholen ($count)';
  }

  @override
  String get groupRetry => 'Wiederholen';

  @override
  String get groupNoMembers =>
      'Noch keine Kanäle. „Kanäle hinzufügen …“ wählt sie in der Übersicht.';

  @override
  String get groupNoMembersShort => 'Noch keine Kanäle.';

  @override
  String groupMemberRemove(String name) {
    return '$name aus der Gruppe entfernen';
  }

  @override
  String get groupAddChannels => 'Kanäle hinzufügen …';

  @override
  String get groupEq => 'Gruppen-EQ';

  @override
  String get groupEqReserve => 'Bänder wählen';

  @override
  String groupConflictInUse(String name, int slot, String value) {
    return '$name: Band $slot ist belegt ($value).';
  }

  @override
  String groupConflictOtherGroup(String name, int slot, String group) {
    return '$name: Band $slot gehört zur Gruppe „$group“.';
  }

  @override
  String get groupTakeOver => 'Übernehmen';

  @override
  String get groupTakeOverTitle => 'Band für die Gruppe übernehmen?';

  @override
  String groupTakeOverBody(String name, int slot, String value, String group) {
    return 'Band $slot von $name ist jetzt: $value. Die Gruppe „$group“ schreibt dort ihren eigenen Wert; der alte Wert wird überschrieben.';
  }

  @override
  String get groupLeaveOut => 'Aus Gruppen-EQ herausnehmen';

  @override
  String get groupTakeBackIn => 'Wieder aufnehmen';

  @override
  String get groupChooseTitle => 'Bänder für den Gruppen-EQ';

  @override
  String groupChooseBody(int count) {
    return 'Wähle 1 bis $count Bänder. Belegte Bänder bleiben auf diesen Kanälen unberührt, bis du sie übernimmst.';
  }

  @override
  String get groupSlotFree => 'auf allen Kanälen frei';

  @override
  String groupSlotUsed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'auf $count Kanälen belegt',
      one: 'auf 1 Kanal belegt',
    );
    return '$_temp0';
  }

  @override
  String get groupChooseApply => 'Diese Bänder nutzen';

  @override
  String groupTagCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Gruppe · $count Kanäle',
      one: 'Gruppe · 1 Kanal',
    );
    return '$_temp0';
  }

  @override
  String get groupOpen => 'Gruppe öffnen';

  @override
  String groupOffsetRelative(String value) {
    return '$value dB relativ';
  }

  @override
  String get selectDone => 'Fertig';

  @override
  String get selectChannels => 'Auswählen';

  @override
  String channelsSelected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Kanäle ausgewählt',
      one: '1 Kanal ausgewählt',
      zero: 'Keine Kanäle ausgewählt',
    );
    return '$_temp0';
  }

  @override
  String get groupFromSelection => 'Gruppe aus Auswahl';

  @override
  String get addToGroup => 'Zu Gruppe hinzufügen';

  @override
  String get colGroup => 'Gruppe';

  @override
  String selectChannelSemantics(String name) {
    return '$name auswählen';
  }

  @override
  String get hintBuildGroups =>
      'Bilde Gruppen: Wähle Kanäle in der Übersicht, dann „Gruppe aus Auswahl“.';

  @override
  String get groupSuggestionFill => 'Hinzufügen';

  @override
  String get templateTopSub => 'Top/Sub';

  @override
  String get templateMonitor => 'Monitor';

  @override
  String get templateGroupSubs => 'Subs';

  @override
  String get templateGroupTops => 'Tops';

  @override
  String get templateGroupWedges => 'Monitore';

  @override
  String get templateGroupSidefills => 'Sidefills';

  @override
  String get livePrevPage => 'Vorherige Gruppen';

  @override
  String get liveNextPage => 'Weitere Gruppen';

  @override
  String livePage(int page, int pages) {
    return '$page / $pages';
  }

  @override
  String get liveNoAmps => 'Noch keine Amps in dieser Show';

  @override
  String liveAllAmpsOk(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Alle $count Amps ok',
      one: 'Amp ok',
    );
    return '$_temp0';
  }

  @override
  String liveUngrouped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Kanäle ohne Gruppe',
      one: '1 Kanal ohne Gruppe',
    );
    return '$_temp0';
  }

  @override
  String get liveCreateGroup => 'Anzeigen';

  @override
  String get liveEmptyTitle => 'Die Live-Seite entsteht aus deinen Gruppen';

  @override
  String get liveEmptyBody =>
      'Fasse Kanäle zu Gruppen zusammen, zum Beispiel alle Subs. Jede Gruppe bekommt hier einen Fader.';

  @override
  String get liveNoChannels => 'Noch keine Kanäle';

  @override
  String liveColumnSemantics(String name) {
    return 'Gruppe $name';
  }

  @override
  String liveFailed(int count) {
    return '$count nicht bestätigt';
  }

  @override
  String liveDeviating(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count weichen ab',
      one: '1 weicht ab',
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
      other: 'Bänder $list dieses Kanals gehören zur Gruppe $group.',
      one: 'Band $list dieses Kanals gehört zur Gruppe $group.',
    );
    return '$_temp0 Eine Änderung dort gilt für die ganze Gruppe.';
  }

  @override
  String get eqGroupOpen => 'Gruppe öffnen';

  @override
  String eqGroupAskTitle(int slot, String group) {
    return 'Band $slot gehört zur Gruppe $group';
  }

  @override
  String eqGroupAskBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Für alle $count Kanäle der Gruppe ändern oder diesen Kanal aus dem Gruppen-EQ herausnehmen und nur hier ändern?',
      one: 'Für die Gruppe ändern (1 Kanal) oder diesen Kanal aus dem Gruppen-EQ herausnehmen und nur hier ändern?',
    );
    return '$_temp0';
  }

  @override
  String get eqGroupAskGroup => 'Ganze Gruppe';

  @override
  String get eqGroupAskDetach => 'Nur dieser Kanal';

  @override
  String eqGroupExcluded(String group) {
    return 'Dieser Kanal ist aus dem EQ der Gruppe $group herausgenommen.';
  }

  @override
  String eqGroupAskBulkTitle(String group) {
    return 'Bänder dieses Kanals gehören zur Gruppe $group';
  }

  @override
  String get eqGroupAskBulkBody =>
      'Einfügen und A/B ändern alle Bänder. Diesen Kanal zuerst aus dem Gruppen-EQ herausnehmen und nur hier ändern?';

  @override
  String get scenesIntro =>
      'Eine Szene speichert Pegel, Filter, Limiter und Gruppen aller Amps, in der Show und auf einem Speicherplatz in jedem Amp. FIR-Filter ändert sie nicht. Szenen aus anderer Software bleiben unangetastet.';

  @override
  String get scenesStore => 'Aktuellen Stand als neue Szene speichern';

  @override
  String get scenesEmptyTitle => 'Noch keine Szenen';

  @override
  String get scenesEmptyBody =>
      'Stelle die Amps ein und speichere den Stand als Szene. Später rufst du ihn mit einem Schritt ab.';

  @override
  String sceneDefaultName(int number) {
    return 'Szene $number';
  }

  @override
  String get sceneStoreTitle => 'Szene speichern';

  @override
  String get sceneNameLabel => 'Name';

  @override
  String sceneStoreWhere(int slot, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Amps',
      one: '1 Amp',
    );
    return 'Wird in der Show und auf Speicherplatz $slot in $_temp0 gespeichert.';
  }

  @override
  String get sceneStoreShowOnly =>
      'Kein Amp verbunden: Die Szene wird nur in der Show gespeichert.';

  @override
  String get sceneOverwrites =>
      'Damit werden Szenen überschrieben, die mit anderer Software gespeichert wurden:';

  @override
  String sceneOverwriteItem(String amp, String name) {
    return '$amp: „$name“';
  }

  @override
  String get scenePowerWarning => 'Amps während des Speicherns nicht ausschalten.';

  @override
  String get sceneSave => 'Speichern';

  @override
  String sceneUpdateTitle(String name) {
    return '„$name“ mit dem jetzigen Stand überschreiben?';
  }

  @override
  String get sceneUpdateBody =>
      'Die Szene übernimmt den jetzigen Stand, in der Show und auf ihrem Speicherplatz in jedem verbundenen Amp.';

  @override
  String get sceneUpdate => 'Aktualisieren';

  @override
  String get sceneRename => 'Umbenennen';

  @override
  String get sceneRenameTitle => 'Szene umbenennen';

  @override
  String get sceneDelete => 'Löschen';

  @override
  String sceneDeleteTitle(String name) {
    return '„$name“ löschen?';
  }

  @override
  String get sceneDeleteBody =>
      'Die Szene wird aus der Show entfernt. Die Amps behalten ihren Speicherplatz, wie er ist (einzelne Speicherplätze lassen sich am Amp nicht löschen); die nächste neue Szene nutzt den Speicherplatz.';

  @override
  String get sceneMore => 'Mehr zu dieser Szene';

  @override
  String get sceneRecall => 'Abrufen …';

  @override
  String get sceneActive => 'aktiv';

  @override
  String sceneRecallTitle(String name) {
    return 'Szene „$name“ abrufen?';
  }

  @override
  String get sceneGroupMuted => 'stumm';

  @override
  String get sceneGroupUnmuted => 'nicht stumm';

  @override
  String get sceneGroupEq => 'Gruppen-EQ anders';

  @override
  String get sceneSignalNote =>
      'Signal läuft gerade. Ob der Abruf kurz unterbricht, ist noch nicht am Amp geprüft.';

  @override
  String get sceneRecallNoAmp => 'Kein verbundener Amp: Jetzt kann nichts abgerufen werden.';

  @override
  String get sceneBusySaving => 'Szene wird gespeichert … Amps nicht ausschalten.';

  @override
  String get sceneBusyRecalling => 'Szene wird abgerufen … die Amps sind solange gesperrt.';

  @override
  String get sceneBusyRestoring => 'Vorheriger Stand wird wiederhergestellt …';

  @override
  String sceneResultStored(String name, int slot, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Amps',
      one: '1 Amp',
      zero: 'keinem Amp',
    );
    return '„$name“ auf Speicherplatz $slot in $_temp0 gespeichert';
  }

  @override
  String sceneResultShowOnly(String name) {
    return '„$name“ in der Show gespeichert (kein Amp verbunden)';
  }

  @override
  String sceneResultNoSlot(String name) {
    return 'Alle Speicherplätze sind von Szenen dieser Show belegt: „$name“ ist nur in der Show gespeichert.';
  }

  @override
  String sceneResultRestored(String name) {
    return 'Stand vor „$name“ wiederhergestellt';
  }

  @override
  String sceneResultFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Amps',
      one: '1 Amp',
    );
    return '$_temp0 nicht erledigt';
  }

  @override
  String sceneAmpRemaining(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Werte weichen ab',
      one: '1 Wert weicht ab',
    );
    return '$_temp0';
  }

  @override
  String get sceneAmpFailed => 'fehlgeschlagen';

  @override
  String scenePeaks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Ausgängen',
      one: '1 Ausgang',
    );
    return 'Die Amps haben die Peak-Limiter von $_temp0 selbst geschrieben: nicht geprüft.';
  }

  @override
  String get sceneRewritePeaks => 'Peak-Limiter neu schreiben';

  @override
  String get sceneRestorePrevious => 'Zurück zum vorherigen Stand';

  @override
  String get evModeOffline => 'Offline-Modus: nichts wird gesendet';

  @override
  String get evShowSaved => 'Show-Datei gespeichert';

  @override
  String get evShowSent => 'Vorbereitete Show gesendet';

  @override
  String get evShowTaken => 'Show hat den Stand des Amps übernommen';

  @override
  String get evSceneStored => 'Szene gespeichert';

  @override
  String get evSceneRecalled => 'Szene abgerufen';

  @override
  String get offlineConnect => 'Mit Amps verbinden …';

  @override
  String get connectionOffline => 'Offline';

  @override
  String get menuWorkOffline => 'Offline arbeiten';

  @override
  String get menuSaveShowFile => 'Show-Datei speichern …';

  @override
  String get menuOpenShowFile => 'Show-Datei öffnen …';

  @override
  String showFileSaved(String where) {
    return 'Show-Datei gespeichert: $where';
  }

  @override
  String get showFileInvalid => 'Diese Datei ist keine Show-Datei, die die App lesen kann.';

  @override
  String get showFileNewer => 'Diese Show-Datei stammt von einer neueren Version der App.';

  @override
  String syncBanner(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Amps haben',
      one: '1 Amp hat',
    );
    return '$_temp0 andere Werte als die Show. Es wurde nichts gesendet.';
  }

  @override
  String get syncReview => 'Ansehen …';

  @override
  String get syncTitle => 'Show und Amps unterscheiden sich';

  @override
  String get syncIntro => 'Welcher Stand gilt? Gesendet wurde noch nichts.';

  @override
  String get syncSend => 'An Amp senden';

  @override
  String get syncTake => 'Vom Amp übernehmen';

  @override
  String get syncSending => 'Wird gesendet …';

  @override
  String get syncAllDone => 'Alle Amps haben den Stand der Show.';

  @override
  String get sceneStoreOffline =>
      'Offline: Die Szene wird nur in der Show gespeichert. In die Speicherplätze der Amps kommt sie, wenn sie verbunden aktualisiert oder abgerufen wird.';

  @override
  String get evSceneNamesCleared => 'Alle Namen der Speicherplätze gelöscht';

  @override
  String get evPresetImported => 'Preset-Datei importiert';

  @override
  String get evPresetExported => 'Preset-Datei exportiert';

  @override
  String get toolsSlots => 'Speicherplätze im Amp …';

  @override
  String get toolsExport => '.sd exportieren …';

  @override
  String get toolsImport => '.sd importieren …';

  @override
  String get toolsOffline => 'Offline nicht verfügbar: an Amps wird nichts gesendet.';

  @override
  String get slotsReading => 'Speicherplätze werden gelesen …';

  @override
  String get slotsReadFailed => 'Die Speicherplatz-Liste konnte nicht gelesen werden.';

  @override
  String get slotEmpty => 'leer';

  @override
  String slotShowTag(String name) {
    return 'Show-Szene: $name';
  }

  @override
  String get slotRecall => 'Abrufen';

  @override
  String get slotSave => 'Hier speichern …';

  @override
  String get slotClearAll => 'Alle Namen löschen …';

  @override
  String slotRecallTitle(int slot, String name) {
    return 'Speicherplatz $slot „$name“ abrufen?';
  }

  @override
  String get slotClearConfirm => 'Alle Namen löschen';

  @override
  String get slotBusyRecall => 'Wird abgerufen … Amp gesperrt';

  @override
  String get slotBusyClear => 'Namen werden gelöscht …';

  @override
  String slotResultRecalled(int slot) {
    return 'Speicherplatz $slot abgerufen und geprüft.';
  }

  @override
  String slotResultErased(int slot) {
    return 'Speicherplatz $slot war leer: der vorherige Stand wurde wiederhergestellt.';
  }

  @override
  String slotResultFailed(String reason) {
    return 'Nicht erledigt: $reason';
  }

  @override
  String get exportConfirm => 'Exportieren';

  @override
  String get exportBusy => 'Amp wird gelesen …';

  @override
  String exportDone(String where) {
    return 'Preset-Datei gespeichert: $where';
  }

  @override
  String importInvalid(String file) {
    return '$file ist keine Preset-Datei in bekannter Form. Es wurde nichts gesendet.';
  }

  @override
  String importClassDiffers(int file, int amp) {
    return 'Klasse $file in der Datei, dieser Amp ist Klasse $amp: Limiter-Spannungen würden nicht passen.';
  }

  @override
  String get importConfirm => 'Importieren';

  @override
  String get importBusy => 'Wird importiert … Amp gesperrt';

  @override
  String importDiffers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Werte weichen',
      one: '1 Wert weicht',
    );
    return '$_temp0 nach dem Import ab.';
  }

  @override
  String get importFirFailed => 'Die FIR-Filter wurden nicht korrekt geladen.';

  @override
  String importFailed(String reason) {
    return 'Import fehlgeschlagen: $reason';
  }

  @override
  String get channelCopy => 'Kanal kopieren';

  @override
  String get channelCopyTip =>
      'Weiche, PEQ, Pegel, Delay, Polarität, Gate und Limiter dieses Kanals kopieren';

  @override
  String channelCopied(String source) {
    return 'Einstellungen von $source kopiert';
  }

  @override
  String get channelCopyUnknown =>
      'Noch nicht alle Werte dieses Kanals gelesen. Gleich noch einmal versuchen.';

  @override
  String get channelPaste => 'Einfügen';

  @override
  String channelPasteTip(String source) {
    return 'Einstellungen von $source einfügen';
  }

  @override
  String channelPasteTitle(String source) {
    return 'Einstellungen von $source einfügen?';
  }

  @override
  String get channelPasteWhat => 'Was';

  @override
  String get channelPasteWhere => 'Wohin';

  @override
  String get channelPasteSectionEq => 'Weiche und PEQ (alle 10 Filter)';

  @override
  String get channelPasteSectionLevel => 'Pegel';

  @override
  String get channelPasteSectionDelay => 'Delay';

  @override
  String get channelPasteSectionPolarity => 'Polarität';

  @override
  String get channelPasteSectionNoiseGate => 'Gate';

  @override
  String get channelPasteSectionLimiters => 'Limiter RMS und Peak';

  @override
  String get channelPastePreview => 'Änderungen';

  @override
  String get channelPasteNothing => 'Nichts zu ändern: die gewählten Teile sind schon gleich.';

  @override
  String get channelPasteNoTarget => 'Mindestens einen Kanal wählen.';

  @override
  String channelPasteCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Werte',
      one: '1 Wert',
    );
    return '$_temp0';
  }

  @override
  String channelPasteBands(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Filter',
      one: '1 Filter',
    );
    return '$_temp0';
  }

  @override
  String channelPasteGroupBands(String channel) {
    return 'Bänder, die eine Gruppe auf $channel schreibt, bleiben, wie sie sind.';
  }

  @override
  String channelPasteNotOnPlatform(String channel) {
    return '$channel: dieser Amp hat keine Gate-Schwelle bzw. kein RMS-Auto; diese Werte entfallen.';
  }

  @override
  String get channelPasteHint =>
      'Rückgängig geht danach in einem Schritt. Stumm, Namen und Matrix werden nie eingefügt.';

  @override
  String channelPasteConfirm(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'In $count Kanäle einfügen',
      one: 'In 1 Kanal einfügen',
    );
    return '$_temp0';
  }

  @override
  String channelPasteDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'In $count Kanäle eingefügt',
      one: 'In 1 Kanal eingefügt',
    );
    return '$_temp0';
  }

  @override
  String channelPasteFailed(String channels) {
    return 'Einfügen auf $channels nicht bestätigt. Details am Kanal.';
  }

  @override
  String channelPasteFromTo(String from, String to) {
    return '$from → $to';
  }

  @override
  String get eqCompare => 'Vergleichen';

  @override
  String get eqCompareTip =>
      'Kurve eines anderen Ausgangs zeigen, z. B. den Sub unter dem Top, und ihre Summe';

  @override
  String get eqCompareNone => 'Kein Vergleich';

  @override
  String get eqCompareSum => 'Summe';

  @override
  String eqCompareLegend(String channel) {
    return '– – $channel (berechnet)';
  }

  @override
  String classMaxValue(String rms, String peak) {
    return '$rms Vrms · $peak Vp';
  }

  @override
  String get classRated => 'Laut Datenblatt';

  @override
  String get classRatedInvalid => 'Eine Spannung zwischen 10 und 400 V eingeben.';

  @override
  String get classMatches => 'Passt zur Klasse, mit der der Amp rechnet.';

  @override
  String classMismatch(String max, String rated, String set, String real) {
    return 'Die Klasse im Amp-Namen passt nicht zur Nennspannung ($max V statt $rated V). Jeder Limiter wirkt dann bei einer anderen Spannung als eingestellt: $set V eingestellt ≈ $real V real (Schätzung). Amp-Namen korrigieren lassen und die Limiter mit einem Messgerät nachmessen.';
  }

  @override
  String get classNoMax => 'Der Amp meldet kein Limiter-Maximum.';

  @override
  String get bridgeOff => 'aus (Stereo)';

  @override
  String limiterClassMax(String rms, String peak) {
    return 'Amp-Maximum $rms Vrms · $peak Vp, höhere Schwellen nimmt der Amp nicht an. So meldet er es selbst, noch nicht am Amp geprüft.';
  }

  @override
  String get limiterClassMaxUnknown =>
      'Der Amp meldet für diesen Ausgang kein brauchbares Maximum; Schwellen werden nur gegen die Bereiche der App geprüft.';

  @override
  String limiterRealEstimate(String rms, String peak) {
    return 'Klasse passt nicht zur Nennspannung: real ≈ $rms Vrms · $peak Vp (Schätzung, nachmessen).';
  }

  @override
  String limiterBridged(int a, int b, String rms) {
    return 'Aus $a+$b gebrückt: am Lautsprecher liegt bis zur doppelten Kanalspannung an, ≈ $rms Vrms (berechnet).';
  }

  @override
  String get evSpeakerPresetApplied => 'Lautsprecher-Preset angewendet';

  @override
  String get evSpeakerPresetUnlocked => 'Lautsprecher-Preset entsperrt';

  @override
  String get evSpeakerPresetLocked => 'Lautsprecher-Preset gesperrt';

  @override
  String get presetLockedShort => 'durch Lautsprecher-Preset gesperrt';

  @override
  String presetBlockLocked(String name) {
    return 'Gesperrt durch Lautsprecher-Preset „$name“. Zum Ändern oben in der Preset-Leiste entsperren.';
  }

  @override
  String presetEqLocked(String name) {
    return 'Die Bänder des Lautsprecher-Presets „$name“ sind gesperrt.';
  }

  @override
  String presetFirLocked(String name) {
    return 'Das FIR gehört zum Lautsprecher-Preset „$name“ und ist gesperrt.';
  }

  @override
  String presetLimiterLocked(String name) {
    return 'Die Limiter gehören zum Lautsprecher-Preset „$name“ und sind gesperrt.';
  }

  @override
  String get presetBarTitle => 'Lautsprecher-Preset';

  @override
  String get presetNone => 'keins';

  @override
  String get presetStateLocked => 'gesperrt';

  @override
  String get presetStateUnlocked => 'entsperrt';

  @override
  String presetDiffers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Werte weichen vom Preset ab',
      one: '1 Wert weicht vom Preset ab',
    );
    return '$_temp0';
  }

  @override
  String get presetReapply => 'Erneut anwenden';

  @override
  String get presetLoad => 'Preset laden …';

  @override
  String get presetSave => 'Als Preset speichern …';

  @override
  String get presetUnlock => 'Entsperren';

  @override
  String get presetLock => 'Sperren';

  @override
  String get presetDetach => 'Lösen';

  @override
  String get presetDetachTip => 'Entfernt das Preset von diesem Ausgang. Die Werte bleiben im Amp.';

  @override
  String presetLibraryTitle(String channel) {
    return 'Lautsprecher-Preset in $channel laden';
  }

  @override
  String get presetLibraryEmpty =>
      'Noch keine Presets. Richte einen Ausgang ein und speichere ihn mit „Als Preset speichern …“.';

  @override
  String presetSumCrossover(String hp, String lp) {
    return 'HP $hp · LP $lp';
  }

  @override
  String presetSumPeq(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'PEQ: $count Bänder an',
      one: 'PEQ: 1 Band an',
    );
    return '$_temp0';
  }

  @override
  String get presetSumNoPeq => 'PEQ nicht enthalten';

  @override
  String presetSumFir(String name) {
    return 'FIR: $name';
  }

  @override
  String get presetSumNoFir => 'FIR nicht enthalten';

  @override
  String presetSumLimiter(String rms, String peak) {
    return 'Limiter $rms Vrms / $peak Vp';
  }

  @override
  String get presetApply => 'Anwenden und sperren';

  @override
  String get presetApplyNote =>
      'Sendet die Werte, prüft sie danach und sperrt sie auf diesem Ausgang. Limiter-Schwellen sind Volt am Ausgang des Amps.';

  @override
  String get presetDelete => 'Löschen';

  @override
  String presetDeleteConfirm(String name) {
    return '„$name“ aus der Bibliothek löschen? Shows, die es nutzen, behalten ihre eigene Kopie.';
  }

  @override
  String presetSaveTitle(String channel) {
    return '$channel als Lautsprecher-Preset speichern';
  }

  @override
  String get presetName => 'Name';

  @override
  String get presetWithPeq => 'PEQ-Bänder mitnehmen';

  @override
  String get presetWithPeqHint =>
      'Aus: Das Preset enthält Weiche und Limiter, der PEQ bleibt frei für die Raumanpassung.';

  @override
  String get presetWithFir => 'FIR mitnehmen';

  @override
  String get presetSaveUnknown =>
      'Noch nicht alle Werte dieses Ausgangs bekannt. Bitte erst vom Amp lesen.';

  @override
  String presetSaved(String name) {
    return '„$name“ in der Bibliothek gespeichert';
  }

  @override
  String presetApplied(String name) {
    return '„$name“ angewendet und bestätigt';
  }

  @override
  String presetApplyFailed(String name) {
    return '„$name“ nicht vollständig bestätigt. Werte prüfen und erneut anwenden.';
  }

  @override
  String get presetNeedsShow =>
      'Lautsprecher-Presets brauchen eine offene Show und einen verbundenen Amp.';

  @override
  String presetPasteLocked(String where) {
    return '$where: durch Lautsprecher-Preset gesperrte Teile werden übersprungen';
  }

  @override
  String get badgeDemo => 'DEMO';

  @override
  String get badgeOffline => 'OFFLINE';

  @override
  String get offlineBarTitle => 'Offline';

  @override
  String get offlineBarText =>
      'Es wird nichts gesendet. Änderungen gehen nur in die Show. Die Amps spielen weiter wie bisher.';

  @override
  String get offlineBarShort => 'Es wird nichts gesendet.';

  @override
  String statusBarAmps(int total, int inSync) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$total Amps',
      one: '1 Amp',
    );
    return '$_temp0 · $inSync bestätigt';
  }

  @override
  String statusBarOfflineAmps(int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$total Amps in der Show',
      one: '1 Amp in der Show',
    );
    return '$_temp0 · nicht verbunden';
  }

  @override
  String get statusBarOfflineMode => 'Offline-Modus: nichts wird gesendet';

  @override
  String get problemsNoneShort => 'Keine Probleme';

  @override
  String confirmedAt(String time) {
    return 'Am Amp bestätigt · $time';
  }

  @override
  String get confirmedPlain => 'Am Amp bestätigt';

  @override
  String get confirmSending => 'Wird gesendet …';

  @override
  String get confirmDeviating => 'Werte weichen vom Amp ab';

  @override
  String get confirmShowOnly => 'Nur in der Show';

  @override
  String sidebarGroupCount(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Kanäle',
      one: '1 Kanal',
    );
    return '$name, $_temp0';
  }

  @override
  String overviewSubtitle(int amps, int channels) {
    String _temp0 = intl.Intl.pluralLogic(
      amps,
      locale: localeName,
      other: '$amps Amps',
      one: '1 Amp',
    );
    String _temp1 = intl.Intl.pluralLogic(
      channels,
      locale: localeName,
      other: '$channels Kanäle',
      one: '1 Kanal',
    );
    return '$_temp0 · $_temp1';
  }

  @override
  String get evUiOperate => 'Bediensperre: Betrieb (nur Pegel, Stumm, Szenen abrufen)';

  @override
  String get evMuteAllJoined => 'Beim Wiederverbinden stumm geschaltet (Alle stumm ist aktiv)';

  @override
  String muteAllHintTitle(int outputs, int amps) {
    String _temp0 = intl.Intl.pluralLogic(
      outputs,
      locale: localeName,
      other: '$outputs Ausgänge',
      one: '1 Ausgang',
    );
    String _temp1 = intl.Intl.pluralLogic(
      amps,
      locale: localeName,
      other: '$amps Amps',
      one: '1 Amp',
    );
    return 'Alle $_temp0 in $_temp1 stummschalten';
  }

  @override
  String get muteAllHintHold => '1 s halten, bis der Balken voll ist. Loslassen bricht ab.';

  @override
  String get muteAllHintMemory => 'Die App merkt sich, welche Ausgänge vorher schon stumm waren.';

  @override
  String muteAllHintOffline(int count, String names) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$names sind offline und können nicht stumm geschaltet werden.',
      one: '$names ist offline und kann nicht stumm geschaltet werden.',
    );
    return '$_temp0';
  }

  @override
  String get muteAllHintReturn =>
      'Kommt ein Amp zurück, solange alles stumm ist, wird er sofort stumm geschaltet.';

  @override
  String get muteAllDialogTitle => 'Alle Ausgänge stummschalten?';

  @override
  String get muteBarTitle => 'Alle Ausgänge stumm';

  @override
  String muteBarSince(String time) {
    return 'seit $time';
  }

  @override
  String muteBarConfirmed(int ok, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$total erreichbaren Amps',
      one: '1 erreichbaren Amp',
    );
    return '$ok von $_temp0 bestätigt';
  }

  @override
  String muteBarLoud(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Ausgänge wieder laut',
      one: '1 Ausgang wieder laut',
    );
    return '$_temp0';
  }

  @override
  String muteBarOffline(String names) {
    return '$names offline';
  }

  @override
  String get muteBarUnknown => 'vorheriger Stand nicht bekannt';

  @override
  String get muteBarPartialTitle => 'Nicht alle Amps stumm';

  @override
  String muteBarPartial(int count, String names) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$names haben nicht bestätigt und spielen eventuell noch',
      one: '$names hat nicht bestätigt und spielt eventuell noch',
    );
    return '$_temp0';
  }

  @override
  String get muteBarRetry => 'Erneut versuchen';

  @override
  String restorePreviewTitle(String time) {
    return 'Wiederherstellen: zurück zum Stand von $time';
  }

  @override
  String restorePreviewLoud(int outputs, int amps) {
    String _temp0 = intl.Intl.pluralLogic(
      outputs,
      locale: localeName,
      other: '$outputs Ausgänge',
      one: '1 Ausgang',
    );
    String _temp1 = intl.Intl.pluralLogic(
      amps,
      locale: localeName,
      other: '$amps Amps',
      one: '1 Amp',
    );
    return 'Werden wieder laut: $_temp0 in $_temp1.';
  }

  @override
  String restorePreviewStay(String list) {
    return 'Bleiben stumm, weil sie vorher schon stumm waren: $list.';
  }

  @override
  String get restorePreviewKept => 'Pegel und alle anderen Werte wurden nicht verändert.';

  @override
  String unmuteAllPreviewTitle(int outputs, int amps) {
    String _temp0 = intl.Intl.pluralLogic(
      outputs,
      locale: localeName,
      other: '$outputs Ausgänge',
      one: '1 Ausgang',
    );
    String _temp1 = intl.Intl.pluralLogic(
      amps,
      locale: localeName,
      other: '$amps Amps',
      one: '1 Amp',
    );
    return 'Alle wieder laut: $_temp0 in $_temp1';
  }

  @override
  String get unmuteAllPreviewWarn =>
      'Auch Ausgänge, die absichtlich stumm waren, werden laut. Einzelne Ausgänge schaltest du mit M wieder laut.';

  @override
  String get levelEdit => 'Bearbeiten';

  @override
  String get levelOperate => 'Betrieb';

  @override
  String get levelLocked => 'Gesperrt';

  @override
  String get levelOperateBar =>
      'Nur Pegel, Stumm und Szenen abrufen. Alles andere ist nur zum Ansehen.';

  @override
  String get levelOperateShort => 'Nur Pegel, Stumm, Szenen.';

  @override
  String get levelLockedBar =>
      'Nur ansehen. Alle stummschalten geht weiter, Wiederherstellen erst nach dem Entsperren.';

  @override
  String get levelLockedShort => 'Nur ansehen.';

  @override
  String get levelUnlockHold => '2 s halten: Bearbeiten';

  @override
  String get levelOperateHint =>
      'Betrieb: nur Pegel, Stumm und Szenen abrufen. Zum Bearbeiten 2 s halten.';

  @override
  String get levelLockedHint => 'Gesperrt: nur ansehen. Zum Bearbeiten 2 s halten.';

  @override
  String lockMenuTooltip(String level) {
    return 'Bediensperre: $level';
  }

  @override
  String get levelEditInfo => 'Alles lässt sich ändern.';

  @override
  String get ampNameInShow => 'Name in der Show';

  @override
  String get ampLocation => 'Standort';

  @override
  String get ampNameInAmp => 'Name im Amp';

  @override
  String get ampNameInAmpOnlyNewer => 'nur Firmware 1.19';

  @override
  String get ampNameInAmpHelp =>
      'Speichert der Amp selbst, andere Steuersoftware zeigt ihn an. Noch nicht am Amp geprüft.';

  @override
  String get ampNameInAmpFailed => 'Der Amp hat den Namen nicht bestätigt.';

  @override
  String get ampNameInAmpInvalid =>
      'Höchstens 32 Zeichen: Buchstaben ohne Umlaute, Ziffern und einfache Satzzeichen.';

  @override
  String ampIdentifyOff(int seconds) {
    return 'aus · $seconds s';
  }

  @override
  String ampIdentifyHelp(int seconds) {
    return 'Die App schaltet das Blinken nach $seconds s wieder aus. Was der Amp dabei anzeigt, ist am Amp noch nicht geprüft.';
  }

  @override
  String get ampModel => 'Modell';

  @override
  String ampModelValue(int inputs, int outputs) {
    return '$inputs Eingänge · $outputs Ausgänge';
  }

  @override
  String get ampFirmware => 'Firmware';

  @override
  String ampRunTimeHours(String hours) {
    return '$hours h';
  }

  @override
  String get ampRunTimeHelp =>
      'So meldet der Amp sie. Ob sie im Standby weiterzählen, ist am Amp noch nicht geprüft.';

  @override
  String get ampDataOlder => 'Seriennummer, Betriebsstunden und MAC meldet nur Firmware 1.19.';

  @override
  String get ampPowerTitle => 'Leistung und Brücke';

  @override
  String get ampMaxVoltage => 'Max. Spannung';

  @override
  String get ampMaxVoltageHelp =>
      'Das Maximum, das der Amp selbst meldet; höhere Limiter-Schwellen nimmt er nicht an. Noch nicht am Amp nachgemessen.';

  @override
  String get ampRated => 'Laut Datenblatt';

  @override
  String get ampRatedFits => 'passt';

  @override
  String get ampRatedDiffers => 'weicht ab';

  @override
  String get ampRatedNone => 'nicht eingetragen';

  @override
  String get ampRatedChange => 'Ändern …';

  @override
  String get ampRatedEnter => 'Eintragen …';

  @override
  String ampRatedMismatch(String max, String rated, String set, String real) {
    return 'Der Amp meldet $max statt $rated Vrms. Limiter wirken dadurch bei anderer Spannung: $set V eingestellt ≈ $real V real (geschätzt). Amp prüfen lassen und Limiter nachmessen.';
  }

  @override
  String ampRatedDialogTitle(String amp) {
    return 'Ausgangsspannung von $amp laut Datenblatt';
  }

  @override
  String get ampRatedDialogBody =>
      'Ausgangsspannung aus dem Datenblatt des Amps. Die App vergleicht sie mit dem Maximum, das der Amp meldet. Leer lassen zum Entfernen.';

  @override
  String ampBridge(int a, int b) {
    return 'Brücke Aus $a + $b';
  }

  @override
  String get ampBridgeOn => 'an (gebrückt)';

  @override
  String get ampBridgeParallel => 'aus (parallel)';

  @override
  String get ampBridgeHelp =>
      'So speichert der Amp die Brücke; die Bedeutung ist abgeleitet und am Amp noch nicht geprüft. Umschalten geht nur am Amp.';

  @override
  String get ampBridgeWiring =>
      'Brückenkabel nur an ein gebrücktes Paar anschließen, sonst schützt der Limiter nicht.';

  @override
  String get ampOperationTitle => 'Bedienung am Amp';

  @override
  String get ampRotaryFree => 'frei';

  @override
  String get ampRotaryLocked => 'gesperrt';

  @override
  String get ampStandbyOn => 'In Standby schalten …';

  @override
  String get ampStandbyOff => 'Standby beenden …';

  @override
  String get ampStandbyActive => 'im Standby · alle Ausgänge still';

  @override
  String get ampStandbyNote =>
      'Standby schaltet alle vier Ausgänge still, die Einstellungen bleiben. Die Lüfter laufen weiter.';

  @override
  String get ampStandbyBodyQuiet =>
      'Standby schaltet alle vier Ausgänge still. Die Einstellungen bleiben.';

  @override
  String ampStandbyAffected(String channels) {
    return 'Betroffen: $channels (Signal)';
  }

  @override
  String get ampStandbyHold => '2 s halten: Standby';

  @override
  String ampStandbyOffTitle(String amp) {
    return 'Standby von $amp beenden?';
  }

  @override
  String get ampStandbyOffBody =>
      'Alle vier Ausgänge spielen danach wieder mit ihren Einstellungen.';

  @override
  String get ampStandbyOffHold => '2 s halten: Standby beenden';

  @override
  String get ampNetworkHold => '2 s halten: Netzwerk ändern';

  @override
  String get ampFilesTitle => 'Speicherplätze und Dateien im Amp';

  @override
  String get ampSlots => 'Speicherplätze';

  @override
  String get ampSlotsOpen => 'Öffnen …';

  @override
  String ampSlotsSummary(int count, int used) {
    return '$count Plätze · $used belegt';
  }

  @override
  String get ampSlotsHelp => 'Die Zahl der Plätze meldet der Amp. Noch nicht am Amp geprüft.';

  @override
  String get ampPresetFile => 'Preset-Datei (.sd)';

  @override
  String get ampImport => 'Importieren …';

  @override
  String get ampExport => 'Exportieren …';

  @override
  String ampSlotsDialogTitle(String amp) {
    return 'Speicherplätze im Amp · $amp';
  }

  @override
  String get ampSlotsDialogIntro =>
      'Die Speicherplätze im Amp selbst. Show-Szenen über mehrere Amps findest du unter Szenen.';

  @override
  String get ampSlotShowScene => 'Show-Szene';

  @override
  String ampSlotShowSceneOf(String name) {
    return 'Show-Szene „$name“';
  }

  @override
  String get ampSlotRecall => 'Abrufen …';

  @override
  String get ampSlotSave => 'Hier speichern …';

  @override
  String get ampSlotsClearAll => 'Alle Namen löschen …';

  @override
  String get ampSlotRecallBody =>
      'Der Amp übernimmt die ganze gespeicherte Szene, alle vier Ein- und Ausgänge.';

  @override
  String get ampSlotRecallOnlyName =>
      'Was drin ist, kann die App vorher nicht lesen, sie kennt nur den Namen.';

  @override
  String get ampSlotRecallCheck =>
      'Danach liest sie alles zurück. Steigt ein Limiter oder fällt ein Hochpass weg, bietet sie „Zurück zum vorherigen Stand“ an.';

  @override
  String get ampSignalDropout =>
      'Signal läuft gerade. Ob der Ton kurz aussetzt, ist am Amp noch nicht geprüft.';

  @override
  String get ampSlotRecallHold => '2 s halten: Abrufen';

  @override
  String get ampRestoreBefore => 'Zurück zum vorherigen Stand';

  @override
  String get ampRestoreBusy => 'Vorheriger Stand wird gesendet … Amp gesperrt';

  @override
  String get ampRestoreDone => 'Vorheriger Stand wieder im Amp und geprüft.';

  @override
  String ampSlotSaveTitle(int slot) {
    return 'Aktuellen Stand in Speicherplatz $slot speichern?';
  }

  @override
  String get ampSlotSaveBody => 'Am Ton ändert sich nichts.';

  @override
  String get ampSlotNameLabel => 'Name des Speicherplatzes';

  @override
  String ampSlotSaveOverwrite(int slot, String name) {
    return 'Speicherplatz $slot enthält „$name“ und wird überschrieben.';
  }

  @override
  String ampSlotOverwriteTitle(int slot, String name) {
    return 'Speicherplatz $slot „$name“ überschreiben?';
  }

  @override
  String ampSlotOverwriteBody(String amp, int slot) {
    return 'Der jetzige Stand von $amp wird in Platz $slot gespeichert. Am Ton ändert sich nichts.';
  }

  @override
  String ampSlotOverwriteScene(int slot, String scene) {
    return 'Platz $slot gehört zur Show-Szene „$scene“. Wer sie abruft, bekommt in diesem Amp danach den neuen Stand.';
  }

  @override
  String get ampSlotOverwriteUpdate =>
      'Soll die Show-Szene selbst neu werden, nimm dort „Aktualisieren“.';

  @override
  String get ampSlotOverwrite => 'Überschreiben';

  @override
  String ampClearTitle(String amp) {
    return 'Alle Speicherplatz-Namen in $amp löschen?';
  }

  @override
  String get ampClearBody =>
      'Der Amp kann keinen einzelnen Speicherplatz löschen, nur alle Namen auf einmal. Plätze ohne Namen lassen sich nicht mehr abrufen. Am Ton ändert sich nichts.';

  @override
  String ampClearLost(String names) {
    return 'Weg sind: $names';
  }

  @override
  String ampClearScenes(int count, String names) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Die Show-Szenen $names fehlen danach in diesem Amp.',
      one: 'Die Show-Szene $names fehlt danach in diesem Amp.',
    );
    return '$_temp0';
  }

  @override
  String get ampClearResave =>
      'Show-Szenen danach gleich wieder in diesem Amp speichern (empfohlen)';

  @override
  String get ampClearConfirm => 'Alle Namen löschen';

  @override
  String ampResultSaved(int slot) {
    return 'In Speicherplatz $slot gespeichert.';
  }

  @override
  String get ampResultCleared => 'Alle Namen gelöscht.';

  @override
  String ampResultResaved(String names) {
    return 'Wieder gespeichert: $names.';
  }

  @override
  String ampResultNotResaved(String names) {
    return 'Nicht wieder gespeichert, weil der Amp gerade einen anderen Stand hat: $names. Beim Abrufen überträgt die App diese Show-Szenen komplett.';
  }

  @override
  String ampExportTitle(String amp) {
    return '$amp als .sd-Datei exportieren';
  }

  @override
  String get ampExportBody =>
      'Speichert den ganzen Stand des Amps als .sd-Datei. Die Hersteller-Software kann sie auch öffnen.';

  @override
  String ampExportFir(int count) {
    return 'Die FIR-Filter der $count Ausgänge kommen mit in die Datei.';
  }

  @override
  String ampImportTitle(String file, String amp) {
    return '„$file“ in $amp importieren?';
  }

  @override
  String get ampImportReplaces =>
      'Alle Einstellungen aller vier Ein- und Ausgänge werden ersetzt: Weichen, EQ, Limiter, Matrix, Pegel. Der Ton kann etwa 1 Sekunde aussetzen.';

  @override
  String get ampImportOlder => 'Die Datei stammt von einem Amp mit Firmware 1.18.';

  @override
  String get ampImportHow => 'Wie sollen die Werte ankommen?';

  @override
  String get ampImportAdapt => 'An diesen Amp anpassen (empfohlen)';

  @override
  String get ampImportAdaptHint =>
      'Der Amp rechnet Pegel und Verstärkung für sich um. So macht es auch die Hersteller-Software.';

  @override
  String get ampImportLiteral => 'Werte 1:1 aus der Datei übernehmen';

  @override
  String get ampImportLiteralHint =>
      'Kann deutlich lauter sein, z. B. Eingang 0 dB statt −18 dB (noch nicht am Amp geprüft).';

  @override
  String get ampImportPerFile => 'Gilt nur für diese Datei.';

  @override
  String get ampImportChanges => 'Was sich ändert';

  @override
  String ampImportCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Werte unterscheiden sich vom Amp',
      one: '1 Wert unterscheidet sich vom Amp',
      zero: 'Kein Wert unterscheidet sich vom Amp',
    );
    return '$_temp0';
  }

  @override
  String get ampImportUnknown =>
      'Der Stand des Amps ist noch nicht gelesen, die Änderungen lassen sich nicht vorher zeigen.';

  @override
  String ampLimiterRises(String list) {
    return 'Limiter werden angehoben: $list. Das kann die Lautsprecher beschädigen.';
  }

  @override
  String ampLimiterRise(String channel, String from, String to, String unit) {
    return '$channel $from → $to $unit';
  }

  @override
  String ampLimiterOff(String channel, String kind) {
    return '$channel $kind aus';
  }

  @override
  String ampHighPassGone(String channels) {
    return 'Hochpass fällt weg: $channels. Tiefe Frequenzen erreichen die Lautsprecher dann ungebremst und können sie beschädigen.';
  }

  @override
  String get ampImportFirNone => 'FIR-Filter in der Datei: keine · FIR im Amp bleibt';

  @override
  String ampImportFirSome(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Ausgänge',
      one: '1 Ausgang',
    );
    return 'FIR-Filter in der Datei: $_temp0 · werden mit geladen';
  }

  @override
  String get ampImportClassFits => 'Datei passt zu diesem Amp (gleiche Leistung)';

  @override
  String get ampImportClassDiffers =>
      'Die Datei stammt von einem Amp mit anderer Leistung. Die Limiter wirken hier bei anderen Spannungen als in der Datei und können die Lautsprecher beschädigen.';

  @override
  String get ampImportNotTaken =>
      'Drehgeber-Sperre, Szenenname, Prioritäten, Gain-Felder und Limiter-Maximum übernimmt dieser Amp nicht aus einer Datei.';

  @override
  String get ampImportNewerOnOlder =>
      'Diese Datei ist für Firmware 1.19. Dieser Amp mit Firmware 1.18 kann sie nicht übernehmen.';

  @override
  String get ampImportAfter => 'Danach liest die App alles zurück und prüft es.';

  @override
  String get ampImportHold => '2 s halten: Importieren';

  @override
  String get ampImportHoldLiteral => '2 s halten: 1:1 importieren';

  @override
  String get ampImportDone => 'Importiert und am Amp bestätigt.';

  @override
  String get newShowButton => 'Neue Show …';

  @override
  String get startColShow => 'Show';

  @override
  String get startColSaved => 'Gespeichert';

  @override
  String get startColAmps => 'Amps';

  @override
  String get startColGroups => 'Gruppen';

  @override
  String get startColScenes => 'Szenen';

  @override
  String get startHintDrop => 'Show-Dateien kannst du auch ins Fenster ziehen.';

  @override
  String get startEmptyTitle => 'Noch keine Shows';

  @override
  String get startEmptyBody => 'Lege eine neue Show an oder öffne eine Show-Datei.';

  @override
  String get startDemoBody => 'Vier simulierte Amps zum Ausprobieren.';

  @override
  String get startMissingFile => 'Datei fehlt';

  @override
  String get startFindFile => 'Suchen …';

  @override
  String startFindFileSemantics(String name) {
    return '$name: Datei fehlt. Show-Datei suchen';
  }

  @override
  String startVersion(String version) {
    return 'Version $version';
  }

  @override
  String get startAbout => 'Über die App';

  @override
  String get startDropHere => 'Loslassen, um die Show-Datei zu öffnen';

  @override
  String startRowSemantics(String name, String date, String amps, String groups, String scenes) {
    return '$name, gespeichert $date, $amps, $groups, $scenes';
  }

  @override
  String showMenuSemantics(String name) {
    return 'Aktionen für $name';
  }

  @override
  String get showMenuOpen => 'Öffnen';

  @override
  String get showMenuRename => 'Umbenennen …';

  @override
  String get showMenuDuplicate => 'Duplizieren';

  @override
  String get showMenuRevealFinder => 'Im Finder zeigen';

  @override
  String get showMenuRevealExplorer => 'Im Explorer zeigen';

  @override
  String get showMenuRevealFiles => 'In Dateien zeigen';

  @override
  String get showMenuDelete => 'Löschen …';

  @override
  String get showRevealFailed => 'Die Datei konnte nicht gezeigt werden.';

  @override
  String get renameShowTitle => 'Show umbenennen?';

  @override
  String get renameShowConfirm => 'Umbenennen';

  @override
  String get showNameLabel => 'Name';

  @override
  String get showCopyWord => 'Kopie';

  @override
  String get deleteShowConfirm => 'Löschen';

  @override
  String get deleteShowMissingBody =>
      'Die Show-Datei ist schon nicht mehr da. Der Eintrag wird aus der Liste entfernt. Die Amps behalten ihre Einstellungen.';

  @override
  String newShowDefaultName(String date) {
    return 'Neue Show $date';
  }

  @override
  String get newShowGroups => 'Gruppen anlegen';

  @override
  String get newShowGroupsNone => 'Keine';

  @override
  String get newShowGroupsNoneHint =>
      'Die Show beginnt ohne Gruppen. Gruppen kannst du jederzeit anlegen. An den Amps ändert sich dadurch nichts.';

  @override
  String newShowGroupsHint(String first, String second) {
    return 'Legt die leeren Gruppen $first und $second an. Die Kanäle ordnest du danach zu. An den Amps ändert sich dadurch nichts.';
  }

  @override
  String get newShowCreate => 'Anlegen';

  @override
  String get emptyLiveAddIp => 'Per IP-Adresse hinzufügen …';

  @override
  String get addIpTitle => 'Amp per IP-Adresse hinzufügen';

  @override
  String get addIpBody => 'Die App liest den Amp nur. Es wird nichts gesendet.';

  @override
  String get addIpConfirm => 'Hinzufügen';

  @override
  String get ovColChannel => 'Kanal';

  @override
  String get ovColSignal => 'dBFS';

  @override
  String get ovColGr => 'GR dB';

  @override
  String get ovColVp => 'Vp';

  @override
  String get ovColLoad => 'Last Ω';

  @override
  String get ovColTemp => '°C';

  @override
  String get ovColStatus => 'Status';

  @override
  String get ovColLevel => 'Pegel dB';

  @override
  String get ovColGroup => 'Gruppe';

  @override
  String get ovColGrHint => 'Pegelreduktion des Limiters in dB (0 = keine Reduktion).';

  @override
  String get ovColVpHint => 'Ausgangsspannung als Spitzenwert in Volt.';

  @override
  String get ovColLoadHint =>
      'Last geschätzt aus Spannung und Strom (V / A). Nur wenn Strom fließt.';

  @override
  String get ovMeterUnverified =>
      'Signalpegel aus der Statusmeldung des Amps, in dBFS. Die Skala ist abgeleitet und noch nicht am Amp geprüft.';

  @override
  String get ovTempUnverified =>
      'Kanaltemperatur, wie der Amp sie meldet. Die Einheit °C ist angenommen und noch nicht am Amp geprüft.';

  @override
  String get ovLoadOpen => 'offen';

  @override
  String get ovClip => 'Clip';

  @override
  String ovPsu(String value) {
    return 'Netzteil $value °C';
  }

  @override
  String ovOfflineLine(String time, String ip, int count) {
    return 'offline seit $time · $ip · $count Kanäle in der Show';
  }

  @override
  String get ovConnectingLine => 'wird verbunden · Zustand wird gelesen, es wird nichts gesendet';

  @override
  String get ovReconnect => 'Erneut verbinden';

  @override
  String get ovFindAmps => 'Amps im Netzwerk suchen …';

  @override
  String get ovSelectHint => 'Klicken wählt aus.';

  @override
  String get ovStandbyOn => 'Im Standby';

  @override
  String ampMenuSemantics(String amp) {
    return 'Aktionen für $amp';
  }

  @override
  String get ampMenuOpenPage => 'Amp-Seite öffnen';

  @override
  String get ampMenuRename => 'Umbenennen …';

  @override
  String get ampMenuLocation => 'Standort ändern …';

  @override
  String get ampMenuIdentify => 'Blinken lassen';

  @override
  String get ampMenuIdentifyHint => 'zum Finden im Rack';

  @override
  String get ampMenuIdentifyStop => 'Blinken beenden';

  @override
  String get ampMenuIdentifyOlder => 'nur Firmware 1.19';

  @override
  String get ampMenuStandby => 'Standby …';

  @override
  String get ampMenuWake => 'Standby beenden …';

  @override
  String get ampMenuRemove => 'Aus der Show entfernen …';

  @override
  String get ampMenuScenario => 'Demo-Szenario';

  @override
  String get renameAmpTitle => 'Amp umbenennen?';

  @override
  String get ampNameLabel => 'Name';

  @override
  String get locationTitle => 'Standort ändern?';

  @override
  String get locationLabel => 'Standort';

  @override
  String get locationHint => 'z. B. Bühne links. Leer lassen, um ihn zu entfernen.';

  @override
  String removeAmpTitle(String amp) {
    return '$amp aus der Show entfernen?';
  }

  @override
  String get removeAmpConfirm => 'Entfernen';

  @override
  String get standbyBodyQuiet => 'Standby schaltet alle vier Ausgänge dieses Amps still.';

  @override
  String standbyAffected(String channels) {
    return 'Betroffen: $channels (Signal)';
  }

  @override
  String get standbyHold => '2 s halten: Standby';

  @override
  String wakeTitle(String amp) {
    return 'Standby von $amp beenden?';
  }

  @override
  String get wakeBody => 'Alle vier Ausgänge spielen wieder mit ihrem aktuellen Pegel.';

  @override
  String get wakeHold => '2 s halten: Standby beenden';

  @override
  String get inspectorNoChannel => 'Kein Kanal gewählt';

  @override
  String get inspectorNoChannelHint => 'Klicke in der Tabelle auf einen Kanal.';

  @override
  String get inspectorDone => 'Fertig';

  @override
  String get inspectorClose => 'Inspector schließen';

  @override
  String get liveVoltage => 'Spannung';

  @override
  String get liveCurrent => 'Strom';

  @override
  String get liveLoad => 'Last (geschätzt)';

  @override
  String get liveTemp => 'Temperatur';

  @override
  String get liveGr => 'Pegelreduktion';

  @override
  String get delayInMetres => 'Delay in Metern';

  @override
  String get responseFootnoteOutput => 'Weiche, EQ und FIR zusammen';

  @override
  String get responseFootnoteInput => 'Weiche und EQ zusammen';

  @override
  String get inputLevel => 'Eingangspegel';

  @override
  String get outputLevel => 'Ausgangspegel';

  @override
  String channelDelayMetres(String channel) {
    return '$channel Delay in Metern';
  }

  @override
  String get inputMeterLabel => 'Eingang';

  @override
  String get inputMeterHint =>
      'Pegel, den der Amp für diesen Eingang meldet (so angezeigt wie in der Software des Herstellers). Noch nicht am Amp geprüft.';

  @override
  String inputMeterSemantics(String value, String clip) {
    return 'Eingangspegel $value$clip, noch nicht am Amp geprüft';
  }

  @override
  String get inputClipOn => ', übersteuert';

  @override
  String get selectorInputs => 'Eingänge';

  @override
  String get selectorOutputs => 'Ausgänge';

  @override
  String get selectorWholeAmp => 'Ganzer Amp';

  @override
  String channelInLong(int number) {
    return 'Eingang $number';
  }

  @override
  String channelOutLong(int number) {
    return 'Ausgang $number';
  }

  @override
  String matrixMarked(String channel) {
    return 'Markiert: $channel';
  }

  @override
  String get matrixAxes => 'Eingänge →\nAusgänge ↓';

  @override
  String get matrixOffUnverified =>
      'Dass „aus“ am Amp wirklich „geht nicht auf diesen Ausgang“ bedeutet, ist noch nicht am Amp geprüft.';

  @override
  String get matrixOnWord => 'an';

  @override
  String get matrixOffWord => 'aus';

  @override
  String get matrixToggleHint => 'Weg an- oder ausschalten';

  @override
  String get matrixRoute => 'Weg';

  @override
  String matrixOpenInput(String name) {
    return 'Eingang $name öffnen';
  }

  @override
  String matrixOpenOutput(String name) {
    return 'Ausgang $name öffnen';
  }

  @override
  String get matrixTotal => 'Gesamt bis Ausgang';

  @override
  String matrixTotalParts(String input, String matrix, String output) {
    return 'Eingang $input · Matrix $matrix · Ausgang $output';
  }

  @override
  String get matrixOpenPage => 'Matrix-Seite öffnen';

  @override
  String get matrixGoToOutput => 'Weiter zum Ausgang';

  @override
  String get matrixBackToInput => 'Zurück zum Eingang';

  @override
  String get channelRename => 'Umbenennen …';

  @override
  String channelRenameSemantics(String channel, String name) {
    return '$channel umbenennen, jetziger Name $name';
  }

  @override
  String get sourceAuto => 'Automatisch';

  @override
  String sourceAutoNow(String source) {
    return 'Automatisch (jetzt $source)';
  }

  @override
  String get sourceConnection => 'Anschluss';

  @override
  String get sourceConnectionHint =>
      'Welche Einstellung welchem Anschluss entspricht, ist abgeleitet und noch nicht am Amp geprüft.';

  @override
  String get sourceNotAvailable => 'Diesen Anschluss hat der Amp nicht';

  @override
  String get analogJack => 'Analog-Buchse';

  @override
  String get analogJackHint =>
      'Welche Analog-Buchse diesen Eingang speist. Noch nicht am Amp geprüft.';

  @override
  String analogJackItem(int n) {
    return 'In $n';
  }

  @override
  String get failoverTitle => 'Umschalten bei Signalausfall';

  @override
  String get failoverIntroActive =>
      'Fällt die aktive Quelle unter die Schwelle, schaltet der Amp auf die nächste in der Reihe.';

  @override
  String get failoverIntroInactive => 'Nur mit Anschluss „Automatisch“.';

  @override
  String get gainMatchIntro =>
      'Gleicht Pegel und Laufzeit der Quellen an, damit beim Umschalten nichts springt.';

  @override
  String namesAnd(String first, String last) {
    return '$first und $last';
  }

  @override
  String get xoTitle => 'Weiche';

  @override
  String xoSummary(String hp, String lp) {
    return 'Hochpass $hp · Tiefpass $lp';
  }

  @override
  String xoGraphSemantics(String name, String summary) {
    return '$name Weichenkurve, berechnet: $summary';
  }

  @override
  String get legendCrossover => 'Weiche';

  @override
  String get legendWholeChannel => 'ganzer Kanal mit PEQ';

  @override
  String get legendPeqTotal => 'PEQ gesamt';

  @override
  String get legendCrossoverOwnPage => 'Weiche (eigene Seite)';

  @override
  String get eqComputedFs => 'Berechnet, nicht gemessen';

  @override
  String get xoGestures => 'Punkt ziehen: Frequenz · ⇧ fein';

  @override
  String get xoGesturesTouch => 'Punkt ziehen: Frequenz';

  @override
  String get peqGestures =>
      'Punkt ziehen: Frequenz und Gain · Scrollen: Q · ⇧ fein · Doppelklick: Werte';

  @override
  String get peqGesturesTouch => 'Punkt ziehen: Frequenz und Gain · zwei Finger: Q';

  @override
  String get passCardHp => 'Hochpass (HP)';

  @override
  String get passCardLp => 'Tiefpass (LP)';

  @override
  String get passFamilyLabel => 'Charakteristik';

  @override
  String get passSlope => 'Steilheit';

  @override
  String get slopeUnit => 'dB/Okt';

  @override
  String get slopeNotForFamily => 'Bessel und Linkwitz-Riley gibt es nur mit 12, 24 und 48 dB/Okt.';

  @override
  String get filterBypass => 'Filter überbrücken';

  @override
  String get bypassBanner =>
      'Weiche und PEQ sind überbrückt. Das Signal läuft ohne diese Filter durch.';

  @override
  String get bypassReenable => 'Wieder einschalten';

  @override
  String get peqTitle => 'PEQ';

  @override
  String get peqBypassNote => 'Überbrücken wirkt auf Weiche und PEQ zusammen';

  @override
  String get eqMore => 'Weitere EQ-Aktionen';

  @override
  String get peqColOn => 'An';

  @override
  String get peqColBand => 'Band';

  @override
  String get peqColFreq => 'Frequenz Hz';

  @override
  String get peqColGain => 'Gain dB';

  @override
  String get chainBypassed => 'überbrückt';

  @override
  String hpOffTitle(String name) {
    return 'Hochpass von $name ausschalten?';
  }

  @override
  String hpOffBodyInput(String name, String outputs) {
    return '$name speist $outputs.';
  }

  @override
  String hpOffWarnInput(String freq, String outputs) {
    return 'Der Hochpass bei $freq fällt weg. $outputs bekommen dann auch tiefste Frequenzen.';
  }

  @override
  String hpOffWarnOutput(String freq) {
    return 'Der Hochpass bei $freq fällt weg. Der Lautsprecher bekommt dann auch tiefste Frequenzen.';
  }

  @override
  String get hpOffHold => '2 s halten: Ausschalten';

  @override
  String bypassTitle(String name) {
    return 'Weiche und PEQ von $name überbrücken?';
  }

  @override
  String bypassBodyInput(String outputs) {
    return 'Der Eingang läuft dann ohne Filter. Er speist $outputs.';
  }

  @override
  String get bypassBodyOutput => 'Der Ausgang läuft dann ohne Filter.';

  @override
  String get bypassUnverified => 'Was der Amp genau überbrückt, ist noch nicht am Amp geprüft.';

  @override
  String get bypassHold => '2 s halten: Überbrücken';

  @override
  String get gateExplain =>
      'Schaltet den Ausgang stumm, sobald das Signal unter die Schwelle fällt.';

  @override
  String get gateFixedValue => 'fest im Amp, etwa −84 dBFS';

  @override
  String get gateThresholdUnverified =>
      'Noch nicht am Amp geprüft. Ob das Gate gerade offen oder zu ist, meldet der Amp nicht.';

  @override
  String get gateFixedUnverified =>
      'Fest im Amp und nicht einstellbar. Der Wert ist aus der Amp-Software abgeleitet und noch nicht am Amp gemessen.';

  @override
  String gateSubHint(String freq) {
    return 'Tiefpass bei $freq, also ein Sub: Das Gate schneidet hier leise Bässe und Ausklänge ab.';
  }

  @override
  String get gateTurnOff => 'Gate ausschalten';

  @override
  String groupSubtitle(int count, int amps) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Kanäle',
      one: '1 Kanal',
      zero: 'keine Kanäle',
    );
    String _temp1 = intl.Intl.pluralLogic(
      amps,
      locale: localeName,
      other: '$amps Amps',
      one: '1 Amp',
      zero: 'keinem Amp',
    );
    return 'Gruppe · $_temp0 in $_temp1';
  }

  @override
  String pageConfirmedAt(String time) {
    return 'am Amp bestätigt $time';
  }

  @override
  String get pageConfirmed => 'am Amp bestätigt';

  @override
  String get pageSending => 'wird gesendet …';

  @override
  String get pageDeviating => 'Werte weichen vom Amp ab';

  @override
  String get pageShowOnly => 'nur in der Show';

  @override
  String get groupMenu => 'Mehr zu dieser Gruppe';

  @override
  String get groupRename => 'Umbenennen …';

  @override
  String get groupRenameTitle => 'Gruppe umbenennen?';

  @override
  String get groupRenameConfirm => 'Umbenennen';

  @override
  String get groupDeleteMenu => 'Gruppe löschen …';

  @override
  String get groupDeleteBodyEmpty => 'Die Gruppe hat keine Kanäle. Am Amp ändert sich nichts.';

  @override
  String get groupDeleteUndo => 'Lässt sich rückgängig machen.';

  @override
  String get groupChannels => 'Kanäle';

  @override
  String get groupColChannel => 'Kanal';

  @override
  String get groupColAmpOutput => 'Amp · Ausgang';

  @override
  String get groupColChannelAmp => 'Kanal · Amp';

  @override
  String get groupColState => 'Zustand';

  @override
  String get groupColEq => 'Gruppen-EQ';

  @override
  String groupMemberBands(int count, String list) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Bänder $list',
      one: 'Band $list',
    );
    return '$_temp0';
  }

  @override
  String get groupMemberExcluded => 'herausgenommen';

  @override
  String groupMemberConflict(int count, String list) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Bänder $list belegt',
      one: 'Band $list belegt',
    );
    return '$_temp0';
  }

  @override
  String groupMemberMenu(String name) {
    return 'Mehr zu $name';
  }

  @override
  String get groupMemberOpen => 'Kanal öffnen';

  @override
  String get groupMemberLeaveOut => 'Aus Gruppen-EQ herausnehmen';

  @override
  String get groupMemberRemoveMenu => 'Aus Gruppe entfernen';

  @override
  String groupEqUses(int count, String list) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Band $list',
      one: 'Band $list',
    );
    return 'nutzt $_temp0 jedes Kanals';
  }

  @override
  String get groupEqNoBands => 'nutzt noch keine Bänder';

  @override
  String get groupEqChange => 'Bänder ändern …';

  @override
  String get groupEqNote =>
      'Weiche und die anderen Bänder bleiben pro Kanal. In den Kanälen sind die Gruppen-Bänder eckig und gepunktet markiert. Kurve berechnet, nicht gemessen.';

  @override
  String listAnd(String a, String b) {
    return '$a und $b';
  }

  @override
  String get groupColLevel => 'Pegel';

  @override
  String get eventLogDone => 'Fertig';

  @override
  String get problemResendLimiterOff =>
      'Erneut senden schaltet den Limiter aus: er schützt den Lautsprecher dann nicht mehr.';

  @override
  String get evBlockIdentify => 'Identifizieren';

  @override
  String get problemsSectionResolved => 'Zuletzt gelöst';

  @override
  String get problemsSectionNow => 'Jetzt';

  @override
  String problemToday(String time) {
    return 'heute $time';
  }

  @override
  String get problemLoadLast => 'Last zuletzt';

  @override
  String get eventLogColEvent => 'Ereignis';

  @override
  String evWriteDeviatingValues(String what, String sent, String amp) {
    return '$what: Wert weicht ab (gesendet $sent, Amp $amp)';
  }

  @override
  String problemSinceAgo(String time, int minutes) {
    return 'seit $time (vor $minutes Min.)';
  }

  @override
  String get problemsHintTap => 'Wählen: zur Stelle';

  @override
  String get problemsHintClick => 'Klick: zur Stelle';

  @override
  String get evUnmuted => 'laut';

  @override
  String get problemChLoadLostTitle => 'Last verloren';

  @override
  String get evDeviceDeviating => 'Werte weichen vom Gesendeten ab';

  @override
  String get problemResendBypass =>
      'Erneut senden überbrückt die Filter: Weiche und PEQ wirken dann nicht mehr.';

  @override
  String get problemResendHpOff =>
      'Erneut senden schaltet den Hochpass aus: der Lautsprecher bekommt dann auch tiefste Frequenzen.';

  @override
  String problemChannelNamed(String channel, String name) {
    return '$channel „$name“';
  }

  @override
  String get eventLogAllAmps => 'Alle Amps';

  @override
  String eventLogToday(String date) {
    return 'heute, $date';
  }

  @override
  String get evMuted => 'stumm';

  @override
  String get evDeviceOffline => 'Offline, antwortet nicht mehr';

  @override
  String get problemChLoadLostCause =>
      'An diesem Ausgang hing in dieser Sitzung schon ein Lautsprecher. Jetzt erkennt der Amp keine Last mehr: ein Stecker hat sich gelöst, ein Kabel ist defekt oder der Lautsprecher ist ausgefallen.';

  @override
  String get problemResendRaise =>
      'Der Amp hat einen niedrigeren Wert. Erneut senden hebt den Limiter an: der Lautsprecher bekommt mehr Spannung.';

  @override
  String problemsEmptyBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Alle $count Amps verbunden, alle Werte bestätigt.',
      one: 'Der Amp ist verbunden, alle Werte bestätigt.',
      zero: 'Noch keine Amps in der Show.',
    );
    return '$_temp0';
  }

  @override
  String get problemToChannel => 'Zum Kanal';

  @override
  String problemsRecentCount(int count) {
    return '$count kurz aufgetreten';
  }

  @override
  String get problemsSectionRecent => 'Kurz aufgetreten';

  @override
  String get problemsRecentTrail => 'seit du zuletzt geschaut hast';

  @override
  String evWith(String text, String value) {
    return '$text: $value';
  }

  @override
  String get problemSeen => 'Gesehen';

  @override
  String get problemSupportSummary => 'Code, IP, Firmware';

  @override
  String get problemChannelTemp => 'Temperatur Kanal';

  @override
  String get problemResendHold => '2 s halten: Erneut senden';

  @override
  String get eventLogAll => 'Alle';

  @override
  String evChangedOnDevice(String what) {
    return '$what am Amp geändert';
  }

  @override
  String problemBackOnline(String amp) {
    return '$amp wieder online';
  }

  @override
  String problemEnded(String title) {
    return '$title beendet';
  }

  @override
  String evValuesDiffer(String text, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Werte weichen ab',
      one: '1 Wert weicht ab',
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
      other: '$count Amps nicht bestätigt',
      one: '1 Amp nicht bestätigt',
    );
    return '$text, $_temp0';
  }

  @override
  String evValues(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Werte',
      one: '1 Wert',
    );
    return '$_temp0';
  }

  @override
  String get problemsHintsTrail => 'nicht mitgezählt';

  @override
  String problemFromTo(String from, String to) {
    return '$from bis $to';
  }

  @override
  String get problemsSectionHints => 'Hinweise';

  @override
  String get problemChLoadLostAction => 'Stecker, Kabel und Lautsprecher an diesem Ausgang prüfen.';

  @override
  String get evBlockName => 'Name';

  @override
  String get eventLogColTime => 'Zeit';

  @override
  String evNamed(String text, String name) {
    return '$text: „$name“';
  }

  @override
  String get evDeviceError => 'Amp meldet einen Fehler';

  @override
  String get syncColShow => 'In der Show';

  @override
  String get syncColAmp => 'Im Amp';

  @override
  String syncShowAll(int count) {
    return 'Alle $count Unterschiede zeigen';
  }

  @override
  String get syncShowLess => 'Weniger zeigen';

  @override
  String get syncMatches => 'passt zur Show';

  @override
  String get syncNothingToDo => 'nichts zu tun';

  @override
  String get syncAssign => 'Anderen Amp zuordnen …';

  @override
  String get syncAssignShort => 'Zuordnen …';

  @override
  String syncOtherDeviceNote(String amp) {
    return 'Unter dieser IP antwortet ein anderer Amp. Die App sendet ihm nichts. Die Show behält ihren Stand für $amp.';
  }

  @override
  String syncNotFoundNote(String amp) {
    return 'Unter dieser IP antwortet kein Amp. Die App sendet nichts. Die Show behält ihren Stand für $amp.';
  }

  @override
  String syncMismatchNote(String amp) {
    return 'Firmware oder Leistung dieses Amps passen nicht zur Show. Die App sendet nichts. Die Show behält ihren Stand für $amp.';
  }

  @override
  String get syncTakeNote => 'Die Show übernimmt den Stand des Amps. Am Ton ändert sich nichts.';

  @override
  String syncDangerRaise(String channel) {
    return '$channel: Der Limiter steigt. Das kann den Lautsprecher beschädigen.';
  }

  @override
  String syncDangerLimiterOff(String channel) {
    return '$channel: Der Limiter wird ausgeschaltet und schützt den Lautsprecher nicht mehr.';
  }

  @override
  String syncDangerHpOff(String channel) {
    return '$channel: Der Hochpass wird ausgeschaltet. Der Lautsprecher bekommt dann auch tiefste Frequenzen.';
  }

  @override
  String syncDangerBypass(String channel) {
    return '$channel: Die Filter werden überbrückt. Weiche und PEQ wirken dann nicht mehr.';
  }

  @override
  String get syncSendInfo =>
      'Senden ersetzt alle Einstellungen des Amps, auch FIR-Filter. Der Ton kann etwa 1 Sekunde aussetzen.';

  @override
  String get syncLater => 'Später';

  @override
  String syncSummarySend(int count) {
    return '$count senden';
  }

  @override
  String syncSummaryTake(int count) {
    return '$count vom Amp';
  }

  @override
  String syncApply(String summary) {
    return 'Übernehmen ($summary)';
  }

  @override
  String syncApplyHold(String summary) {
    return '2 s halten: Übernehmen ($summary)';
  }

  @override
  String get syncHoldNote =>
      '„Später“ lässt alles, wie es ist. Die Leiste oben erinnert dich daran.';

  @override
  String get syncHoldNoteDanger => 'Rot, weil ein Limiter steigt oder ein Schutz wegfällt.';

  @override
  String get syncDoneTitle => 'Fertig: Show und Amps passen zusammen';

  @override
  String get syncDoneTitlePartial => 'Nicht alles ist angekommen';

  @override
  String syncResultSent(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Werte',
      one: '1 Wert',
    );
    return 'gesendet und am Amp geprüft · $_temp0';
  }

  @override
  String syncResultNotAll(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Werte weichen noch ab',
      one: '1 Wert weicht noch ab',
    );
    return 'nicht alles angekommen · $_temp0';
  }

  @override
  String get syncResultTaken => 'Show hat den Stand des Amps übernommen';

  @override
  String get syncResultMatched => 'passte schon';

  @override
  String get syncResultUnassigned => 'nicht zugeordnet · Show behält ihren Stand';

  @override
  String get syncDone => 'Fertig';

  @override
  String syncAssignTitle(String amp) {
    return '$amp zuordnen';
  }

  @override
  String syncAssignIntro(String amp) {
    return 'Welcher Amp ist $amp? Danach vergleicht die App und fragt, welcher Stand gilt. Gesendet wird nichts.';
  }

  @override
  String get syncAssignHere => 'Ersatz unter derselben IP';

  @override
  String get syncAssignNone => 'Kein passender Amp ist verbunden.';

  @override
  String get syncFirNone => 'kein FIR';

  @override
  String get syncFirOther => 'anderer Filter';

  @override
  String syncOtherValues(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count weitere Werte',
      one: '1 weiterer Wert',
    );
    return '$_temp0';
  }

  @override
  String get syncChanged => 'anders';

  @override
  String get syncOff => 'aus';

  @override
  String confirmShowOnlyPrepared(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Änderungen',
      one: '1 Änderung',
    );
    return 'Nur in der Show · $_temp0 auf dieser Seite, noch nicht gesendet';
  }

  @override
  String ovPrepared(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Änderungen vorbereitet',
      one: '1 Änderung vorbereitet',
    );
    return '$_temp0';
  }

  @override
  String get channelBarNotConnected => 'nicht verbunden';

  @override
  String get offlineAddHint => 'Amps hinzufügen geht nur, wenn die Amps verbunden sind.';

  @override
  String get outShowSum => 'Summe zeigen';

  @override
  String get outSumExplain =>
      'Summe = beide Ausgänge elektrisch addiert, jeweils mit dem ganzen Weg (Eingangsfilter, Matrix, Weiche, EQ, FIR, Delay, Polarität und Pegel). Ohne Lautsprecher und Raum.';

  @override
  String get outSumExplainShort => 'elektrisch addiert, ohne Lautsprecher und Raum';

  @override
  String get outSumOnlyResponse => 'Summe gibt es nur im Frequenzgang.';

  @override
  String outPathFrom(String input) {
    return 'Weg ab Eingang $input';
  }

  @override
  String outPathFromLoudest(String input, int count) {
    return 'Weg ab Eingang $input (lautester von $count)';
  }

  @override
  String get outPathNoInput => 'Kein Eingang geroutet: nur der Ausgang';

  @override
  String legendWholePath(String channel) {
    return '$channel ganzer Weg';
  }

  @override
  String get legendSum => 'Summe';

  @override
  String legendGroupBands(String group) {
    return 'Bänder der Gruppe $group';
  }

  @override
  String outMarkerPhase(String freq, String deg) {
    return 'Trennung $freq · Unterschied $deg°';
  }

  @override
  String outMarkerDelay(String freq, String channel, String ms) {
    return 'Trennung $freq · $channel $ms ms später';
  }

  @override
  String outMarkerSame(String freq) {
    return 'Trennung $freq · gleiche Laufzeit';
  }

  @override
  String outPhaseFootnote(String path) {
    return 'Phase inkl. Delay und Polarität aus der Leiste oben. $path. Berechnet, nicht gemessen · 48 kHz';
  }

  @override
  String outDelayFootnote(String path) {
    return 'Laufzeit inkl. Delay aus der Leiste oben, FIR-Latenz ausgeglichen. $path. Berechnet, nicht gemessen · 48 kHz';
  }

  @override
  String get outPhaseRange => '±180°';

  @override
  String outDelayRange(String ms) {
    return '0 … $ms ms';
  }

  @override
  String get peqColGroup => 'Gehört zu';

  @override
  String groupChip(String group) {
    return 'Gruppe $group';
  }

  @override
  String eqGroupAskDetachNote(String channel) {
    return '„Nur dieser Kanal“ nimmt alle Gruppenbänder von $channel heraus. Sie behalten ihre Werte und gehören dann diesem Kanal.';
  }

  @override
  String xoPresetLocked(String name) {
    return 'Die Weiche gehört zum Lautsprecher-Preset „$name“. Zum Ändern oben entsperren.';
  }

  @override
  String outViewSemantics(String view, String channel, String path) {
    return '$view von $channel, $path, berechnet';
  }

  @override
  String get outViewLabel => 'Ansicht';

  @override
  String firInfoLine(int taps, String ms) {
    return '$taps Taps · $ms ms lang · im Amp gespeichert';
  }

  @override
  String get firTapsUnverified =>
      'Wie der Amp die Taps genau verwendet, ist noch nicht am Amp geprüft.';

  @override
  String get legendFir => 'FIR';

  @override
  String get legendWholeChannelFir => 'ganzer Kanal (Weiche, PEQ, FIR)';

  @override
  String firGraphSemantics(String channel, String name) {
    return 'FIR-Kurve von $channel, $name, berechnet';
  }

  @override
  String firViewSemantics(String view, String channel) {
    return '$view des FIR von $channel, berechnet';
  }

  @override
  String get firStatusMatches => 'Zurückgelesen: stimmt mit der Datei überein';

  @override
  String get firStatusRead => 'Vom Amp gelesen';

  @override
  String firOffTitle(String channel) {
    return 'FIR von $channel ausschalten?';
  }

  @override
  String firOffWarn(String name) {
    return '„$name“ ist gerade aktiv. Enthält der FIR eine Schutzfilterung für den Lautsprecher, fällt sie weg und der Klang ändert sich hörbar.';
  }

  @override
  String get firOffHold => '2 s halten: Ausschalten';

  @override
  String get firRemoveHold => '2 s halten: Entfernen';

  @override
  String get firSceneNoteUnmanaged =>
      'Der FIR liegt im Amp. Die Speicherplätze im Amp ändern ihn nicht, und diese Show-Datei nimmt die FIR dieses Amps nicht mit.';

  @override
  String get firMaxBoostLabel => 'Größte Anhebung';

  @override
  String firMaxBoost(String db, String freq) {
    return '$db dB bei $freq';
  }

  @override
  String get firNameLabel => 'Name im Amp';

  @override
  String get firNameHint => 'höchstens 32 Zeichen';

  @override
  String get firBoostWarn =>
      'Dieser FIR hebt um mehr als 6 dB an. Ist die Datei nicht für diesen Lautsprecher gedacht, kann das ihn überlasten.';

  @override
  String get firBoostHold => '2 s halten: Laden';

  @override
  String get problemChDeqActiveTitle => 'Dyn. EQ an';

  @override
  String get problemChDeqActiveCause =>
      'Der Dyn. EQ dieses Ausgangs ist eingeschaltet. Was er mit dem Signal macht, ist an keinem Amp geprüft.';

  @override
  String get problemChDeqActiveAction =>
      'Brauchst du ihn nicht, schalte ihn auf der Seite „Dyn. EQ“ des Ausgangs aus.';

  @override
  String get chainDeqOn => 'an · ungeprüft';

  @override
  String get deqSummaryOn => 'an · Wirkung nicht geprüft';

  @override
  String get deqOnInAmp => 'im Amp eingeschaltet';

  @override
  String get deqOffInAmp => 'aus (Werkszustand)';

  @override
  String get deqWarn =>
      'Was dieser Block mit dem Signal macht, ist an keinem Amp geprüft. Er kann den Ausgang unbemerkt leiser machen.';

  @override
  String get deqTurnOff => 'Ausschalten';

  @override
  String get deqBandsLabel => 'Bänder';

  @override
  String get deqCrossoversLabel => 'Trennfrequenzen';

  @override
  String get deqCurveLabel => 'Kennlinie je Band';

  @override
  String get deqCurveUnknown => 'Bedeutung unbekannt';

  @override
  String get deqUnverifiedNote =>
      'Ab Werk ist der Dyn. EQ aus. Der Amp speichert diese Werte, ihre Wirkung ist noch nicht am Amp geprüft.';

  @override
  String limiterSummary(String rms, String peak) {
    return 'RMS $rms Vrms · Peak $peak Vp';
  }

  @override
  String limiterSummaryOff(String name) {
    return '$name aus';
  }

  @override
  String limiterGrActive(String value) {
    return '$value dB · greift ein';
  }

  @override
  String limiterGrIdle(String value) {
    return '$value dB · greift nicht ein';
  }

  @override
  String limiterPowerAt(String watts, String ohms) {
    return '≈ $watts W an $ohms Ω';
  }

  @override
  String limiterPeakFromRms(String rms) {
    return '= $rms Vrms × 1,41';
  }

  @override
  String limiterScaleMax(String value, String unit) {
    return 'max $value $unit';
  }

  @override
  String get limiterLimitMark => 'Lautsprecher';

  @override
  String get limiterReleaseUnit => '× Attack';

  @override
  String limiterReleaseMs(String ms) {
    return '= $ms ms';
  }

  @override
  String limiterAutoSets(int attack, int release) {
    return 'setzt Attack $attack ms und Release $release × Attack';
  }

  @override
  String get limiterInDsp => 'Im DSP';

  @override
  String get limiterNotAssigned => 'nicht belegt';

  @override
  String limiterDeviation(String device, String sent) {
    return 'Amp hält $device, gesendet $sent';
  }

  @override
  String get limiterResend => 'Erneut senden';

  @override
  String get limiterCalcTitle => 'Aus Lautsprecher-Daten berechnen';

  @override
  String get limiterCalcFormula =>
      'U = √(P × R), Peak = U × 1,41 · ändert erst beim Übernehmen etwas';

  @override
  String get limiterCalcPower => 'Belastbarkeit';

  @override
  String get limiterRatingContinuous => 'Dauer (AES)';

  @override
  String get limiterRatingProgram => 'Programm';

  @override
  String get limiterRatingPeak => 'Spitze';

  @override
  String get limiterCalcImpedance => 'Impedanz';

  @override
  String get limiterCalcApply => 'Übernehmen';

  @override
  String get limiterCalcNote =>
      'Übernehmen setzt beide Schwellen und die Lautsprecher-Grenze (Marke am Regler). Ein Lautsprecher-Preset speichert sie mit.';

  @override
  String get limiterCalcRatingNote =>
      'Programm- und Spitzenleistung rechnet die App auf Dauerleistung um (÷ 2 bzw. ÷ 4), wie in Datenblättern üblich.';

  @override
  String limiterCalcSemantics(String rms, String peak) {
    return 'Berechnet: $rms Vrms, $peak Vp';
  }

  @override
  String limiterOffTitle(String limiter, String channel) {
    return '$limiter von $channel ausschalten?';
  }

  @override
  String limiterRmsOffWarnPower(String rms, String watts, String ohms) {
    return 'Dann begrenzt nur noch der Peak-Limiter. Dauerleistung über $rms Vrms (≈ $watts W an $ohms Ω) kommt ungebremst am Lautsprecher an und kann ihn beschädigen.';
  }

  @override
  String limiterRmsOffWarn(String rms) {
    return 'Dann begrenzt nur noch der Peak-Limiter. Dauerleistung über $rms Vrms kommt ungebremst am Lautsprecher an und kann ihn beschädigen.';
  }

  @override
  String limiterPeakOffWarn(String peak) {
    return 'Dann begrenzt nur noch der RMS-Limiter. Kurze Spitzen über $peak Vp kommen ungebremst am Lautsprecher an und können ihn beschädigen.';
  }

  @override
  String get limiterOffHold => '2 s halten: Ausschalten';

  @override
  String get limiterRaiseTitle => 'Über die Lautsprecher-Grenze anheben?';

  @override
  String limiterRaiseWhat(String channel, String what, String from, String to) {
    return '$channel · $what $from → $to';
  }

  @override
  String get limiterRmsThresholdName => 'RMS-Schwelle';

  @override
  String get limiterPeakThresholdName => 'Peak-Schwelle';

  @override
  String limiterRaiseWarnPower(
    String limit,
    String limitWatts,
    String ohms,
    String value,
    String watts,
    String percent,
  ) {
    return 'Die Grenze aus den Lautsprecher-Daten liegt bei $limit ($limitWatts W an $ohms Ω). $value sind etwa $watts W, also rund $percent % mehr, als der Lautsprecher dauerhaft verträgt.';
  }

  @override
  String limiterRaiseWarn(String limit, String value, String percent) {
    return 'Die Grenze aus den Lautsprecher-Daten liegt bei $limit. $value sind rund $percent % mehr Leistung, als der Lautsprecher verträgt.';
  }

  @override
  String get limiterRaiseHold => '2 s halten: Anheben';

  @override
  String limiterLimitSemantics(String value) {
    return 'Lautsprecher-Grenze $value';
  }

  @override
  String limiterCalcAboveMax(String rms, String peak) {
    return 'Mehr als der Amp kann: die Schwellen werden auf das Amp-Maximum gesetzt ($rms Vrms · $peak Vp).';
  }

  @override
  String get outputModeExplain =>
      'Low-Z für normale Lautsprecher (2–16 Ω), 70 V und 100 V nur für ELA-Lautsprecher mit Übertrager.';

  @override
  String get outputLoadHint =>
      'Der Limiter-Rechner schlägt diesen Wert vor. Was der Amp damit macht, ist noch nicht am Amp geprüft.';

  @override
  String get outputMeasured => 'Last gemessen';

  @override
  String outputMeasuredValue(String ohms) {
    return '≈ $ohms Ω';
  }

  @override
  String get outputMeasuredFits => 'im üblichen Bereich';

  @override
  String get outputMeasuredOff =>
      'weit weg von der Nennimpedanz: falscher Lautsprecher oder Kabel defekt?';

  @override
  String get outputMeasuredNone => 'nur mit Signal';

  @override
  String get outputCondition => 'Zustand';

  @override
  String outputModeAskTitle(String channel, String mode) {
    return '$channel auf $mode stellen?';
  }

  @override
  String outputModeWarnLine(String mode, String ohms) {
    return '$mode ist nur für ELA-Lautsprecher mit Übertrager. Der Amp ändert dabei die Verstärkung dieses Ausgangs. An einem normalen Lautsprecher (hier $ohms Ω) passen Pegel und Schutz dann nicht mehr.';
  }

  @override
  String outputModeWarnLineNoLoad(String mode) {
    return '$mode ist nur für ELA-Lautsprecher mit Übertrager. Der Amp ändert dabei die Verstärkung dieses Ausgangs. An einem normalen Lautsprecher passen Pegel und Schutz dann nicht mehr.';
  }

  @override
  String get outputModeWarnLowZ =>
      'Low-Z ist für normale Lautsprecher. Der Amp ändert dabei die Verstärkung dieses Ausgangs; an ELA-Lautsprechern mit Übertrager passen Pegel und Schutz dann nicht mehr.';

  @override
  String get outputModeAlsoChanges => 'Was sich dabei noch ändert';

  @override
  String get outputModeHpChange => 'Der Amp setzt den Hochpass dieses Ausgangs auf 100 Hz.';

  @override
  String get outputModeLimiterChange =>
      'Die Limiter-Schwellen bleiben in Volt stehen. Bitte danach prüfen.';

  @override
  String get outputModeDropChange =>
      'Beim Senden kann der Ton aller Ausgänge etwa 1 Sekunde aussetzen.';

  @override
  String outputModeHold(String mode) {
    return '2 s halten: Auf $mode stellen';
  }

  @override
  String bridgeCardTitle(int a, int b) {
    return 'Brücke Aus $a + $b';
  }

  @override
  String bridgeCardOff(String a, String b) {
    return 'Stereo · $a und $b getrennt';
  }

  @override
  String bridgeCardParallel(String a, String b) {
    return 'parallel · $a und $b führen dasselbe Signal';
  }

  @override
  String bridgeCardOn(String a, String b) {
    return 'gebrückt · $a und $b zusammen';
  }

  @override
  String get bridgeCardNote =>
      'So speichert es der Amp, die Bedeutung ist abgeleitet und noch nicht am Amp geprüft. Umschalten geht nur am Amp.';

  @override
  String get fieldPrepared => 'vorbereitet, noch nicht gesendet';

  @override
  String get limiterOfflineHint =>
      'Offline fragt die App hier nicht nach. Die Abfragen (Ausschalten, über die Lautsprecher-Grenze anheben) kommen beim Senden im Abgleich.';

  @override
  String get outputOfflineHint =>
      'Offline fragt die App hier nicht nach. Die Abfrage zum Ausgangsmodus kommt beim Senden im Abgleich.';

  @override
  String syncDangerOutputMode(String channel) {
    return '$channel: Der Ausgangsmodus ändert sich. Der Amp ändert dabei die Verstärkung dieses Ausgangs; Pegel und Schutz müssen zu den angeschlossenen Lautsprechern passen.';
  }

  @override
  String get problemResendOutputMode =>
      'Erneut senden ändert den Ausgangsmodus: der Amp ändert dabei die Verstärkung dieses Ausgangs.';

  @override
  String get liveSwitchOffline => 'Offline: Die Show ändert sich, nichts wird gesendet.';

  @override
  String liveInspectorBands(int count, String list) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Band $list',
      one: 'Band $list',
      zero: 'keine Bänder',
    );
    return '$_temp0';
  }

  @override
  String liveChannelCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Kanäle',
      one: '1 Kanal',
    );
    return '$_temp0';
  }

  @override
  String get liveSceneNoChange => 'unverändert';

  @override
  String liveInspectorBand(int slot) {
    return 'Band $slot';
  }

  @override
  String liveSceneChanges(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Änderungen',
      one: '1 Änderung',
    );
    return '$_temp0';
  }

  @override
  String liveLimitingMember(String value) {
    return 'Limiter greift · $value';
  }

  @override
  String liveMutedOf(int muted, int total) {
    return '$muted von $total stumm';
  }

  @override
  String get liveNoActiveScene => 'keine Szene aktiv';

  @override
  String liveAmpsOk(int ok, int total) {
    return '$ok von $total Amps ok';
  }

  @override
  String get liveSceneLabel => 'Szene';

  @override
  String sceneDiffValues(int count, int amps) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Werte',
      one: '1 Wert',
    );
    String _temp1 = intl.Intl.pluralLogic(
      amps,
      locale: localeName,
      other: '$amps Amps',
      one: '1 Amp',
    );
    return '$_temp0 in $_temp1 anders';
  }

  @override
  String liveSwitchHold(String name) {
    return '2 s halten: „$name“ abrufen';
  }

  @override
  String liveSceneSince(String time) {
    return 'seit $time';
  }

  @override
  String get sceneDiffNone => 'wie jetzt';

  @override
  String liveSwitchSkipped(int count, String names) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$names sind offline und werden übersprungen.',
      one: '$names ist offline und wird übersprungen.',
    );
    return '$_temp0';
  }

  @override
  String get liveSwitchTitle => 'Szene wechseln';

  @override
  String liveGroupsSubtitle(int groups, int channels) {
    String _temp0 = intl.Intl.pluralLogic(
      groups,
      locale: localeName,
      other: '$groups Gruppen',
      one: '1 Gruppe',
    );
    String _temp1 = intl.Intl.pluralLogic(
      channels,
      locale: localeName,
      other: '$channels Kanäle',
      one: '1 Kanal',
    );
    return '$_temp0 · $_temp1';
  }

  @override
  String sceneDiffGroupLevels(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Gruppenpegel anders',
      one: '1 Gruppenpegel anders',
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
      other: '$count Gruppen anders',
      one: '1 Gruppe anders',
    );
    return '$_temp0';
  }

  @override
  String liveSwitchImport(String names) {
    return '$names: komplette Übertragung, weil der Speicherplatz nicht passt. Der Ton kann etwa 1 Sekunde aussetzen.';
  }

  @override
  String get liveFaderScale => 'Pegel dB';

  @override
  String get liveSwitchViaSlots => 'Abruf über die Speicherplätze im Amp.';

  @override
  String get liveSceneSwitch => 'Szene wechseln …';

  @override
  String sceneDangerLimiter(String place, String kind, String from, String to) {
    return '$place: Der $kind steigt von $from auf $to. Der Lautsprecher ist dann weniger geschützt.';
  }

  @override
  String get pvLevel => 'Pegel';

  @override
  String sceneDangerHighPass(String place) {
    return '$place: Der Hochpass fällt weg. Der Lautsprecher bekommt dann auch tiefste Frequenzen.';
  }

  @override
  String scenesSubtitle(int scenes, int amps) {
    String _temp0 = intl.Intl.pluralLogic(
      scenes,
      locale: localeName,
      other: '$scenes Szenen',
      one: '1 Szene',
      zero: 'keine Szenen',
    );
    String _temp1 = intl.Intl.pluralLogic(
      amps,
      locale: localeName,
      other: '$amps Amps',
      one: '1 Amp',
    );
    return '$_temp0 · $_temp1';
  }

  @override
  String get sceneRecallNothing => 'Nichts ändert sich: Die Amps haben schon diesen Stand.';

  @override
  String get pvMute => 'Stumm';

  @override
  String sceneResultRecalledChecked(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Amps',
      one: '1 Amp',
      zero: 'keinem Amp',
    );
    return '„$name“ abgerufen und geprüft in $_temp0';
  }

  @override
  String get sceneColScene => 'Szene';

  @override
  String sceneAmpsMissing(int count, String names) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$names fehlen',
      one: '$names fehlt',
    );
    return '$_temp0';
  }

  @override
  String get sceneColSaved => 'Gespeichert';

  @override
  String sceneRecallMore(int count) {
    return '+ $count weitere';
  }

  @override
  String get pvLowPass => 'Tiefpass';

  @override
  String pvMatrix(int input) {
    return 'Matrix In $input';
  }

  @override
  String sceneDangerLimiterOff(String place, String kind) {
    return '$place: Der $kind wird ausgeschaltet. Der Lautsprecher ist dann nicht mehr geschützt.';
  }

  @override
  String get pvInverted => 'invertiert';

  @override
  String get sceneRecallGroups => 'Gruppen';

  @override
  String get sceneColSlot => 'Platz';

  @override
  String sceneDiffValuesShort(int count, int amps) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Werte',
      one: '1 Wert',
    );
    String _temp1 = intl.Intl.pluralLogic(
      amps,
      locale: localeName,
      other: '$amps Amps',
      one: '1 Amp',
    );
    return '$_temp0 in $_temp1';
  }

  @override
  String get pvDelay => 'Laufzeit';

  @override
  String sceneFreeSlots(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Speicherplätze frei',
      one: '1 Speicherplatz frei',
      zero: 'Kein Speicherplatz frei',
    );
    return '$_temp0';
  }

  @override
  String get pvNormal => 'normal';

  @override
  String get sceneHoldRecall => '2 s halten: Abrufen';

  @override
  String get pvPeakLimiter => 'Peak-Limiter';

  @override
  String get sceneRecallValues => 'Einzelwerte';

  @override
  String sceneDiffGroupsShort(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Gruppen',
      one: '1 Gruppe',
    );
    return '$_temp0';
  }

  @override
  String sceneDiffGroupLevelsShort(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Gruppenpegel',
      one: '1 Gruppenpegel',
    );
    return '$_temp0';
  }

  @override
  String sceneChangesSinceRecall(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Änderungen seit Abruf',
      one: '1 Änderung seit Abruf',
    );
    return '$_temp0';
  }

  @override
  String sceneRecallChanges(String what) {
    return 'Ändert $what. Alles andere bleibt, wie es ist.';
  }

  @override
  String sceneRecallSkipped(int count, String names) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$names sind offline und werden übersprungen. Sie behalten ihren Stand.',
      one: '$names ist offline und wird übersprungen. Er behält seinen Stand.',
    );
    return '$_temp0';
  }

  @override
  String get pvRmsLimiter => 'RMS-Limiter';

  @override
  String sceneInAmps(int count, int total) {
    return '$count von $total';
  }

  @override
  String pvPeq(int slot) {
    return 'PEQ $slot';
  }

  @override
  String sceneResultSkippedAmp(String name) {
    return '$name offline, übersprungen';
  }

  @override
  String get sceneColDiff => 'Unterschied zu jetzt';

  @override
  String get pvPolarity => 'Polarität';

  @override
  String get pvGate => 'Gate';

  @override
  String get sceneColAmps => 'In den Amps';

  @override
  String get sceneDiffNoneShort => 'keine';

  @override
  String get pvHighPass => 'Hochpass';

  @override
  String get ampAddIpIntro =>
      'Für Amps, die die Suche nicht findet, z. B. in einem anderen Netzwerk.';

  @override
  String get ampAddIpLabel => 'IP-Adresse';

  @override
  String get ampAddIpCheck => 'Prüfen';

  @override
  String get ampAddIpChecking => 'Frage den Amp …';

  @override
  String ampAddIpAnswers(String firmware, int inputs, int outputs) {
    return 'Antwortet · Firmware $firmware · $inputs Ein- und $outputs Ausgänge';
  }

  @override
  String ampAddIpAnswersShort(String firmware) {
    return 'Antwortet · Firmware $firmware';
  }

  @override
  String get ampAddIpNoAnswer => 'Antwortet nicht. Kabel, Netzwerk und Adresse prüfen.';

  @override
  String get ampAddIpAnywayNote =>
      'Du kannst ihn trotzdem hinzufügen. Die App verbindet sich, sobald der Amp antwortet.';

  @override
  String get ampAddIpAnyway => 'Trotzdem hinzufügen';

  @override
  String get ampAddIpInShow => 'Diese Adresse ist schon in der Show.';

  @override
  String get ampRemoveIntro => 'Am Amp ändert sich nichts, er spielt weiter. Die Show verliert:';

  @override
  String ampRemoveChannels(int count) {
    return 'Alle $count Ein- und $count Ausgänge mit ihren Namen und vorbereiteten Werten';
  }

  @override
  String ampRemoveGroupFirst(String group, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Kanäle',
      one: '1 Kanal',
    );
    return '$group verliert $_temp0';
  }

  @override
  String ampRemoveGroupMore(String group, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Kanäle',
      one: '1 Kanal',
    );
    return '$group $_temp0';
  }

  @override
  String ampRemoveGroups(String list) {
    return 'Gruppen: $list';
  }

  @override
  String ampRemoveScenes(String amp) {
    return 'Szenen: $amp ist danach in keiner Szene mehr';
  }

  @override
  String ampRemoveUndo(String shortcut) {
    return 'Rückgängig geht mit $shortcut.';
  }

  @override
  String get settingsSubtitleComputer => 'gelten für diesen Computer';

  @override
  String get settingsSubtitleIpad => 'gelten für dieses iPad';

  @override
  String get settingsGeneral => 'Allgemein';

  @override
  String languageSystemCurrent(String language) {
    return 'Wie System ($language)';
  }

  @override
  String get settingsKeepScreenOn => 'Bildschirm anlassen, solange eine Show offen ist';

  @override
  String get settingsAmpNetwork => 'Netzwerk für die Amps';

  @override
  String get settingsAmpNetworkAuto => 'Automatisch (alle)';

  @override
  String get settingsAmpNetworkAutoShort => 'Automatisch';

  @override
  String settingsAmpNetworkFound(String list) {
    return 'Gefunden: $list';
  }

  @override
  String get settingsAmpNetworkNone => 'Keine Netzwerkverbindung gefunden';

  @override
  String settingsAmpNetworkMissing(String name) {
    return '$name ist nicht verbunden. Gesucht wird nur unter manuellen IP-Adressen.';
  }

  @override
  String settingsAmpNetworkNotConnected(String name) {
    return '$name (nicht verbunden)';
  }

  @override
  String get netKindWifi => 'WLAN';

  @override
  String get netKindEthernet => 'Ethernet';

  @override
  String get settingsLockSection => 'Bediensperre';

  @override
  String get settingsOperateAllowed => 'Betrieb erlaubt';

  @override
  String get settingsOperateAllowedHint =>
      'Alles andere ist im Betrieb nur zu sehen. Umschalten oben mit dem Schloss.';

  @override
  String get settingsOperateAllowedValue => 'Pegel · Stumm · Szenen abrufen';

  @override
  String get settingsUnlock => 'Entsperren';

  @override
  String get settingsUnlockHint => 'Gilt für Betrieb und Gesperrt';

  @override
  String get settingsUnlockValue => '2 s halten';

  @override
  String get settingsSendSafety => 'Sicherheit beim Senden';

  @override
  String get settingsFirMuteHint => 'Empfohlen. Verhindert Knacken während der Übertragung.';

  @override
  String get settingsShowUnconfirmedConfirm =>
      'Diese Funktionen sind noch nicht am Amp geprüft. Sie können sich dort anders verhalten als hier gezeigt. Sie sind mit dem violetten ? markiert.';

  @override
  String get settingsShowUnconfirmedOn => 'Zeigen';

  @override
  String get settingsSpeakerPresets => 'Lautsprecher-Presets';

  @override
  String get settingsLibrary => 'Bibliothek';

  @override
  String settingsLibraryCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Presets',
      one: '1 Preset',
    );
    return '$_temp0';
  }

  @override
  String get settingsTransfer => 'Übertragen';

  @override
  String get settingsExport => 'Exportieren …';

  @override
  String get settingsImport => 'Importieren …';

  @override
  String get settingsExportEmpty => 'Die Bibliothek ist leer';

  @override
  String settingsExported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Presets exportiert',
      one: '1 Preset exportiert',
    );
    return '$_temp0';
  }

  @override
  String settingsImported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Presets importiert',
      one: '1 Preset importiert',
      zero: 'Keine neuen Presets',
    );
    return '$_temp0';
  }

  @override
  String settingsImportedKnown(int count) {
    return '$count schon vorhanden';
  }

  @override
  String settingsImportedRenamed(int count) {
    return '$count mit neuem Namen, weil der Name schon vergeben war';
  }

  @override
  String get settingsImportBadFile => 'Diese Datei ist keine Preset-Bibliothek.';

  @override
  String get settingsExportFailed => 'Die Datei konnte nicht gespeichert werden.';

  @override
  String get settingsDiagnosticsFile => 'Diagnosedatei';

  @override
  String get settingsDiagnosticsFileHint =>
      'Für den Support. Enthält Protokoll und Amp-Zustände, keine Shows.';

  @override
  String get settingsSave => 'Speichern …';

  @override
  String get settingsLog => 'Protokoll';

  @override
  String get settingsCopy => 'Kopieren';

  @override
  String get settingsApp => 'App';

  @override
  String get settingsAbout => 'Über die App';

  @override
  String settingsAboutValue(String version) {
    return 'Version $version · Lizenzen';
  }

  @override
  String get presetLibraryManageTitle => 'Lautsprecher-Presets';

  @override
  String get outputModeUnverified =>
      'Nur Low-Z ist belegt. 70 V und 100 V sind noch nicht am Amp geprüft.';

  @override
  String get outputMeasuredInfo =>
      'Geschätzt aus Spannung und Strom. Musik und Resonanzen bewegen den Wert, erst deutliche Abweichungen werden orange.';

  @override
  String get peakLimiterUnchecked => 'Peak-Limiter nicht geprüft';

  @override
  String get groupRelativeInfo =>
      'Relativ: Der Regler bewegt alle Kanäle um denselben Schritt, ihre Abstände bleiben.';

  @override
  String get keyCtrl => 'Strg';

  @override
  String get keyShift => 'Umschalt';

  @override
  String outputModeTooHigh(String volts) {
    return 'Dieser Amp liefert höchstens $volts Vrms, das reicht dafür nicht.';
  }

  @override
  String undoDangerTitle(String what) {
    return '$what rückgängig machen?';
  }

  @override
  String redoDangerTitle(String what) {
    return '$what wiederholen?';
  }

  @override
  String get undoDangerHold => '2 s halten: Rückgängig';

  @override
  String get redoDangerHold => '2 s halten: Wiederholen';

  @override
  String undoDangerFirOff(String channel) {
    return '$channel: Der aktive FIR fällt weg, samt Schutzfilterung, falls er eine enthält.';
  }

  @override
  String get undoWhatRemoveAmp => 'Amp entfernen';

  @override
  String get undoWhatPaste => 'Kanal-Werte einfügen';

  @override
  String get undoWhatDeleteGroup => 'Gruppe löschen';

  @override
  String get undoWhatRemoveChannel => 'Kanal entfernen';

  @override
  String get eqReset => 'PEQ zurücksetzen';

  @override
  String eqResetDone(String channel) {
    return 'PEQ von $channel zurückgesetzt';
  }

  @override
  String get eqFileOpen => 'EQ aus Datei öffnen …';

  @override
  String get eqFileSave => 'EQ als Datei speichern …';

  @override
  String get eqFileSaved => 'EQ als Datei gespeichert';

  @override
  String get eqFileBad => 'Diese Datei ist kein EQ dieser App.';

  @override
  String get eqAsFir => 'EQ als FIR übernehmen …';

  @override
  String eqAsFirTitle(String channel) {
    return 'EQ von $channel als FIR übernehmen';
  }

  @override
  String get eqAsFirLinear => 'Linearphasig';

  @override
  String get eqAsFirLikeEq => 'Wie der EQ';

  @override
  String get eqAsFirPhaseTip =>
      'Linearphasig: ändert nur den Pegel und verschiebt die Phase nicht, spielt dafür 5,33 ms später. Wie der EQ: gleicher Pegel und gleiche Phase wie die Bänder, ohne zusätzliche Verzögerung.';

  @override
  String eqAsFirGraph(String channel) {
    return 'FIR aus dem EQ von $channel, berechnet';
  }

  @override
  String eqAsFirGood(String db) {
    return 'Folgt dem EQ auf $db dB genau (berechnet)';
  }

  @override
  String eqAsFirBad(String db, String freq) {
    return 'Bis zu $db dB daneben bei $freq: 512 Taps reichen für so tiefe oder schmale Bänder nicht. Lass sie besser im EQ.';
  }

  @override
  String get eqAsFirNothingChosen => 'Wähle mindestens ein Band.';

  @override
  String get eqAsFirNoBands => 'Es ist kein Band an, das in einen FIR könnte.';

  @override
  String get eqAsFirDoubled => 'Die Bänder bleiben im EQ an und wirken dann doppelt.';

  @override
  String eqAsFirReplaces(String name) {
    return 'Ersetzt den geladenen FIR „$name“.';
  }

  @override
  String get eqAsFirBandsOff => 'Diese Bänder im EQ ausschalten';

  @override
  String eqAsFirDelayOthers(String ms) {
    return 'Andere Ausgänge dieses Amps um $ms ms verzögern';
  }

  @override
  String eqAsFirDelayTip(String ms) {
    return 'Dieser Ausgang spielt danach $ms ms später. Mit der Verzögerung bleiben alle Ausgänge des Amps zusammen. Ausgänge anderer Amps ändern sich nicht.';
  }

  @override
  String get eqAsFirSending => 'Wird gesendet …';

  @override
  String get eqAsFirDone => 'EQ als FIR geladen und bestätigt';

  @override
  String get eqAsFirUnavailable => 'Gerade nicht möglich, nichts wurde gesendet';

  @override
  String get eqAsFirFailed => 'Der Amp hat den FIR nicht bestätigt. Der EQ ist unverändert.';

  @override
  String get eqAsFirPartly =>
      'Der FIR ist geladen, aber nicht jede Änderung wurde bestätigt. Prüfe FIR und EQ dieses Ausgangs.';

  @override
  String get firSaveFile => 'Als Datei speichern …';

  @override
  String get firSaved => 'FIR als Datei gespeichert';

  @override
  String get undoWhatEqAsFir => 'EQ als FIR';

  @override
  String presetWithLevel(String db) {
    return 'Pegel mitnehmen ($db dB)';
  }

  @override
  String presetWithDelay(String ms) {
    return 'Delay mitnehmen ($ms ms)';
  }

  @override
  String presetWithPolarity(String state) {
    return 'Polarität mitnehmen ($state)';
  }

  @override
  String get presetStartValuesTip =>
      'Pegel, Delay und Polarität sind Startwerte: Beim Anwenden werden sie gesendet, danach bleiben sie frei für den Ort.';

  @override
  String presetSumLevel(String db) {
    return 'Pegel $db dB';
  }

  @override
  String presetSumDelay(String ms) {
    return 'Delay $ms ms';
  }

  @override
  String presetLevelRises(String now, String next) {
    return 'Der Pegel steigt von $now auf $next dB.';
  }

  @override
  String get menuBarShow => 'Show';

  @override
  String get menuBarEdit => 'Bearbeiten';

  @override
  String get menuBarView => 'Ansicht';

  @override
  String get menuBarAmp => 'Amp';

  @override
  String get menuBarControl => 'Steuerung';

  @override
  String get menuBarWindow => 'Fenster';

  @override
  String get menuBarHelp => 'Hilfe';

  @override
  String get menuAboutApp => 'Über Open DSP Controller';

  @override
  String get menuSettingsItem => 'Einstellungen …';

  @override
  String get menuBarOpenShow => 'Show öffnen …';

  @override
  String get menuBarSaveAs => 'Speichern unter …';

  @override
  String get menuBarDifferences => 'Unterschiede ansehen …';

  @override
  String get menuBarQuit => 'Beenden';

  @override
  String get menuBarUndo => 'Widerrufen';

  @override
  String get menuBarRedo => 'Wiederholen';

  @override
  String get menuBarCut => 'Ausschneiden';

  @override
  String get menuBarCopy => 'Kopieren';

  @override
  String get menuBarPaste => 'Einfügen';

  @override
  String get menuBarSelectAll => 'Alles auswählen';

  @override
  String get menuBarCopyChannel => 'Kanal-Werte kopieren';

  @override
  String get menuBarPasteChannel => 'Kanal-Werte einfügen …';

  @override
  String get menuBarSidebar => 'Seitenleiste';

  @override
  String get menuBarInspector => 'Inspector';

  @override
  String get menuBarLog => 'Protokoll';

  @override
  String get menuBarProblems => 'Probleme';

  @override
  String get menuBarFullScreen => 'Vollbild';

  @override
  String get menuBarFindAmps => 'Amps im Netzwerk suchen …';

  @override
  String get menuBarAddIp => 'Per IP-Adresse hinzufügen …';

  @override
  String get menuBarReadAgain => 'Vom Amp neu lesen';

  @override
  String get menuBarNetwork => 'Netzwerk ändern …';

  @override
  String get menuBarImportSd => '.sd-Datei importieren …';

  @override
  String get menuBarExportSd => '.sd-Datei exportieren …';

  @override
  String get menuBarSlots => 'Speicherplätze im Amp …';

  @override
  String get menuBarAssign => 'Anderen Amp zuordnen …';

  @override
  String get menuBarMuteAll => 'Alle stummschalten …';

  @override
  String get menuBarRestoreMutes => 'Stummschaltung wiederherstellen …';

  @override
  String get menuBarRecall => 'Szene abrufen';

  @override
  String menuBarRecallItem(String name) {
    return '$name …';
  }

  @override
  String get menuBarUpdateScene => 'Aktive Szene aktualisieren …';

  @override
  String get menuBarNewScene => 'Neue Szene …';

  @override
  String get menuBarLocked => 'Gesperrt (nur ansehen)';

  @override
  String get menuBarDiagnostics => 'Diagnosedatei speichern';

  @override
  String get menuBarLicences => 'Lizenzen';

  @override
  String get showAllSaved => 'Alles ist gespeichert';

  @override
  String get restoreMutesTitle => 'Stummschaltung wiederherstellen?';

  @override
  String get showVersionsMenu => 'Ältere Stände …';

  @override
  String showVersionsTitle(String name) {
    return 'Ältere Stände von $name';
  }

  @override
  String get showVersionsTip =>
      'Beim Speichern hebt die App den vorherigen Stand auf, höchstens alle 10 Minuten: die letzten 20, davor einen pro Tag für 30 Tage.';

  @override
  String get showVersionsNone => 'Noch kein älterer Stand.';

  @override
  String get showVersionsOffline =>
      'Die Show öffnet offline mit diesem Stand. An den Amps ändert sich nichts, und der jetzige Stand bleibt erhalten.';

  @override
  String get showVersionsOpen => 'Diesen Stand öffnen';

  @override
  String get evShowRestored => 'Älterer Stand der Show geöffnet';

  @override
  String get settingsShows => 'Shows';

  @override
  String get settingsAllShows => 'Alle Shows';

  @override
  String get settingsAllShowsTip =>
      'Alle Shows in einer Datei, als Sicherung oder für einen anderen Computer. Beim Importieren kommen die Shows dazu, die noch fehlen, ersetzt wird keine.';

  @override
  String settingsShowsExported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Shows exportiert',
      one: '1 Show exportiert',
    );
    return '$_temp0';
  }

  @override
  String settingsShowsImported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Shows importiert',
      one: '1 Show importiert',
      zero: 'Keine neuen Shows',
    );
    return '$_temp0';
  }

  @override
  String settingsShowsUnreadable(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Shows waren nicht lesbar',
      one: '1 Show war nicht lesbar',
    );
    return '$_temp0';
  }

  @override
  String get settingsShowsBadFile => 'Das ist keine Datei mit allen Shows.';

  @override
  String limiterReducingShort(String value) {
    return 'Limiter · $value';
  }

  @override
  String get eqLarge => 'Kurve groß';

  @override
  String get eqLargeTip =>
      'Die Kurve füllt die Seite. Die Liste klappt zu einer Zeile ein, ein zweiter Klick holt sie zurück.';

  @override
  String get eqDividerTip => 'Ziehen: Höhe der Kurve · Doppelklick: Standardhöhe';

  @override
  String get eqDividerSemantics => 'Höhe der Kurve';

  @override
  String get eqPhaseOverlay => 'Phase einblenden';

  @override
  String get eqPhaseOverlayOn => 'Phase eingeblendet';

  @override
  String get eqPhaseOverlayTip =>
      'Zeichnet die Phase dieser Kurve darüber, ±180° rechts. Ohne Delay, Polarität und FIR; den ganzen Weg zeigt „Phase“.';

  @override
  String get legendPhase => 'Phase (rechte Achse)';

  @override
  String get xoPhase => 'Phase der Weiche korrigieren …';

  @override
  String get xoPhaseTitle => 'Phase der Weiche korrigieren';

  @override
  String get xoPhaseTip =>
      'Hochpass und Tiefpass verschieben die Phase. Ein FIR auf jedem Weg nimmt das zurück, Steilheit und Pegel bleiben. Die Filter bleiben im EQ an. Nach einer Änderung der Weiche neu korrigieren.';

  @override
  String get xoPhaseNoFilters => 'Bei keinem Ausgang ist ein Hochpass oder Tiefpass an.';

  @override
  String xoPhaseOthers(int count) {
    return 'Andere Amps ($count Ausgänge)';
  }

  @override
  String xoPhaseMorePairs(int count) {
    return 'Dazu $count weitere Paare.';
  }

  @override
  String get xoPhaseLatency => 'Latenz';

  @override
  String xoPhaseShort(String ms) {
    return 'Kurz · $ms ms';
  }

  @override
  String xoPhaseLong(String ms) {
    return 'Lang · $ms ms';
  }

  @override
  String get xoPhaseLatencyTip =>
      'So viel später spielt danach alles. Kurz reicht ab etwa 150 Hz, lang ab etwa 80 Hz (24 dB/Okt). Steilere Weichen brauchen höhere Frequenzen.';

  @override
  String xoPhaseLeft(String deg) {
    return '±$deg° Rest';
  }

  @override
  String get xoPhaseNotChosen => 'ohne Korrektur';

  @override
  String get xoPhaseLocked => 'Preset gesperrt';

  @override
  String xoPhaseGraphCaption(String channel) {
    return 'Weichenphase von $channel: korrigiert (Linie) und vorher (gestrichelt), berechnet';
  }

  @override
  String get xoPhaseNothingChosen => 'Wähle mindestens einen Filter.';

  @override
  String xoPhaseTooLow(String deg, String freq, String db) {
    return 'Bis $deg° Rest bei $freq, Pegel bis $db dB daneben: 512 Taps reichen für einen so tiefen oder steilen Filter nicht.';
  }

  @override
  String get xoPhaseTryLong => 'Die lange Latenz reicht tiefer.';

  @override
  String xoPhaseCancels(String low, String high, String freq, String db) {
    return '$low und $high arbeiten bei $freq danach gegeneinander ($db dB). Korrigiere beide Wege oder prüfe die Polarität.';
  }

  @override
  String xoPhaseRises(String low, String high, String db, String freq) {
    return '$low und $high werden zusammen bei $freq um $db dB lauter. Linkwitz-Riley addiert sich glatt.';
  }

  @override
  String get xoPhaseInPhase => 'Die Wege sind an der Trennung in Phase (berechnet)';

  @override
  String xoPhaseReplaces(String channel, String name) {
    return '$channel: ersetzt den geladenen FIR „$name“.';
  }

  @override
  String xoPhaseDelayRange(String names) {
    return 'Das Delay reicht nicht mehr: $names. Ohne „Timing beibehalten“ geht das Laden.';
  }

  @override
  String xoPhaseUnreachable(String names, String ms) {
    return '$names: nimmt gerade keine Änderungen an und spielt danach $ms ms zu früh.';
  }

  @override
  String get xoPhaseTiming => 'Timing aller Ausgänge beibehalten';

  @override
  String xoPhaseTimingCount(int count) {
    return 'Timing aller Ausgänge beibehalten (mehr Delay auf $count)';
  }

  @override
  String xoPhaseTimingTip(String ms) {
    return 'Die FIR spielen später. Die anderen Ausgänge aller Amps der Show bekommen so viel Delay dazu, dass die ganze Anlage $ms ms später spielt und zusammenbleibt.';
  }

  @override
  String get xoPhaseMute => 'Korrigierte Ausgänge während der Übertragung stummschalten';

  @override
  String get xoPhaseDone => 'Phasenkorrektur geladen und bestätigt';

  @override
  String get xoPhaseReverted =>
      'Ein Amp hat die Änderung nicht bestätigt. Alles ist wieder wie vorher.';

  @override
  String get xoPhaseInconsistent =>
      'Nicht jede Änderung wurde bestätigt. Prüfe FIR, Delay und Mute der Ausgänge.';

  @override
  String get undoWhatCrossoverPhase => 'Weichenphase';
}
