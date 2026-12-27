import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

/// App language (section 14.1).
enum AppLanguage { system, english, german }

/// Theme choice; dark is the default (section 11.1).
enum AppThemeChoice { dark, light, system }

/// App-side settings, stored per user (section 14.1). Not part of the show
/// file.
@immutable
class AppSettings {
  const AppSettings({
    this.language = AppLanguage.system,
    this.theme = AppThemeChoice.dark,
    this.showNextStepHints = true,
    this.showUnconfirmedFunctions = false,
    this.muteDuringFirLoad = true,
    this.ampNetwork = '',
    this.ampNetworkName = '',
    this.keepScreenOn = true,
    this.eqGraphShare = 0,
  });

  final AppLanguage language;
  final AppThemeChoice theme;

  /// One-line hint at the bottom of the work area (addendum section 3).
  /// The amps (manual IPs too) belong to the show since U3a.
  final bool showNextStepHints;
  final bool showUnconfirmedFunctions;
  final bool muteDuringFirLoad;

  /// The network connection the amps are searched on, by its system name
  /// (`en0`); empty = all connections (DECISIONS 10, gap A6).
  final String ampNetwork;

  /// The chosen connection's name when it was chosen ("Ethernet"), for the
  /// hint while it is not there.
  final String ampNetworkName;

  /// iPad: keep the screen on while a show is open (DECISIONS 10).
  final bool keepScreenOn;

  /// Height of the EQ curve as a part of the window height, set with the
  /// divider under it; 0 = the app chooses.
  final double eqGraphShare;

  AppSettings copyWith({
    AppLanguage? language,
    AppThemeChoice? theme,
    bool? showNextStepHints,
    bool? showUnconfirmedFunctions,
    bool? muteDuringFirLoad,
    String? ampNetwork,
    String? ampNetworkName,
    bool? keepScreenOn,
    double? eqGraphShare,
  }) => AppSettings(
    language: language ?? this.language,
    theme: theme ?? this.theme,
    showNextStepHints: showNextStepHints ?? this.showNextStepHints,
    showUnconfirmedFunctions: showUnconfirmedFunctions ?? this.showUnconfirmedFunctions,
    muteDuringFirLoad: muteDuringFirLoad ?? this.muteDuringFirLoad,
    ampNetwork: ampNetwork ?? this.ampNetwork,
    ampNetworkName: ampNetworkName ?? this.ampNetworkName,
    keepScreenOn: keepScreenOn ?? this.keepScreenOn,
    eqGraphShare: eqGraphShare ?? this.eqGraphShare,
  );

  Map<String, Object?> toJson() => {
    'language': language.name,
    'theme': theme.name,
    'showNextStepHints': showNextStepHints,
    'showUnconfirmedFunctions': showUnconfirmedFunctions,
    'muteDuringFirLoad': muteDuringFirLoad,
    'ampNetwork': ampNetwork,
    'ampNetworkName': ampNetworkName,
    'keepScreenOn': keepScreenOn,
    'eqGraphShare': eqGraphShare,
  };

  /// Unknown or missing fields fall back to the defaults. The former
  /// `legacyFileConversion` is ignored: the .sd import dialog asks per file
  /// (design v4, DECISIONS 10).
  static AppSettings fromJson(Map<String, Object?> j) {
    T pick<T extends Enum>(List<T> values, Object? name, T fallback) =>
        values.where((v) => v.name == name).firstOrNull ?? fallback;
    bool flag(String key, bool fallback) => j[key] is bool ? j[key] as bool : fallback;
    const d = AppSettings();
    return AppSettings(
      language: pick(AppLanguage.values, j['language'], d.language),
      theme: pick(AppThemeChoice.values, j['theme'], d.theme),
      showNextStepHints: flag('showNextStepHints', d.showNextStepHints),
      showUnconfirmedFunctions: flag('showUnconfirmedFunctions', d.showUnconfirmedFunctions),
      muteDuringFirLoad: flag('muteDuringFirLoad', d.muteDuringFirLoad),
      ampNetwork: j['ampNetwork'] is String ? j['ampNetwork'] as String : d.ampNetwork,
      ampNetworkName: j['ampNetworkName'] is String
          ? j['ampNetworkName'] as String
          : d.ampNetworkName,
      keepScreenOn: flag('keepScreenOn', d.keepScreenOn),
      eqGraphShare: switch (j['eqGraphShare']) {
        final num v when v > 0 && v < 1 => v.toDouble(),
        _ => d.eqGraphShare,
      },
    );
  }

  @override
  bool operator ==(Object other) =>
      other is AppSettings &&
      other.language == language &&
      other.theme == theme &&
      other.showNextStepHints == showNextStepHints &&
      other.showUnconfirmedFunctions == showUnconfirmedFunctions &&
      other.muteDuringFirLoad == muteDuringFirLoad &&
      other.ampNetwork == ampNetwork &&
      other.ampNetworkName == ampNetworkName &&
      other.keepScreenOn == keepScreenOn &&
      other.eqGraphShare == eqGraphShare;

  @override
  int get hashCode => Object.hash(
    language,
    theme,
    showNextStepHints,
    showUnconfirmedFunctions,
    muteDuringFirLoad,
    ampNetwork,
    ampNetworkName,
    keepScreenOn,
    eqGraphShare,
  );
}

/// Where settings live: [FileSettingsStore] in the app, memory in tests.
abstract class SettingsStore {
  Future<AppSettings> load();
  Future<void> save(AppSettings settings);
}

class MemorySettingsStore implements SettingsStore {
  MemorySettingsStore([this._settings = const AppSettings()]);
  AppSettings _settings;

  @override
  Future<AppSettings> load() async => _settings;

  @override
  Future<void> save(AppSettings settings) async => _settings = settings;
}

/// Settings as JSON in the app's support folder. A missing or broken file
/// gives the defaults; writes go through a temporary file.
class FileSettingsStore implements SettingsStore {
  FileSettingsStore(this.file);
  final File file;

  @override
  Future<AppSettings> load() async {
    try {
      final json = jsonDecode(await file.readAsString());
      if (json is Map<String, Object?>) return AppSettings.fromJson(json);
    } on Object {
      // Defaults below.
    }
    return const AppSettings();
  }

  @override
  Future<void> save(AppSettings settings) async {
    await file.parent.create(recursive: true);
    final tmp = File('${file.path}.tmp');
    await tmp.writeAsString(
      const JsonEncoder.withIndent('  ').convert(settings.toJson()),
      flush: true,
    );
    await tmp.rename(file.path);
  }
}
