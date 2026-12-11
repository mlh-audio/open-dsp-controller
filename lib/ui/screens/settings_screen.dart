import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app_controller.dart';
import '../../app/settings.dart';
import '../keys.dart';
import '../l10n_ext.dart';
import '../theme/app_theme.dart';
import '../theme/tokens.dart';
import '../widgets/state_badges.dart';
import 'about_screen.dart';

/// Settings skeleton (section 14.1). Entries whose function comes in a
/// later milestone are listed and say so.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final s = controller.settings;
    void update(AppSettings next) => controller.updateSettings(next);

    return ListView(
      key: AppKeys.screenSettings,
      padding: const EdgeInsets.symmetric(vertical: 8),
      children: [
        _Section(l10n.settingsLanguage),
        _Choice<AppLanguage>(
          key: AppKeys.settingsLanguage,
          title: l10n.settingsLanguage,
          value: s.language,
          itemKey: (v) => AppKeys.settingsLanguageItem(v.name),
          items: {
            AppLanguage.system: l10n.languageSystem,
            AppLanguage.english: l10n.languageEnglish,
            AppLanguage.german: l10n.languageGerman,
          },
          onChanged: (v) => update(s.copyWith(language: v)),
        ),
        _Choice<AppThemeChoice>(
          key: AppKeys.settingsTheme,
          title: l10n.settingsTheme,
          value: s.theme,
          itemKey: (v) => AppKeys.settingsThemeItem(v.name),
          items: {
            AppThemeChoice.dark: l10n.themeDark,
            AppThemeChoice.light: l10n.themeLight,
            AppThemeChoice.system: l10n.themeSystem,
          },
          onChanged: (v) => update(s.copyWith(theme: v)),
        ),
        _Section(l10n.settingsNetwork),
        ListTile(
          title: Text(l10n.settingsNetworkInterface),
          subtitle: Text(l10n.settingsNetworkInterfaceAuto),
          enabled: false,
        ),
        ListTile(title: Text(l10n.settingsManualHosts), subtitle: Text(l10n.settingsHostsInShow)),
        _Section(l10n.settingsFunctions),
        SwitchListTile(
          key: AppKeys.settingsShowUnconfirmed,
          title: Text(l10n.settingsShowUnconfirmed),
          subtitle: Text(l10n.settingsShowUnconfirmedHint),
          secondary: const UnconfirmedMarker(),
          value: s.showUnconfirmedFunctions,
          onChanged: (v) => update(s.copyWith(showUnconfirmedFunctions: v)),
        ),
        SwitchListTile(
          key: AppKeys.settingsNextStepHints,
          title: Text(l10n.settingsNextStepHints),
          subtitle: Text(l10n.settingsNextStepHintsHint),
          value: s.showNextStepHints,
          onChanged: (v) => update(s.copyWith(showNextStepHints: v)),
        ),
        SwitchListTile(
          key: AppKeys.settingsOutputLevel,
          title: Text(l10n.settingsOutputLevel),
          value: s.overviewOutputLevel,
          onChanged: (v) => update(s.copyWith(overviewOutputLevel: v)),
        ),
        SwitchListTile(
          key: AppKeys.settingsFirMute,
          title: Text(l10n.settingsFirMute),
          value: s.muteDuringFirLoad,
          onChanged: (v) => update(s.copyWith(muteDuringFirLoad: v)),
        ),
        _Choice<LegacyFileConversion>(
          key: AppKeys.settingsLegacyConversion,
          title: l10n.settingsLegacyConversion,
          value: s.legacyFileConversion,
          itemKey: (v) => ValueKey('settings_legacy_conversion_${v.name}'),
          items: {
            LegacyFileConversion.firmwareConverts: l10n.conversionFirmware,
            LegacyFileConversion.takeLiterally: l10n.conversionLiteral,
          },
          onChanged: (v) => update(s.copyWith(legacyFileConversion: v)),
        ),
        SwitchListTile(
          key: AppKeys.settingsKeepAwake,
          title: Text(l10n.settingsKeepAwake),
          value: s.keepScreenAwake,
          onChanged: (v) => update(s.copyWith(keepScreenAwake: v)),
        ),
        ListTile(
          title: Text(l10n.settingsUiLockPin),
          subtitle: Text(l10n.settingsFollows),
          enabled: false,
        ),
        _Section(l10n.settingsDiagnostics),
        ListTile(
          key: AppKeys.settingsCopyLog,
          leading: const Icon(Icons.copy_all_outlined),
          title: Text(l10n.settingsCopyLog),
          onTap: () async {
            final messenger = ScaffoldMessenger.of(context);
            final text = l10n.logCopied;
            await Clipboard.setData(ClipboardData(text: controller.eventLog.exportText()));
            messenger.showSnackBar(SnackBar(content: Text(text)));
          },
        ),
        ListTile(
          title: Text(l10n.settingsHardwareCheck),
          subtitle: Text(l10n.settingsFollows),
          enabled: false,
        ),
        ListTile(
          key: AppKeys.settingsAbout,
          leading: const Icon(Icons.info_outline),
          title: Text(l10n.settingsAboutLicences),
          onTap: () => AboutScreen.open(context),
        ),
        Padding(
          padding: const EdgeInsets.all(16),
          child: Text(
            l10n.settingsSessionOnly,
            style: AppText.label.copyWith(color: AppTokens.of(context).textSecondary),
          ),
        ),
      ],
    );
  }
}

class _Section extends StatelessWidget {
  const _Section(this.title);
  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: Text(
        title.toUpperCase(),
        style: AppText.sectionLabel.copyWith(color: AppTokens.of(context).textSecondary),
      ),
    );
  }
}

/// A setting with a fixed set of values, as a popup menu (works with mouse,
/// touch and keyboard).
class _Choice<T> extends StatelessWidget {
  const _Choice({
    super.key,
    required this.title,
    required this.value,
    required this.items,
    required this.itemKey,
    required this.onChanged,
  });

  final String title;
  final T value;
  final Map<T, String> items;
  final Key Function(T) itemKey;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<T>(
      tooltip: title,
      initialValue: value,
      onSelected: onChanged,
      itemBuilder: (context) => [
        for (final e in items.entries)
          PopupMenuItem(key: itemKey(e.key), value: e.key, child: Text(e.value)),
      ],
      child: ListTile(
        title: Text(title),
        subtitle: Text(items[value]!),
        trailing: const Icon(Icons.arrow_drop_down),
      ),
    );
  }
}
