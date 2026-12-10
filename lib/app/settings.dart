import 'package:flutter/foundation.dart';

/// App language (section 14.1).
enum AppLanguage { system, english, german }

/// Theme choice; dark is the default (section 11.1).
enum AppThemeChoice { dark, light, system }

/// How the newer platform takes files of the older platform (section 8.2).
enum LegacyFileConversion { firmwareConverts, takeLiterally }

/// App-side settings, stored per user (section 14.1). Not part of the show
/// file.
@immutable
class AppSettings {
  const AppSettings({
    this.language = AppLanguage.system,
    this.theme = AppThemeChoice.dark,
    this.manualHosts = const [],
    this.showUnconfirmedFunctions = false,
    this.overviewOutputLevel = false,
    this.muteDuringFirLoad = true,
    this.legacyFileConversion = LegacyFileConversion.firmwareConverts,
    this.keepScreenAwake = false,
  });

  final AppLanguage language;
  final AppThemeChoice theme;

  /// Manual IPs (loopback allowed, for the emulator bridges).
  final List<String> manualHosts;
  final bool showUnconfirmedFunctions;
  final bool overviewOutputLevel;
  final bool muteDuringFirLoad;
  final LegacyFileConversion legacyFileConversion;

  /// iPadOS only.
  final bool keepScreenAwake;

  AppSettings copyWith({
    AppLanguage? language,
    AppThemeChoice? theme,
    List<String>? manualHosts,
    bool? showUnconfirmedFunctions,
    bool? overviewOutputLevel,
    bool? muteDuringFirLoad,
    LegacyFileConversion? legacyFileConversion,
    bool? keepScreenAwake,
  }) => AppSettings(
    language: language ?? this.language,
    theme: theme ?? this.theme,
    manualHosts: manualHosts ?? this.manualHosts,
    showUnconfirmedFunctions: showUnconfirmedFunctions ?? this.showUnconfirmedFunctions,
    overviewOutputLevel: overviewOutputLevel ?? this.overviewOutputLevel,
    muteDuringFirLoad: muteDuringFirLoad ?? this.muteDuringFirLoad,
    legacyFileConversion: legacyFileConversion ?? this.legacyFileConversion,
    keepScreenAwake: keepScreenAwake ?? this.keepScreenAwake,
  );

  Map<String, Object?> toJson() => {
    'language': language.name,
    'theme': theme.name,
    'manualHosts': manualHosts,
    'showUnconfirmedFunctions': showUnconfirmedFunctions,
    'overviewOutputLevel': overviewOutputLevel,
    'muteDuringFirLoad': muteDuringFirLoad,
    'legacyFileConversion': legacyFileConversion.name,
    'keepScreenAwake': keepScreenAwake,
  };

  /// Unknown or missing fields fall back to the defaults.
  static AppSettings fromJson(Map<String, Object?> j) {
    T pick<T extends Enum>(List<T> values, Object? name, T fallback) =>
        values.where((v) => v.name == name).firstOrNull ?? fallback;
    bool flag(String key, bool fallback) => j[key] is bool ? j[key] as bool : fallback;
    const d = AppSettings();
    return AppSettings(
      language: pick(AppLanguage.values, j['language'], d.language),
      theme: pick(AppThemeChoice.values, j['theme'], d.theme),
      manualHosts: j['manualHosts'] is List
          ? [
              for (final h in j['manualHosts'] as List)
                if (h is String) h,
            ]
          : d.manualHosts,
      showUnconfirmedFunctions: flag('showUnconfirmedFunctions', d.showUnconfirmedFunctions),
      overviewOutputLevel: flag('overviewOutputLevel', d.overviewOutputLevel),
      muteDuringFirLoad: flag('muteDuringFirLoad', d.muteDuringFirLoad),
      legacyFileConversion: pick(
        LegacyFileConversion.values,
        j['legacyFileConversion'],
        d.legacyFileConversion,
      ),
      keepScreenAwake: flag('keepScreenAwake', d.keepScreenAwake),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is AppSettings &&
      other.language == language &&
      other.theme == theme &&
      listEquals(other.manualHosts, manualHosts) &&
      other.showUnconfirmedFunctions == showUnconfirmedFunctions &&
      other.overviewOutputLevel == overviewOutputLevel &&
      other.muteDuringFirLoad == muteDuringFirLoad &&
      other.legacyFileConversion == legacyFileConversion &&
      other.keepScreenAwake == keepScreenAwake;

  @override
  int get hashCode => Object.hash(
    language,
    theme,
    Object.hashAll(manualHosts),
    showUnconfirmedFunctions,
    overviewOutputLevel,
    muteDuringFirLoad,
    legacyFileConversion,
    keepScreenAwake,
  );
}

/// Where settings live. U1 ships only the in-memory store; a file-backed
/// store per platform follows (see CHANGELOG, open points).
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
