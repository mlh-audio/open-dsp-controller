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
      'Suche im Netzwerk oder füge einen Verstärker über seine IP-Adresse hinzu.';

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

  @override
  String get discoveryTitle => 'Verstärker im Netzwerk';

  @override
  String get discoveryToggle => 'Verstärker suchen';

  @override
  String get discoveryScan => 'Jetzt suchen';

  @override
  String get discoveryClose => 'Liste schließen';

  @override
  String get discoveryRefreshing => 'Aktualisiert alle 4 s, solange geöffnet';

  @override
  String get discoverySearching => 'Suche läuft…';

  @override
  String get discoveryEmptyTitle => 'Kein Verstärker hat geantwortet';

  @override
  String get discoveryEmptySubnet =>
      'Computer und Verstärker im selben Subnetz (z. B. 192.168.1.x)';

  @override
  String get discoveryEmptyFirewall =>
      'Firewall lässt UDP durch; unter macOS und auf dem iPad darf diese App das lokale Netzwerk nutzen';

  @override
  String get discoveryEmptyCable => 'Netzwerkkabel und Switch verbunden, Verstärker eingeschaltet';

  @override
  String get discoveryEmptyManual => 'Oder den Verstärker unten über seine IP-Adresse hinzufügen';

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
      'Der Verstärker meldet ein Problem mit seiner IP-Adresse (z. B. link-lokale Adresse oder anderes Subnetz). Die App öffnet ihn trotzdem und ändert nie IP-Einstellungen.';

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
    return 'derselbe Verstärker wie $host (IP geändert)';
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
  String get muteAllHold => '2 s halten: alle Ausgänge stumm';

  @override
  String get unmuteAllHold => '2 s halten: alle Ausgänge wieder laut';

  @override
  String muteAllResult(int ok, int total) {
    return 'Alle stumm: $ok/$total Verstärker bestätigt';
  }

  @override
  String unmuteAllResult(int ok, int total) {
    return 'Alle laut: $ok/$total Verstärker bestätigt';
  }

  @override
  String muteAllFailed(String names) {
    return 'Nicht bestätigt: $names';
  }

  @override
  String get muteAllNone => 'Kein Verstärker ist online';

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
  String get colVolume => 'Vol';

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
    return '$channel Lautstärke';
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
      'Ausgänge dieses Verstärkers führen gerade Signal. Standby schaltet alle vier Ausgänge still.';

  @override
  String get cancel => 'Abbrechen';

  @override
  String get connectingBody => 'Zustand des Verstärkers wird gelesen (nur lesend)…';

  @override
  String offlineSince(String time) {
    return 'offline seit $time';
  }

  @override
  String noAnswerBody(String host) {
    return 'Keine Antwort von $host. IP-Adresse, Kabel und Stromversorgung prüfen.';
  }

  @override
  String get retry => 'Erneut versuchen';

  @override
  String get evWriteConfirmed => 'Bestätigt';

  @override
  String get evWriteDeviating => 'Gerät hat einen anderen Wert behalten';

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
  String get workspaceUnavailable => 'Dieser Verstärker ist nicht mehr geöffnet.';

  @override
  String get workspaceChannels => 'Kanal';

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
    return '$source (bei diesem Verstärker nicht vorhanden)';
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
      'Name, Quelle, Prioritäten und Pegelanpassung haben keinen bekannten Einzelbefehl. Sie werden als vollständiger geprüfter Import gesendet (Workaround): Der Verstärker ist dabei etwa eine Sekunde gesperrt, aktive Peak-Limiter gelten danach als ungeprüft.';

  @override
  String get readOnlyPriorities =>
      'Diese Plattform übernimmt die Prioritätskette nicht aus einem Import, und ein Einzelbefehl ist nicht bekannt. Sie wird deshalb nur angezeigt.';

  @override
  String get matrixTitle => 'Matrix 4×4';

  @override
  String get matrixHint =>
      'Eingänge waagerecht, Ausgänge senkrecht. Zelle antippen, um Pegel und Stumm zu ändern.';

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
  String get matrixMutedWord => 'stumm';

  @override
  String get matrixOpenWord => 'offen';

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
  String get evChannelWrite => 'Kanaleinstellung';

  @override
  String get navLivePage => 'Live-Seite';

  @override
  String get navScenes => 'Szenen';

  @override
  String get sidebarShow => 'Show';

  @override
  String get sidebarAmps => 'Verstärker';

  @override
  String get sidebarNoAmps => 'Noch kein Verstärker in dieser Show';

  @override
  String get sidebarNoGroups => 'Noch keine Gruppen';

  @override
  String get sidebarOpen => 'Seitenleiste zeigen';

  @override
  String get livePageLater =>
      'Die Live-Seite wird aus deinen Gruppen gebaut. Beides folgt in einer späteren Version.';

  @override
  String ampsInShow(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Verstärker',
      one: '1 Verstärker',
      zero: 'Keine Verstärker',
    );
    return '$_temp0';
  }

  @override
  String get connectionDemo => 'Demo-Show';

  @override
  String get connectionNone => 'Kein Verstärker verbunden';

  @override
  String connectionConnected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Mit $count Amps verbunden',
      one: 'Mit 1 Amp verbunden',
    );
    return '$_temp0';
  }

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
  String get muteAllShort => 'Alles stumm';

  @override
  String get unmuteAllShort => 'Alle laut';

  @override
  String get unmuteRestore => 'Stumm · zurück';

  @override
  String get unmuteRestoreHold =>
      '2 s halten: Stummschaltungen von vor „Alles stumm“ wiederherstellen';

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
  String get undoConflictTitle => 'Am Gerät geändert';

  @override
  String undoConflictBody(String fields) {
    return '$fields wurde inzwischen außerhalb dieser App geändert. Trotzdem den früheren Wert schreiben?';
  }

  @override
  String get undoConflictOverwrite => 'Trotzdem schreiben';

  @override
  String get undoFailed => 'Rückgängig wurde vom Verstärker nicht bestätigt';

  @override
  String get blockSource => 'Quelle';

  @override
  String get blockInput => 'Eingang';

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
  String blockReadOnly(String block) {
    return '$block: Werte wie vom Verstärker gelesen. Bearbeiten folgt in einer späteren Version.';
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
  String get startSubtitle => 'Starte eine neue Show oder öffne eine frühere.';

  @override
  String get newShow => 'Neue Show';

  @override
  String get newShowHint => 'Leere Show; Verstärker fügst du jederzeit hinzu.';

  @override
  String get findAmps => 'Verstärker suchen';

  @override
  String get findAmpsHint => 'Neue Show, die sofort im Netzwerk nach Verstärkern sucht.';

  @override
  String get recentShows => 'Shows';

  @override
  String get noShowsYet => 'Noch keine Shows. Jede Show wird automatisch gespeichert.';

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
      'Die Show wird von diesem Computer entfernt. Die Verstärker behalten ihre Einstellungen.';

  @override
  String get menuCloseShow => 'Show schließen';

  @override
  String get showDemoNotSaved => 'Demo, wird nicht gespeichert';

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
    return 'Verstärkername, $name. Doppelklick oder lange drücken zum Umbenennen.';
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
  String get hintFindAmps => 'füge die Verstärker dieser Show hinzu.';

  @override
  String get hintNameAmps =>
      'gib deinen Verstärkern Namen. Doppelklick auf einen Namen benennt ihn um.';

  @override
  String get hintAddLocations =>
      'notiere, wo jeder Verstärker steht. Doppelklick auf „Ort hinzufügen“.';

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
}
