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
  String get paramChangedOnDevice => 'am Amp geändert';

  @override
  String get unconfirmedFunction =>
      'Nicht bestätigte Funktion: noch nicht an einem echten Amp geprüft';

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
  String get settingsFunctions => 'Funktionen';

  @override
  String get settingsShowUnconfirmed => 'Nicht bestätigte Funktionen anzeigen';

  @override
  String get settingsShowUnconfirmedHint =>
      'Zum Beispiel den Dynamic-EQ-Editor. Standardmäßig aus.';

  @override
  String get settingsFirMute => 'Kanal beim Laden eines FIR stummschalten';

  @override
  String get settingsLegacyConversion => 'Dateien der älteren Plattform auf der neueren';

  @override
  String get conversionFirmware => 'Firmware konvertiert';

  @override
  String get conversionLiteral => 'Werte wörtlich übernehmen';

  @override
  String get settingsDiagnostics => 'Diagnose';

  @override
  String get settingsCopyLog => 'Ereignisprotokoll kopieren';

  @override
  String get logCopied => 'Ereignisprotokoll kopiert';

  @override
  String get settingsAboutLicences => 'Über und Lizenzen';

  @override
  String get settingsStoredLocally =>
      'Einstellungen werden auf diesem Computer bzw. iPad gespeichert und bleiben nach dem Beenden erhalten.';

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
  String get eventLogTitle => 'Protokoll';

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
  String get discoveryNetOnline => 'Netz online';

  @override
  String get discoveryNetOffline => 'Netz offline';

  @override
  String get discoveryIpProblem => 'IP-Konfiguration prüfen';

  @override
  String get discoveryIpProblemHint =>
      'Der Amp meldet ein Problem mit seiner IP-Adresse (z. B. link-lokale Adresse oder anderes Subnetz). Die App versucht trotzdem, ihn zu öffnen; ein Amp der neueren Plattform kann mit „Netzwerk einrichten“ eine neue Einstellung bekommen.';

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
  String get colChannel => 'K';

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
  String get colLoad => 'Ω gesch.';

  @override
  String get colTemp => 'Temp';

  @override
  String get colStatus => 'Status';

  @override
  String get colVolume => 'Pegel';

  @override
  String get colMute => 'M';

  @override
  String get loadEstimateHint => 'Lastschätzung V/A, nur über 0,1 A; nicht bestätigt';

  @override
  String get tempUnitHint => 'Einheit auf Hardware nicht bestätigt';

  @override
  String get grHint => 'Pegelreduktion des Limiters in dB (0 = keine)';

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
  String gainClass(int value) {
    return 'Klasse G$value';
  }

  @override
  String ioLayout(int inputs, int outputs) {
    return '$inputs ein / $outputs aus';
  }

  @override
  String sceneLabel(String name) {
    return 'Szene „$name“';
  }

  @override
  String psuTemp(String value) {
    return 'Netzteil $value°';
  }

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
  String get connectingBody => 'Zustand des Amps wird gelesen (nur lesend)…';

  @override
  String offlineSince(String time) {
    return 'offline seit $time';
  }

  @override
  String get retry => 'Erneut versuchen';

  @override
  String get evWriteConfirmed => 'Bestätigt';

  @override
  String get evWriteDeviating => 'Amp hat einen anderen Wert behalten';

  @override
  String get evWriteFailed => 'Nicht bestätigt';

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
  String get openWorkspace => 'Kanalansicht öffnen';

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
  String get priorityTitle => 'Prioritätskette';

  @override
  String get priorityFirst => 'Erste';

  @override
  String get prioritySecond => 'Zweite';

  @override
  String get priorityBackup => 'Reserve';

  @override
  String get priorityThreshold => 'Umschalten unter';

  @override
  String priorityFlow(String first, String second, String backup, String threshold) {
    return '$first → $second → $backup · umschalten unter $threshold dB';
  }

  @override
  String get priorityThresholdHint => 'Einheit dB angenommen, auf Hardware nicht bestätigt';

  @override
  String get gainMatchTitle => 'Pegelanpassung je Quelle';

  @override
  String gainMatchSemantics(String source, String field) {
    return '$source $field';
  }

  @override
  String get importHint =>
      'Name, Quelle, Prioritäten und Pegelanpassung haben keinen bekannten Einzelbefehl. Sie werden als vollständiger geprüfter Import gesendet (Workaround): Der Amp ist dabei etwa eine Sekunde gesperrt, aktive Peak-Limiter gelten danach als ungeprüft.';

  @override
  String get readOnlyPriorities =>
      'Diese Plattform übernimmt die Prioritätskette nicht aus einem Import, und ein Einzelbefehl ist nicht bekannt. Sie wird deshalb nur angezeigt.';

  @override
  String get matrixHint =>
      'Jedes Feld ist ein Weg von einem Eingang zu einem Ausgang. Feld wählen zum Einstellen, Doppelklick oder langes Drücken schaltet den Weg an oder aus. Die Werte liegen im Amp beim jeweiligen Ausgang.';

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
  String stepDown(String step) {
    return '−$step dB';
  }

  @override
  String stepUp(String step) {
    return '+$step dB';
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
  String get undoFailed => 'Rückgängig wurde vom Amp nicht bestätigt';

  @override
  String get blockSource => 'Quelle';

  @override
  String get blockMatrix => 'Matrix';

  @override
  String get blockHpLp => 'HP / LP';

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
  String get chainFirActive => 'aktiv';

  @override
  String get chainFirBypassed => 'umgangen';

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
  String get startSubtitle => 'Neue Show beginnen oder eine frühere öffnen.';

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
  String ampLocationSemantics(String location) {
    return 'Ort, $location. Doppelklick oder lange drücken zum Bearbeiten.';
  }

  @override
  String get addLocation => 'Ort hinzufügen';

  @override
  String get nextStep => 'Nächster Schritt';

  @override
  String nextStepSemantics(String text) {
    return 'Nächster Schritt: $text';
  }

  @override
  String get nextStepDismiss => 'Hinweis ausblenden';

  @override
  String get hintFindAmps => 'füge die Amps dieser Show hinzu.';

  @override
  String get hintNameAmps => 'gib deinen Amps Namen. Doppelklick auf einen Namen benennt ihn um.';

  @override
  String get hintAddLocations => 'notiere, wo jeder Amp steht: „…“ › „Standort ändern …“.';

  @override
  String get hintNameOutputs =>
      'benenne die Ausgänge, zum Beispiel „Sub L“. Doppelklick auf einen Kanalnamen.';

  @override
  String get settingsNextStepHints => 'Hinweise zum nächsten Schritt zeigen';

  @override
  String get settingsNextStepHintsHint => 'Eine Zeile unten im Arbeitsbereich';

  @override
  String get settingsHostsInShow =>
      'Manuelle IPs gehören zur geöffneten Show (+ in der Seitenleiste).';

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
      'Ein anderes Programm auf diesem Rechner nutzt den Steuer-Port (UDP 45454) schon, oft die Software des Herstellers oder ein zweites Fenster dieser App.';

  @override
  String get problemNetPortInUseAction =>
      'Beende das andere Programm und tippe dann auf Erneut versuchen.';

  @override
  String get problemNetBindFailedTitle => 'Netzwerk konnte nicht geöffnet werden';

  @override
  String get problemNetBindFailedCause =>
      'Das Betriebssystem hat die Netzwerkverbindung zu den Amps nicht geöffnet.';

  @override
  String get problemNetBindFailedAction =>
      'Prüfe, ob ein Netzwerk verbunden ist, und tippe auf Erneut versuchen. Passiert es wieder, speichere eine Diagnosedatei und schicke sie an den Support.';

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
      'Tippe auf Erneut versuchen, um das Netzwerk neu zu öffnen. Deine Show bleibt offen.';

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
      'Gib dem Amp eine Adresse, die zum Netzwerk passt: auf seiner Amp-Seite (Netzwerk) oder, wenn er sich nicht öffnen lässt, mit „Netzwerk einrichten“ in der Suche (neuere Plattform).';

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
      'Prüfe Strom, Kabel und IP-Adresse und tippe dann auf Erneut versuchen.';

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
  String get problemDevClassMismatchTitle => 'Leistungsklasse passt nicht';

  @override
  String get problemDevClassMismatchCause =>
      'Die Leistungsklasse des Amps weicht von der in der Show oder im Preset ab. Limiter- und Gain-Werte passen eventuell nicht.';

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
      'Tippe auf Erneut versuchen. Bleibt es, speichere eine Diagnosedatei und schicke sie an den Support.';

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
  String get problemWriteDeviatingTitle => 'Amp hat anderen Wert';

  @override
  String get problemWriteDeviatingCause =>
      'Nach der Änderung meldet der Amp einen anderen Wert als den gesetzten. Der Amp rundet den Wert vielleicht oder lehnt ihn ab.';

  @override
  String get problemWriteDeviatingAction =>
      'Vergleiche die Werte unten. Setze den Wert erneut oder übernimm den Wert des Amps.';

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
      'Diese Einstellung gibt es nur auf der anderen Amp-Plattform.';

  @override
  String get problemWriteBlockedPlatformAction => 'Nichts zu tun.';

  @override
  String get problemWriteNotTakenByImportTitle => 'Auf diesem Amp nur lesbar';

  @override
  String get problemWriteNotTakenByImportCause =>
      'Diese Plattform übernimmt die Einstellung nicht aus einer Preset-Übertragung, und ein direkter Befehl dafür ist noch nicht bekannt. Die App zeigt den Wert, kann ihn aber nicht ändern.';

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
      'Bekannte Einschränkung der älteren Plattform: eine Peak-Limiter-Änderung kann nicht zurückgelesen werden, deshalb kann die App nicht bestätigen, dass sie wirkt.';

  @override
  String get problemLimPeakUnverifiedAction =>
      'Nutze Neu schreiben am Kanal, um den Limiter erneut zu senden. Prüfe die Ausgabe am Amp, wenn es darauf ankommt.';

  @override
  String get problemLimAboveClassMaxTitle => 'Limiter über dem Maximum';

  @override
  String get problemLimAboveClassMaxCause =>
      'Der Limiter-Wert liegt über dem, was die Leistungsklasse dieses Amps erlaubt. Es wurde nichts gesendet.';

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
      'Der Amp hat diesen Kanal in den Schutz geschaltet. Er spielt nicht.';

  @override
  String get problemChFaultAction =>
      'Prüfe Lautsprecher, Kabel und Last an diesem Ausgang. Der Amp erholt sich meist von selbst, wenn die Ursache weg ist.';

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
  String get problemChOpenLoadTitle => 'Kein Lautsprecher erkannt';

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
  String get problemImportPlatformMismatchTitle => 'Preset ist für die andere Plattform';

  @override
  String get problemImportPlatformMismatchCause =>
      'Diese Preset-Datei wurde für die andere Amp-Plattform erstellt. Es wurde nichts gesendet.';

  @override
  String get problemImportPlatformMismatchAction =>
      'Öffne ein Preset, das für die Plattform dieses Amps erstellt wurde.';

  @override
  String get problemImportV119AsV118Title => 'Preset zu neu für diesen Amp';

  @override
  String get problemImportV119AsV118Cause =>
      'Dieses Preset stammt von der neueren Plattform und kann nicht für die ältere umgewandelt werden. Es wurde nichts gesendet.';

  @override
  String get problemImportV119AsV118Action =>
      'Nutze ein Preset, das für die ältere Plattform erstellt wurde.';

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
      'Diese Plattform ignoriert einige Felder einer Preset-Übertragung (bekannte Einschränkung). Sie behalten ihren aktuellen Wert am Amp.';

  @override
  String get problemImportFieldsIgnoredAction =>
      'Nichts zu tun. Stelle diese Felder bei Bedarf am Amp ein.';

  @override
  String get problemImportConvertedTitle => 'Preset wurde umgewandelt';

  @override
  String get problemImportConvertedCause =>
      'Das Preset stammt von der älteren Plattform und wurde für diesen Amp umgewandelt. Der Amp passt beim Übernehmen eventuell einige Pegel an.';

  @override
  String get problemImportConvertedAction => 'Prüfe Pegel und Limiter nach der Übertragung.';

  @override
  String get problemSceneDirUnreadableTitle => 'Szenenliste nicht lesbar';

  @override
  String get problemSceneDirUnreadableCause =>
      'Die Liste der am Amp gespeicherten Szenen konnte nicht gelesen werden.';

  @override
  String get problemSceneDirUnreadableAction => 'Prüfe die Verbindung und versuche es erneut.';

  @override
  String get problemSceneSlotEmptyTitle => 'Szenenplatz ist leer';

  @override
  String get problemSceneSlotEmptyCause =>
      'Auf diesem Speicherplatz ist am Amp keine Szene gespeichert. Es wurde nichts abgerufen.';

  @override
  String get problemSceneSlotEmptyAction => 'Wähle einen Speicherplatz mit gespeicherter Szene.';

  @override
  String get problemSceneSlotErasedRestoredTitle => 'Leere Szene, Zustand wiederhergestellt';

  @override
  String get problemSceneSlotErasedRestoredCause =>
      'Der Speicherplatz enthielt eine gelöschte Szene, die die Limiter des Amps geleert hätte. Die App hat den vorherigen Zustand wiederhergestellt.';

  @override
  String get problemSceneSlotErasedRestoredAction =>
      'Prüfe die Limiter des Amps und speichere dann eine gültige Szene auf diesen Speicherplatz.';

  @override
  String get problemSceneSlotErasedNotRestoredTitle => 'Leere Szene, Limiter evtl. aus';

  @override
  String get problemSceneSlotErasedNotRestoredCause =>
      'Der Speicherplatz enthielt eine gelöschte Szene, und das Wiederherstellen des vorherigen Zustands ist fehlgeschlagen. Die Limiter des Amps sind eventuell geleert.';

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
      'Speichere die Szene erneut und prüfe die Szenenliste.';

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
  String get problemsNone => 'Keine aktuellen Probleme';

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
  String get problemsTitle => 'Aktuelle Probleme';

  @override
  String get problemsEmpty => 'Alles in Ordnung. Gelöste Probleme bleiben im Protokoll.';

  @override
  String get problemsFullLog => 'Ganzes Protokoll';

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
  String get problemAcceptDevice => 'Wert des Amps übernehmen';

  @override
  String get problemSetAgain => 'Erneut setzen';

  @override
  String get diagSave => 'Diagnosedatei speichern';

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
  String get factRequested => 'Gesetzt';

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
  String get eqTitle => 'Parametrischer EQ';

  @override
  String eqActiveBands(int count) {
    return '$count von 8 Bändern aktiv';
  }

  @override
  String get eqComputed => 'berechnet · 48 kHz angenommen';

  @override
  String get eqComputedShort => 'berechnet';

  @override
  String get eqViewPhase => 'Phase';

  @override
  String get eqViewGroupDelay => 'Gruppenlaufzeit';

  @override
  String get eqBypass => 'Bypass';

  @override
  String get eqBypassed => 'EQ überbrückt: die Kurve zeigt die Bänder, der Kanal umgeht sie';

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
      'Wirkt bei diesem Typ nicht in der berechneten Kurve (Nutzung im Amp noch unbestätigt)';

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
    return 'Gesetzt $set · Amp hält $amp';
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
  String get eqPasteHpLp => 'Hoch- und Tiefpass einschließen (Weiche)';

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
  String get eqGestures =>
      'Punkt ziehen: Frequenz und Gain · Scrollen: Q · Shift: fein · Doppelklick: Werte eingeben';

  @override
  String get eqResponse => 'Frequenzgang';

  @override
  String get eqIncludesDelay => 'inkl. Delay und Polarität';

  @override
  String get blockNoiseGate => 'Noise Gate';

  @override
  String get blockDynamicEq => 'Dyn. EQ';

  @override
  String get rangesPlaceholder =>
      'Wertebereiche sind Platzhalter (Emulator bzw. App-Grenzen), nicht am echten Amp bestätigt.';

  @override
  String get limiterActive => 'aktiv';

  @override
  String get limiterBypassed => 'umgangen';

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
  String get limiterHold => 'Hold';

  @override
  String get limiterDecay => 'Decay';

  @override
  String limiterAutoNote(int attack, int release) {
    return 'Auto setzt Attack $attack ms und Release $release × Attack; beide sind gesperrt, solange Auto an ist.';
  }

  @override
  String get limiterReleaseNote =>
      'Release ist ein Vielfaches der Attack-Zeit (× Atk), so wie der Amp es speichert.';

  @override
  String get limiterPeakOvershoot =>
      'Der Peak-Limiter lässt eventuell bis etwa 2 dB mehr durch als eingestellt (abgeleitet). Den RMS-Limiter als Hauptschutz nutzen und Peak-Werte mit einem Messgerät prüfen.';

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
  String get noiseGateSwitch => 'Gate';

  @override
  String get noiseGateThreshold => 'Schwelle';

  @override
  String get noiseGateFixed =>
      'Schwelle und Zeiten sind im Amp fest (etwa −84 dBFS, abgeleitet) und nicht einstellbar.';

  @override
  String get noiseGateFactory =>
      'Werkszustand: an. Bei Subs und Kanälen mit leisen Ausklängen ausschalten.';

  @override
  String get outputMode => 'Ausgangsmodus';

  @override
  String get outputLoad => 'Last';

  @override
  String outputPolarityInfo(String value) {
    return '$value · Einstellung in der Pegel-Karte';
  }

  @override
  String get outputModeImportNote =>
      'Ein Moduswechsel wird bei diesem Amp über einen vollständigen, geprüften Import geschrieben (Workaround): Der Amp ist dafür etwa eine Sekunde gesperrt, Peak-Limiter sind danach unbestätigt.';

  @override
  String get outputLoadNote => 'Nennimpedanz des Lautsprechers, wie im Amp gespeichert.';

  @override
  String get outputModeDone => 'Ausgangsmodus gesetzt und zurückgelesen';

  @override
  String outputModeFailed(String reason) {
    return 'Ausgangsmodus nicht bestätigt: $reason';
  }

  @override
  String get outputModeEffectLimiter =>
      'Limiter-Schwellen bleiben in Volt am Ausgang; für den neuen Modus prüfen.';

  @override
  String get outputModeEffectHp =>
      'Der Amp setzt dabei auch den Hochpass dieses Ausgangs auf 100 Hz (im Emulator beobachtet).';

  @override
  String get outputModeEffectImport =>
      'Wird über einen vollständigen, geprüften Import geschrieben (Workaround); Peak-Limiter sind danach unbestätigt.';

  @override
  String outputModeConfirmTitle(String amp, String channel, String mode) {
    return '$channel von $amp auf $mode stellen?';
  }

  @override
  String outputModeTypeToConfirm(String word) {
    return 'Zum Bestätigen $word eingeben';
  }

  @override
  String outputModeApply(String mode) {
    return '$mode setzen';
  }

  @override
  String deqBand(int n) {
    return 'Band $n';
  }

  @override
  String get deqUnconfirmed =>
      'Unbestätigte Funktion: Der Amp speichert diese Werte, aber ihre Wirkung ist an keinem echten Amp geprüft. Punkte und Trennfrequenzen werden roh angezeigt.';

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
  String get deviceOperation => 'Bedienung';

  @override
  String get rotaryLock => 'Drehgeber-Sperre';

  @override
  String get rotaryLocked => 'gesperrt';

  @override
  String get rotaryFree => 'frei';

  @override
  String get rotaryLockImportNote =>
      'Wird bei diesem Amp über einen vollständigen, geprüften Import geschrieben (Workaround).';

  @override
  String get rotaryLockNotTaken =>
      'Dieser Amp übernimmt die Drehgeber-Sperre nicht von der App (für diese Plattform ist kein Befehl bekannt). Angezeigt wird, was der Amp meldet.';

  @override
  String ampField(String amp, String field) {
    return '$amp $field';
  }

  @override
  String get standbyNote => 'Standby schaltet alle vier Ausgänge stumm; die Einstellungen bleiben.';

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
  String get identifyOff => 'aus';

  @override
  String identifySemantics(String amp, String status) {
    return '$amp identifizieren, $status';
  }

  @override
  String identifyNote(int seconds) {
    return 'Die App schaltet es nach $seconds s wieder aus. Was der Amp dabei anzeigt, ist an keinem echten Amp geprüft.';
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
  String runTime(int hours, int minutes) {
    return '$hours h $minutes min';
  }

  @override
  String get deviceMac => 'MAC';

  @override
  String get readAgain => 'Erneut lesen';

  @override
  String get deviceInfoFailed => 'Amp-Daten konnten nicht gelesen werden.';

  @override
  String get deviceInfoNote =>
      'Vom Amp gelesen, nie geschrieben (Werksdaten). Ob die Stunden im Standby weiterzählen, ist offen.';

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
  String get firBypassedHint => 'Umgangen: Der geladene FIR wirkt erst, wenn du ihn aktivierst.';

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
  String firResultLoaded(String error) {
    return 'Geladen und zurückgelesen: stimmt überein (größte Abweichung $error).';
  }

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
  String get firNameField => 'FIR-Name';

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
  String get firComputed => 'Kurve aus den Taps berechnet · 48 kHz angenommen';

  @override
  String get firStoredInAmp => 'Im Amp gespeichert, unabhängig von Szenen.';

  @override
  String get firStillBypassed => 'Der FIR ist noch umgangen. Aktiviere ihn, damit er wirkt.';

  @override
  String eqFirCurve(String state) {
    return '··· FIR $state';
  }

  @override
  String get eqTitleCrossover => 'Weiche (HP/LP) und EQ';

  @override
  String eqFirLatency(String ms) {
    return 'FIR-Latenz $ms ms in der Phase ausgeglichen';
  }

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
  String get networkNote =>
      'Wird wie in der Herstellersoftware gesendet: als Broadcast, den nur der Amp mit dieser MAC übernimmt. Wann der Amp die Einstellung anwendet und ob sie nach einem Neustart bleibt, ist an keinem echten Amp bestätigt.';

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
      'Der Amp holt sich eine Adresse vom DHCP-Server im Netzwerk. Ohne DHCP-Server bekommt er eventuell eine link-lokale Adresse (169.254.x.x, unbestätigt).';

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
      'Andere Steuersoftware, auch auf anderen Computern, muss den Amp unter der neuen Adresse finden.';

  @override
  String networkConfirmWayBack(int seconds) {
    return 'Findet die App den Amp nicht innerhalb von $seconds s unter der neuen Adresse, sendet sie die aktuelle Einstellung auf demselben Weg zurück.';
  }

  @override
  String get networkConfirmUnconfirmed =>
      'An einem echten Amp noch nicht bestätigt: wann er die Einstellung übernimmt (sofort oder erst nach einem Neustart) und ob er sie behält.';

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
      'Der Amp antwortet weder unter der neuen noch unter der alten Adresse. Eventuell übernimmt er eine Einstellung erst nach einem Neustart (unbestätigt). Starte ihn neu und suche dann erneut.';

  @override
  String get networkNotFoundNoWayBack =>
      'Der Amp antwortet nicht unter der neuen Adresse. Eventuell übernimmt er eine Einstellung erst nach einem Neustart (unbestätigt). Starte ihn neu und suche dann erneut.';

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
    return 'weicht ab · gesetzt $set / Amp $device dB';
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
      'Gruppen bewegen mehrere Kanäle gemeinsam, auch über mehrere Amps. Wähle Kanäle in der Übersicht und dann „Gruppe aus Auswahl“, oder nimm einen Vorschlag unten.';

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
  String groupNameSemantics(String name) {
    return 'Gruppenname $name, Doppelklick zum Umbenennen';
  }

  @override
  String get groupRelativeHint => 'der Fader bewegt jeden Kanal um denselben Schritt';

  @override
  String get groupDelete => 'Gruppe löschen';

  @override
  String groupDeleteTitle(String name) {
    return 'Gruppe „$name“ löschen?';
  }

  @override
  String get groupDeleteBody =>
      'Die Kanäle behalten ihre aktuellen Werte auf den Amps. Von der Gruppe reservierte Bänder bleiben, wie sie sind.';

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
  String get groupRelative => 'relativ';

  @override
  String groupClamped(String list) {
    return 'Am Ende des Pegelbereichs, Abstand nicht gehalten: $list';
  }

  @override
  String get groupMuteMixed => 'teilweise stumm';

  @override
  String get groupMuteMixedShort => 'Gemischt';

  @override
  String get groupMuteButton => 'Stumm';

  @override
  String get groupMembers => 'Mitglieder';

  @override
  String groupRetryAll(int count) {
    return 'Alle wiederholen ($count)';
  }

  @override
  String get groupRetry => 'Wiederholen';

  @override
  String get groupNoMembers =>
      'Noch keine Kanäle. Wähle Kanäle in der Übersicht und dann „Zu Gruppe hinzufügen“.';

  @override
  String get groupNoMembersShort => 'Noch keine Kanäle.';

  @override
  String groupMemberRemove(String name) {
    return '$name aus der Gruppe entfernen';
  }

  @override
  String get groupAddChannels => 'Kanäle hinzufügen';

  @override
  String get groupEq => 'Gruppen-EQ';

  @override
  String groupEqReserved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Bänder reserviert',
      one: '1 Band reserviert',
    );
    return '$_temp0';
  }

  @override
  String get groupEqNone => 'keine Bänder reserviert';

  @override
  String get groupEqBandCount => 'Bänder für diese Gruppe';

  @override
  String get groupEqReserve => 'Bänder reservieren';

  @override
  String groupEqSlots(String list) {
    return 'Bänder $list · ändern';
  }

  @override
  String get groupEqInfo =>
      'Die Gruppe schreibt nur ihre reservierten Bänder. HP/LP und die anderen Bänder bleiben pro Kanal.';

  @override
  String get groupEqConflicts => 'Von der Gruppe nicht geschrieben';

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
  String groupExcluded(String name) {
    return '$name ist aus dem Gruppen-EQ herausgenommen.';
  }

  @override
  String get groupTakeBackIn => 'Wieder aufnehmen';

  @override
  String get groupChooseTitle => 'Bänder für den Gruppen-EQ';

  @override
  String groupChooseBody(int count) {
    return 'Wähle bis zu $count. Belegte Bänder bleiben auf diesen Kanälen unberührt, bis du sie übernimmst.';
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
      'Gruppen bilden. Wähle Kanäle in der Übersicht und dann „Gruppe aus Auswahl“.';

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
      other: 'Alle $count Amps ohne Probleme',
      one: '1 Amp, keine Probleme',
    );
    return '$_temp0';
  }

  @override
  String liveMoreProblems(int count) {
    return '+$count weitere';
  }

  @override
  String liveUngrouped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Kanäle ohne Gruppe erscheinen nicht auf der Live-Seite',
      one: '1 Kanal ohne Gruppe erscheint nicht auf der Live-Seite',
    );
    return '$_temp0';
  }

  @override
  String get liveCreateGroup => 'Gruppe bilden';

  @override
  String get liveEmptyTitle => 'Die Live-Seite entsteht aus deinen Gruppen';

  @override
  String get liveEmptyBody =>
      'Fasse Kanäle zu Gruppen zusammen, die du in der Show gemeinsam bewegst, zum Beispiel alle Subs. Jede Gruppe bekommt hier einen Fader.';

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
    return '$count abweichend';
  }

  @override
  String liveOffline(int count) {
    return '$count offline';
  }

  @override
  String liveLimiting(String names) {
    return 'Limiter aktiv · $names';
  }

  @override
  String get liveSending => 'relativ · sendet';

  @override
  String get liveConfirmed => 'relativ · bestätigt';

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
  String get scenesTitle => 'Szenen der Show';

  @override
  String get scenesIntro =>
      'Jede Szene liegt in der Show und in jedem Amp auf einem festen Speicherplatz. Der Abruf nutzt den schnellen Szenen-Abruf der Amps.';

  @override
  String get scenesStore => 'Aktuellen Stand als Szene sichern';

  @override
  String get scenesEmptyTitle => 'Noch keine Szenen';

  @override
  String get scenesEmptyBody =>
      'Stelle die Amps so ein, wie du sie brauchst, und sichere den Stand als Szene. Später rufst du sie mit einem Schritt ab, auch von der Live-Seite.';

  @override
  String sceneDefaultName(int number) {
    return 'Szene $number';
  }

  @override
  String get sceneStoreTitle => 'Szene sichern';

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
  String get sceneSave => 'Sichern';

  @override
  String sceneUpdateTitle(String name) {
    return '„$name“ aktualisieren?';
  }

  @override
  String get sceneUpdateBody =>
      'Die Szene übernimmt den aktuellen Stand und wird in jedem verbundenen Amp wieder auf ihrem Speicherplatz gespeichert.';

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
  String get sceneRecall => 'Abrufen';

  @override
  String get sceneActive => 'aktiv';

  @override
  String sceneMeta(int count, String time) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Amps',
      one: '1 Amp',
      zero: 'keine Amps',
    );
    return '$_temp0 · gesichert $time';
  }

  @override
  String sceneStoredIn(int count, int slot) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Amps',
      one: '1 Amp',
    );
    return 'in $_temp0 · Speicherplatz $slot';
  }

  @override
  String sceneStoredPartly(int count, int total, int slot) {
    return 'in $count von $total Amps · Speicherplatz $slot';
  }

  @override
  String get sceneNotStored => 'noch in keinem Amp gespeichert';

  @override
  String sceneDifferences(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Unterschiede zu jetzt',
      one: '1 Unterschied zu jetzt',
      zero: 'wie jetzt',
    );
    return '$_temp0';
  }

  @override
  String sceneRecallTitle(String name) {
    return 'Szene „$name“ abrufen?';
  }

  @override
  String sceneRecallSummary(int amps, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      amps,
      locale: localeName,
      other: '$amps Amps',
      one: '1 Amp',
    );
    String _temp1 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Unterschiede',
      one: '1 Unterschied',
      zero: 'keine Unterschiede',
    );
    return '$_temp0 · $_temp1 zum aktuellen Stand';
  }

  @override
  String get sceneGroupMuted => 'stumm';

  @override
  String get sceneGroupUnmuted => 'nicht stumm';

  @override
  String sceneGroupLevel(String to, String from) {
    return '$to dB statt $from dB';
  }

  @override
  String get sceneGroupEq => 'Gruppen-EQ ändert sich';

  @override
  String get sceneGroupUnchanged => 'unverändert';

  @override
  String sceneAmpViaSlot(int slot) {
    return 'Abruf im Amp von Speicherplatz $slot';
  }

  @override
  String get sceneAmpViaImport =>
      'nicht im Speicherplatz: per Import gesendet, danach im Speicherplatz gespeichert';

  @override
  String get sceneAmpSkipped => 'offline oder beschäftigt: wird übersprungen';

  @override
  String get sceneSignalNote =>
      'Signal läuft gerade. Ob der Abruf kurz unterbricht, ist am echten Amp noch nicht geprüft.';

  @override
  String get sceneHoldToRecall => 'Halten zum Abrufen';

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
  String sceneResultRecalled(String name) {
    return '„$name“ abgerufen';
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
  String get sceneAmpOk => 'erledigt';

  @override
  String get sceneAmpCorrected => 'Speicherplatz enthielt anderes: per Import korrigiert';

  @override
  String get sceneAmpImported => 'per Import gesendet';

  @override
  String get sceneAmpSlotStored => 'Speicherplatz gespeichert';

  @override
  String get sceneAmpOffline => 'offline oder beschäftigt, übersprungen';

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
  String get liveScenes => 'Szenen';

  @override
  String get liveNoScenes => 'Noch keine Szenen: auf der Seite Szenen sichern.';

  @override
  String get evModeOffline => 'Offline-Modus: nichts wird gesendet';

  @override
  String get evShowSaved => 'Show-Datei gespeichert';

  @override
  String get evShowSent => 'Vorbereitete Show gesendet';

  @override
  String get evShowTaken => 'Show hat den Stand des Amps übernommen';

  @override
  String get evSceneStored => 'Szene gesichert';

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
  String get syncTitle => 'Vorbereitete Show und Amps';

  @override
  String get syncIntro =>
      'Es wurde nichts gesendet. Sende pro Amp den vorbereiteten Stand oder übernimm den Stand des Amps in die Show.';

  @override
  String syncDifferences(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Unterschiede',
      one: '1 Unterschied',
      zero: 'wie im Amp',
    );
    return '$_temp0';
  }

  @override
  String syncNotFound(String host) {
    return 'unter $host antwortet noch kein Amp';
  }

  @override
  String get syncOtherDevice => 'unter dieser IP antwortet ein anderes Gerät: wird nicht gesendet';

  @override
  String get syncMismatch => 'Plattform oder Leistungsklasse passt nicht: wird nicht gesendet';

  @override
  String get syncSend => 'An Amp senden';

  @override
  String get syncTake => 'Vom Amp übernehmen';

  @override
  String syncSendAll(int count) {
    return 'An alle senden ($count)';
  }

  @override
  String get syncSendTitle => 'Vorbereitete Show senden?';

  @override
  String get syncSendBody =>
      'Jeder Amp bekommt seinen ganzen vorbereiteten Stand per geprüftem Import und ist dabei kurz gesperrt. FIR-Filter werden nicht gesendet.';

  @override
  String syncSendItem(String amp, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Unterschiede',
      one: '1 Unterschied',
    );
    return '$amp: $_temp0';
  }

  @override
  String syncTakeTitle(String amp) {
    return 'Stand von $amp übernehmen?';
  }

  @override
  String get syncTakeBody =>
      'Die Show verwirft ihren vorbereiteten Stand für diesen Amp und behält, was der Amp hat.';

  @override
  String get syncSending => 'Wird gesendet …';

  @override
  String syncResultOk(String amp) {
    return '$amp: gesendet';
  }

  @override
  String syncResultFailed(String amp, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Werte weichen ab',
      one: '1 Wert weicht ab',
    );
    return '$amp: $_temp0';
  }

  @override
  String get syncAllDone => 'Alle Amps haben die vorbereitete Show.';

  @override
  String get sceneAmpOfflineShow => 'offline: Die Show ändert sich, nichts wird gesendet';

  @override
  String get sceneStoreOffline =>
      'Offline: Die Szene wird nur in der Show gespeichert. In die Speicherplätze der Amps kommt sie, wenn sie verbunden aktualisiert oder abgerufen wird.';

  @override
  String get evSceneNamesCleared => 'Alle Szenennamen gelöscht';

  @override
  String get evPresetImported => 'Preset-Datei importiert';

  @override
  String get evPresetExported => 'Preset-Datei exportiert';

  @override
  String get toolsTitle => 'Werkzeuge';

  @override
  String get toolsIntro =>
      'Szenen-Speicherplätze im Amp und Preset-Dateien (.sd) wie in der Hersteller-Software. Show-Szenen findest du unter Szenen.';

  @override
  String get toolsSlots => 'Speicherplätze im Amp …';

  @override
  String get toolsExport => '.sd exportieren …';

  @override
  String get toolsImport => '.sd importieren …';

  @override
  String get toolsOffline => 'Offline nicht verfügbar: an Amps wird nichts gesendet.';

  @override
  String slotsTitle(String amp) {
    return 'Szenen-Speicherplätze in $amp';
  }

  @override
  String get slotsReading => 'Speicherplätze werden gelesen …';

  @override
  String get slotsReadFailed => 'Die Speicherplatz-Liste konnte nicht gelesen werden.';

  @override
  String slotsCountNote(int count) {
    return '$count Speicherplätze, wie der Amp sie meldet; am echten Amp noch nicht bestätigt.';
  }

  @override
  String get slotEmpty => 'leer';

  @override
  String slotShowTag(String name) {
    return 'Show: $name';
  }

  @override
  String get slotRecall => 'Abrufen';

  @override
  String get slotSave => 'Hier sichern';

  @override
  String get slotClearAll => 'Alle Szenennamen löschen …';

  @override
  String slotRecallTitle(int slot, String name) {
    return 'Speicherplatz $slot „$name“ abrufen?';
  }

  @override
  String get slotRecallBody =>
      'Der Amp übernimmt die ganze gespeicherte Szene und ist kurz gesperrt. Danach liest die App zurück und prüft die Limiter.';

  @override
  String slotSaveTitle(int slot) {
    return 'Aktuellen Stand in Speicherplatz $slot sichern?';
  }

  @override
  String slotSaveOverwrite(int slot, String name) {
    return 'Speicherplatz $slot enthält „$name“: wird überschrieben.';
  }

  @override
  String slotSaveShowScene(String name) {
    return 'Die Show-Szene „$name“ nutzt diesen Speicherplatz und muss danach neu gesichert werden.';
  }

  @override
  String get slotNameLabel => 'Name im Amp';

  @override
  String get slotClearTitle => 'Alle Szenennamen löschen?';

  @override
  String get slotClearBody =>
      'Der Amp kann keinen einzelnen Speicherplatz löschen: das löscht die Namen ALLER Speicherplätze (die Daten bleiben). Speicherplätze ohne Namen gelten als leer und lassen sich nicht abrufen. Diese Namen gehen:';

  @override
  String get slotClearShowScenes =>
      'Show-Szenen, die in diesem Amp liegen, müssen danach neu gesichert werden.';

  @override
  String get slotClearConfirm => 'Alle Namen löschen';

  @override
  String get slotBusyRecall => 'Wird abgerufen … Amp gesperrt';

  @override
  String get slotBusyClear => 'Namen werden gelöscht …';

  @override
  String slotResultSaved(int slot) {
    return 'In Speicherplatz $slot gesichert.';
  }

  @override
  String slotResultRecalled(int slot) {
    return 'Speicherplatz $slot abgerufen und geprüft.';
  }

  @override
  String slotResultErased(int slot) {
    return 'Speicherplatz $slot war leer: der vorherige Stand wurde wiederhergestellt.';
  }

  @override
  String get slotResultCleared => 'Alle Szenennamen gelöscht.';

  @override
  String slotResultFailed(String reason) {
    return 'Nicht erledigt: $reason';
  }

  @override
  String exportTitle(String amp) {
    return '$amp als .sd exportieren';
  }

  @override
  String get exportBody =>
      'Liest den ganzen Stand des Amps und speichert ihn in der Form, die die Hersteller-Software schreibt. Es wird nichts gesendet.';

  @override
  String get exportWithFir => 'FIR-Filter mitspeichern (4 Ausgänge)';

  @override
  String get exportConfirm => 'Exportieren';

  @override
  String get exportBusy => 'Amp wird gelesen …';

  @override
  String exportDone(String where) {
    return 'Preset-Datei gespeichert: $where';
  }

  @override
  String importTitle(String file) {
    return '$file importieren?';
  }

  @override
  String importInvalid(String file) {
    return '$file ist keine Preset-Datei in bekannter Form. Es wurde nichts gesendet.';
  }

  @override
  String get importFileDevice => 'Amp in der Datei';

  @override
  String get importFileScene => 'Szene';

  @override
  String get importFilePlatform => 'Plattform';

  @override
  String get importPlatformOlder => 'ältere (2232 Byte)';

  @override
  String get importPlatformNewer => 'neuere (2687 Byte)';

  @override
  String get importFileFir => 'FIR-Filter';

  @override
  String get importFirIncluded => 'enthalten';

  @override
  String get importFirNone => 'keine';

  @override
  String get importNewerOnOlder =>
      'Diese Datei ist für die neuere Plattform; dieser Amp kann sie nicht übernehmen (keine Umwandlung).';

  @override
  String importClassDiffers(int file, int amp) {
    return 'Klasse $file in der Datei, dieser Amp ist Klasse $amp: Limiter-Spannungen würden nicht passen.';
  }

  @override
  String get importClassConfirm => 'Trotzdem importieren';

  @override
  String get importConvertsDevice =>
      'Ältere Datei: wird wie in der Hersteller-Software umgewandelt (Noise-Gates −70 dB). Der Amp wandelt selbst um und ändert eventuell die Eingangspegel (Emulator: 0 → −18 dB); prüfe sie danach.';

  @override
  String get importConvertsLiteral =>
      'Ältere Datei: Werte werden wörtlich übernommen (Einstellung).';

  @override
  String get importNotTaken =>
      'Die neuere Plattform übernimmt Szenenname, Prioritäten, Gain-Felder, Drehgeber-Sperre und Limiter-Maximum nicht aus einer Datei; stelle sie am Amp ein.';

  @override
  String get importApplyFir => 'FIR-Filter mitladen';

  @override
  String get importLocked =>
      'Der Amp ist während des Imports gesperrt; danach wird alles zurückgelesen und die Limiter werden geprüft.';

  @override
  String get importConfirm => 'Importieren';

  @override
  String get importBusy => 'Wird importiert … Amp gesperrt';

  @override
  String get importDone => 'Importiert und geprüft.';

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
      'EQ, Weiche, Delay, Polarität, Gate und Limiter dieses Kanals kopieren';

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
    return 'Einstellungen von $source einfügen';
  }

  @override
  String get channelPasteWhat => 'Was';

  @override
  String get channelPasteWhere => 'Wohin';

  @override
  String get channelPasteSectionEq => 'EQ und Weiche (alle 10 Filter)';

  @override
  String get channelPasteSectionLevel => 'Pegel';

  @override
  String get channelPasteSectionDelay => 'Delay';

  @override
  String get channelPasteSectionPolarity => 'Polarität';

  @override
  String get channelPasteSectionNoiseGate => 'Noise Gate';

  @override
  String get channelPasteSectionLimiters => 'Limiter (RMS und Spitze)';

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
      'Jeder Amp bekommt einen geprüften Schreibvorgang (ein Rückgängig-Schritt); Limiter werden über ihren eigenen Weg geschrieben und zurückgelesen und sind kein Rückgängig-Schritt. Stummschaltung, Namen und Routing werden nie eingefügt.';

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
  String eqCompareWith(String channel) {
    return 'Vergleich: $channel';
  }

  @override
  String get eqCompareSum => 'Summe';

  @override
  String get eqCompareSumTip =>
      'Elektrische Summe beider Ausgänge mit EQ, Weiche, FIR, Delay, Polarität und Ausgangspegel; berechnet, ohne Eingangs-EQ, Matrix, Lautsprecher und Raum';

  @override
  String eqCompareLegend(String channel) {
    return '– – $channel (berechnet)';
  }

  @override
  String get eqCompareSumLegend =>
      '━ Summe (berechnet, nur elektrisch: ohne Eingangs-EQ, Matrix, Lautsprecher und Raum)';

  @override
  String eqCompareUnknown(String channel) {
    return '$channel ist noch nicht gelesen.';
  }

  @override
  String get classTitle => 'Leistungsklasse und Brücke';

  @override
  String get classFromName => 'Klasse (aus dem Amp-Namen)';

  @override
  String classValue(int cls, int gain) {
    return '$cls · max. Verstärkung $gain dB';
  }

  @override
  String get classHighVoltage => '70-V/100-V-Variante';

  @override
  String get classUnknown => 'aus dem Namen nicht lesbar';

  @override
  String get classMaxLabel => 'Limiter-Maximum (meldet der Amp)';

  @override
  String classMaxValue(String rms, String peak) {
    return '$rms Vrms · $peak Vp';
  }

  @override
  String get classRated => 'Nennspannung (Datenblatt)';

  @override
  String get classRatedEnter => 'Eintragen …';

  @override
  String classRatedDialogTitle(String amp) {
    return 'Nenn-Ausgangsspannung von $amp';
  }

  @override
  String get classRatedDialogBody =>
      'Die Ausgangsspannung (Vrms) aus dem Datenblatt dieses Amp-Modells. Die App vergleicht sie mit der Klasse, mit der der Amp rechnet. Wird in der Show gespeichert, nie an den Amp gesendet. Leer lassen zum Entfernen.';

  @override
  String get classRatedInvalid => 'Eine Spannung zwischen 10 und 400 V eingeben.';

  @override
  String get classMatches => 'Passt zur Klasse, mit der der Amp rechnet.';

  @override
  String classMismatch(String max, String rated, String set, String real) {
    return 'Die Klasse im Amp-Namen passt nicht zur Nennspannung ($max V statt $rated V). Jeder Limiter wirkt dann bei einer anderen Spannung als eingestellt: $set V eingestellt ≈ $real V real (Schätzung). Amp-Namen korrigieren lassen und die Limiter mit einem Messgerät nachmessen.';
  }

  @override
  String get classNoMax =>
      'Der Amp meldet kein brauchbares Limiter-Maximum; Schwellen werden nur gegen die App-Bereiche geprüft.';

  @override
  String bridgePair(int a, int b) {
    return 'Brücke Aus $a+$b';
  }

  @override
  String get bridgeOff => 'aus (Stereo)';

  @override
  String bridgeOn(int value) {
    return 'an (Wert $value)';
  }

  @override
  String get bridgeDerived =>
      'Brückenwerte, wie der Amp sie speichert; ihre Bedeutung ist abgeleitet und noch nicht am echten Amp geprüft. Umschalten der Brücke gibt es in der App noch nicht.';

  @override
  String get bridgeWiring =>
      'Brückenkabel und Brückeneinstellung müssen zusammenpassen. Steckt ein Brückenkabel, der Amp steht aber auf Stereo, begrenzt jeder Kanal nur seine Hälfte: am Lautsprecher liegt deutlich mehr an als eingestellt (Praxisbeispiel: 93 V eingestellt, 114 V gemessen).';

  @override
  String limiterClassMax(String rms, String peak, String cls) {
    return 'Maximum dieses Amps: $rms Vrms · $peak Vp (meldet der Amp, Klasse $cls). Höhere Schwellen werden abgelehnt.';
  }

  @override
  String get limiterClassMaxUnknown =>
      'Der Amp meldet für diesen Ausgang kein brauchbares Maximum; Schwellen werden nur gegen die App-Bereiche geprüft.';

  @override
  String limiterRealEstimate(String rms, String peak) {
    return 'Klasse passt nicht zur Nennspannung: real ≈ $rms Vrms · $peak Vp (Schätzung, nachmessen).';
  }

  @override
  String limiterBridged(int a, int b, String rms) {
    return 'Aus $a+$b gebrückt: am Lautsprecher liegt bis zur doppelten Kanalspannung an, ≈ $rms Vrms (berechnet).';
  }

  @override
  String get limiterBridgeCheck =>
      'Brückenkabel gesteckt? Dann muss das Paar auch im Amp gebrückt sein, sonst schützt der Limiter den Lautsprecher nicht (Amp › Leistungsklasse und Brücke).';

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
  String get presetMatches => 'stimmt mit dem Amp überein';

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
  String get presetLoad => 'Preset laden…';

  @override
  String get presetSave => 'Als Preset speichern…';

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
      'Noch keine Presets. Richte einen Ausgang ein und speichere ihn mit „Als Preset speichern…“.';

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
      'Sendet die Werte mit Rückleseprüfung und sperrt sie auf diesem Ausgang. Limiter-Schwellen sind Volt am Amp-Ausgang: Klasse des Amps prüfen.';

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
    return '$_temp0 · $inSync synchron';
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
      'Speichert der Amp selbst, andere Steuersoftware zeigt ihn an. Am echten Amp noch nicht geprüft.';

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
    return 'Die App schaltet das Blinken nach $seconds s wieder aus. Was der Amp dabei anzeigt, ist am echten Amp noch nicht geprüft.';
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
      'So meldet der Amp sie. Ob sie im Standby weiterzählen, ist am echten Amp noch nicht geprüft.';

  @override
  String get ampDataNote => 'Vom Amp gelesen, die App ändert diese Werte nie.';

  @override
  String get ampDataOlder => 'Seriennummer, Betriebsstunden und MAC meldet nur Firmware 1.19.';

  @override
  String get ampPowerTitle => 'Leistung und Brücke';

  @override
  String get ampMaxVoltage => 'Max. Ausgangsspannung';

  @override
  String get ampMaxVoltageHelp =>
      'Das Maximum, das der Amp selbst meldet; höhere Limiter-Schwellen nimmt er nicht an. Am echten Amp noch nicht nachgemessen.';

  @override
  String get ampReportedByAmp => 'meldet der Amp';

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
    return 'Der Amp meldet $max Vrms, laut Datenblatt sind es $rated Vrms. Jeder Limiter wirkt dann bei einer anderen Spannung als eingestellt: $set V eingestellt ≈ $real V real (Schätzung). Den Amp beim Hersteller prüfen lassen und die Limiter mit einem Messgerät nachmessen.';
  }

  @override
  String ampRatedDialogTitle(String amp) {
    return 'Ausgangsspannung von $amp laut Datenblatt';
  }

  @override
  String get ampRatedDialogBody =>
      'Die Ausgangsspannung (Vrms) aus dem Datenblatt dieses Amp-Modells. Die App vergleicht sie mit dem Maximum, das der Amp meldet. Wird in der Show gespeichert, nie an den Amp gesendet. Leer lassen zum Entfernen.';

  @override
  String ampBridge(int a, int b) {
    return 'Brücke Aus $a + $b';
  }

  @override
  String get ampBridgeOn => 'an (gebrückt)';

  @override
  String get ampBridgeHelp =>
      'So speichert der Amp die Brücke; die Bedeutung ist abgeleitet und am echten Amp noch nicht geprüft. Umschalten geht nur am Amp.';

  @override
  String get ampBridgeWiring =>
      'Brückenkabel gesteckt? Dann muss das Paar auch im Amp gebrückt sein, sonst schützt der Limiter nicht.';

  @override
  String get ampOperationTitle => 'Bedienung am Amp';

  @override
  String get ampRotaryFree => 'frei · Regler am Amp bedienbar';

  @override
  String get ampRotaryLocked => 'gesperrt · Regler am Amp ohne Wirkung';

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
  String get ampHoldKeysNote => 'Esc bricht ab. Die Eingabetaste löst nichts aus.';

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
  String get ampSlotsHelp =>
      'Die Zahl der Plätze meldet der Amp. Am echten Amp noch nicht geprüft.';

  @override
  String get ampPresetFile => 'Preset-Datei (.sd)';

  @override
  String get ampImport => 'Importieren …';

  @override
  String get ampExport => 'Exportieren …';

  @override
  String get ampFilesNote => 'Show-Szenen über mehrere Amps findest du unter Szenen.';

  @override
  String ampSlotsDialogTitle(String amp) {
    return 'Speicherplätze im Amp · $amp';
  }

  @override
  String get ampSlotsDialogIntro =>
      'Die Speicherplätze im Amp selbst, wie in der Hersteller-Software. Show-Szenen über mehrere Amps findest du in der Seitenleiste unter Szenen.';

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
  String ampSlotsCount(int count) {
    return '$count Speicherplätze, wie der Amp sie meldet. Am echten Amp noch nicht geprüft.';
  }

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
      'Signal läuft gerade. Ob der Ton kurz aussetzt, ist am echten Amp noch nicht geprüft.';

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
      'Die App liest den ganzen Stand des Amps und speichert ihn als .sd-Datei. Die Hersteller-Software kann sie auch öffnen. Es wird nichts gesendet.';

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
      'Kann deutlich lauter sein, z. B. Eingang 0 dB statt −18 dB (im Emulator gesehen, am Amp noch nicht geprüft).';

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
  String get startHintKeys => 'Eingabetaste öffnet die markierte Show.';

  @override
  String get startHintDrop => 'Show-Dateien kannst du auch ins Fenster ziehen.';

  @override
  String get startEmptyTitle => 'Noch keine Shows';

  @override
  String get startEmptyBody => 'Lege eine neue Show an oder öffne eine Show-Datei.';

  @override
  String get startDemoBody =>
      'Vier simulierte Amps zum Ausprobieren. Es wird nichts gesendet und nichts gespeichert.';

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
  String get addIpTitle => 'Amp per IP-Adresse hinzufügen?';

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
  String get removeAmpBody =>
      'Am Amp ändert sich nichts. Die App verbindet sich nicht mehr mit ihm, und seine Kanäle verlassen Gruppen und Szenen.';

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
  String get holdFooter => 'Esc bricht ab. Die Eingabetaste löst es nicht aus.';

  @override
  String get inspectorNoChannel => 'Kein Kanal gewählt';

  @override
  String get inspectorNoChannelHint =>
      'Klicke in der Tabelle auf einen Kanal. Hier stehen dann Pegel, Delay, Live-Werte, Frequenzgang und Signalfluss.';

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
  String matrixSubtitle(String amp) {
    return '$amp · 4 Eingänge auf 4 Ausgänge';
  }

  @override
  String matrixMarked(String channel) {
    return 'Markiert: $channel (von dort geöffnet)';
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
}
