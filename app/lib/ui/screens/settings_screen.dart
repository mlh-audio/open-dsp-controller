import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app_controller.dart';
import '../../app/app_version.dart';
import '../../app/host_system.dart';
import '../../app/settings.dart';
import '../../core/core.dart' show ShowFormatException;
import '../keys.dart';
import '../l10n_ext.dart';
import '../theme/app_theme.dart';
import '../theme/layout.dart';
import '../theme/tokens.dart';
import '../widgets/app_dialog.dart';
import '../widgets/choice_segments.dart';
import '../widgets/problems.dart' show saveDiagnostics;
import '../widgets/speaker_preset_bar.dart' show SpeakerPresetLibraryDialog;
import '../widgets/state_badges.dart';
import 'about_screen.dart';

/// Settings (design v4 DECISIONS 10, mockups mac_54 and ipad_44): two
/// columns of grouped rows. They belong to this computer or iPad, not to
/// the show. Left: Allgemein, Netzwerk, Bediensperre. Right: Sicherheit
/// beim Senden, Lautsprecher-Presets, Diagnose, App.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final touch = TouchLayout.of(context);
    final s = controller.settings;
    void update(AppSettings next) => controller.updateSettings(next);
    final canKeepOn = controller.hostSystem?.canKeepScreenOn ?? touch;

    final left = [
      _Group(l10n.settingsGeneral, [
        _Row(
          title: l10n.settingsLanguage,
          trailing: _Popup<AppLanguage>(
            key: AppKeys.settingsLanguage,
            label: l10n.settingsLanguage,
            value: s.language,
            itemKey: (v) => AppKeys.settingsLanguageItem(v.name),
            items: {
              AppLanguage.system: l10n.languageSystemCurrent(
                Localizations.localeOf(context).languageCode == 'de'
                    ? l10n.languageGerman
                    : l10n.languageEnglish,
              ),
              AppLanguage.german: l10n.languageGerman,
              AppLanguage.english: l10n.languageEnglish,
            },
            onChanged: (v) => update(s.copyWith(language: v)),
          ),
        ),
        _Row(
          title: l10n.settingsTheme,
          trailing: ChoiceSegments<AppThemeChoice>(
            key: AppKeys.settingsTheme,
            label: l10n.settingsTheme,
            value: s.theme,
            segments: [
              for (final (v, text) in [
                (AppThemeChoice.dark, l10n.themeDark),
                (AppThemeChoice.light, l10n.themeLight),
                (AppThemeChoice.system, l10n.themeSystem),
              ])
                ChoiceSegment(v, text, key: AppKeys.settingsThemeItem(v.name)),
            ],
            onChanged: (v) => update(s.copyWith(theme: v)),
          ),
        ),
        _Row(
          title: l10n.settingsNextStepHints,
          trailing: Switch(
            key: AppKeys.settingsNextStepHints,
            value: s.showNextStepHints,
            onChanged: (v) => update(s.copyWith(showNextStepHints: v)),
          ),
        ),
        if (canKeepOn)
          _Row(
            title: l10n.settingsKeepScreenOn,
            trailing: Switch(
              key: AppKeys.settingsKeepScreenOn,
              value: s.keepScreenOn,
              onChanged: (v) => update(s.copyWith(keepScreenOn: v)),
            ),
          ),
      ]),
      _Group(l10n.settingsNetwork, [_AmpNetworkRow(controller: controller)]),
      _Group(l10n.settingsLockSection, [
        _Row(
          title: l10n.settingsOperateAllowed,
          titleExtra: InfoTip(l10n.settingsOperateAllowedHint),
          trailing: _Value(l10n.settingsOperateAllowedValue),
        ),
        _Row(
          title: l10n.settingsUnlock,
          titleExtra: InfoTip(l10n.settingsUnlockHint),
          trailing: _Value(l10n.settingsUnlockValue),
        ),
      ]),
    ];

    final right = [
      _Group(l10n.settingsSendSafety, [
        _Row(
          title: l10n.settingsFirMute,
          titleExtra: InfoTip(l10n.settingsFirMuteHint),
          trailing: Switch(
            key: AppKeys.settingsFirMute,
            value: s.muteDuringFirLoad,
            onChanged: (v) => update(s.copyWith(muteDuringFirLoad: v)),
          ),
        ),
        _Row(
          title: l10n.settingsShowUnconfirmed,
          titleExtra: UnconfirmedMarker(text: l10n.settingsShowUnconfirmedHint),
          trailing: Switch(
            key: AppKeys.settingsShowUnconfirmed,
            value: s.showUnconfirmedFunctions,
            onChanged: (v) async {
              // Turning on asks once (DECISIONS 10); turning off does not.
              if (v && !await _confirmUnconfirmed(context)) return;
              update(controller.settings.copyWith(showUnconfirmedFunctions: v));
            },
          ),
        ),
      ]),
      _Group(l10n.settingsSpeakerPresets, [
        ListenableBuilder(
          listenable: controller.speakerPresets,
          builder: (context, _) => _Row(
            key: AppKeys.settingsLibrary,
            title: l10n.settingsLibrary,
            trailing: _Link(l10n.settingsLibraryCount(controller.speakerPresets.library.length)),
            onTap: () => showDialog<void>(
              context: context,
              builder: (_) => SpeakerPresetLibraryDialog(controller: controller),
            ),
          ),
        ),
        _Row(
          title: l10n.settingsTransfer,
          trailing: Wrap(
            spacing: AppSpace.s,
            runSpacing: AppSpace.xs,
            children: [
              ListenableBuilder(
                listenable: controller.speakerPresets,
                builder: (context, _) {
                  final empty = controller.speakerPresets.library.isEmpty;
                  final button = OutlinedButton(
                    key: AppKeys.settingsPresetExport,
                    onPressed: empty ? null : () => _exportPresets(context, controller),
                    child: Text(l10n.settingsExport),
                  );
                  return empty ? Tooltip(message: l10n.settingsExportEmpty, child: button) : button;
                },
              ),
              OutlinedButton(
                key: AppKeys.settingsPresetImport,
                onPressed: () => _importPresets(context, controller),
                child: Text(l10n.settingsImport),
              ),
            ],
          ),
        ),
      ]),
      _Group(l10n.settingsShows, [
        _Row(
          title: l10n.settingsAllShows,
          titleExtra: InfoTip(l10n.settingsAllShowsTip),
          trailing: Wrap(
            spacing: AppSpace.s,
            runSpacing: AppSpace.xs,
            children: [
              OutlinedButton(
                key: AppKeys.settingsShowsExport,
                onPressed: controller.recentShows.isEmpty
                    ? null
                    : () => _exportShows(context, controller),
                child: Text(l10n.settingsExport),
              ),
              OutlinedButton(
                key: AppKeys.settingsShowsImport,
                onPressed: () => _importShows(context, controller),
                child: Text(l10n.settingsImport),
              ),
            ],
          ),
        ),
      ]),
      _Group(l10n.settingsDiagnostics, [
        _Row(
          title: l10n.settingsDiagnosticsFile,
          titleExtra: InfoTip(l10n.settingsDiagnosticsFileHint),
          trailing: OutlinedButton(
            key: AppKeys.settingsDiagnosticsFile,
            onPressed: () => saveDiagnostics(context, controller),
            child: Text(l10n.settingsSave),
          ),
        ),
        _Row(
          title: l10n.settingsLog,
          trailing: OutlinedButton(
            key: AppKeys.settingsCopyLog,
            onPressed: () async {
              final messenger = ScaffoldMessenger.of(context);
              final text = l10n.logCopied;
              await Clipboard.setData(ClipboardData(text: controller.eventLog.exportText()));
              messenger.showSnackBar(SnackBar(content: Text(text)));
            },
            child: Text(l10n.settingsCopy),
          ),
        ),
      ]),
      _Group(l10n.settingsApp, [
        _Row(
          key: AppKeys.settingsAbout,
          title: l10n.settingsAbout,
          trailing: _Link(l10n.settingsAboutValue(appVersion)),
          onTap: () => AboutScreen.open(context),
        ),
      ]),
    ];

    final pad = touch ? AppSpace.xl : AppSpace.l;
    return LayoutBuilder(
      key: AppKeys.screenSettings,
      builder: (context, box) {
        // Two columns like mac_54 / ipad_44 (landscape); one column on a
        // small window or the iPad upright, so rows keep their width.
        final twoColumns = box.maxWidth >= 1000;
        // Short page: all rows are built (no lazy list), so a search or a
        // test finds every setting.
        return TouchButtons(
          child: SingleChildScrollView(
            padding: EdgeInsets.all(pad),
            child: twoColumns
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: Column(children: left)),
                      SizedBox(width: pad),
                      Expanded(child: Column(children: right)),
                    ],
                  )
                : Column(children: [...left, ...right]),
          ),
        );
      },
    );
  }
}

Future<bool> _confirmUnconfirmed(BuildContext context) async {
  final l10n = context.l10n;
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => AppDialog(
      key: AppKeys.settingsUnconfirmedDialog,
      title: Text(l10n.settingsShowUnconfirmed),
      content: SizedBox(width: 420, child: Text(l10n.settingsShowUnconfirmedConfirm)),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l10n.cancel)),
        FilledButton(
          key: AppKeys.settingsUnconfirmedConfirm,
          onPressed: () => Navigator.pop(context, true),
          child: Text(l10n.settingsShowUnconfirmedOn),
        ),
      ],
    ),
  );
  return ok ?? false;
}

void _sayShows(ScaffoldMessengerState messenger, String text) => messenger
  ..hideCurrentSnackBar()
  ..showSnackBar(SnackBar(key: AppKeys.settingsShowsResult, content: Text(text)));

Future<void> _exportShows(BuildContext context, AppController c) async {
  final l10n = context.l10n;
  final messenger = ScaffoldMessenger.of(context);
  // The ISO date sorts by itself in a folder of backups.
  final day = c.eventLog.now().toLocal().toIso8601String().substring(0, 10);
  final r = await c.exportAllShows('${l10n.settingsShows} $day');
  if (r == null) return;
  _sayShows(
    messenger,
    [
      l10n.settingsShowsExported(r.shows),
      if (r.unreadable > 0) l10n.settingsShowsUnreadable(r.unreadable),
    ].join(' · '),
  );
}

Future<void> _importShows(BuildContext context, AppController c) async {
  final l10n = context.l10n;
  final messenger = ScaffoldMessenger.of(context);
  try {
    final r = await c.importAllShows();
    if (r == null) return;
    _sayShows(
      messenger,
      [
        l10n.settingsShowsImported(r.added),
        if (r.known > 0) l10n.settingsImportedKnown(r.known),
        if (r.renamed > 0) l10n.settingsImportedRenamed(r.renamed),
        if (r.unreadable > 0) l10n.settingsShowsUnreadable(r.unreadable),
      ].join(' · '),
    );
  } on Object {
    _sayShows(messenger, l10n.settingsShowsBadFile);
  }
}

Future<void> _exportPresets(BuildContext context, AppController c) async {
  final l10n = context.l10n;
  final messenger = ScaffoldMessenger.of(context);
  final count = c.speakerPresets.library.length;
  final done = l10n.settingsExported(count);
  final failed = l10n.settingsExportFailed;
  final name = '${l10n.settingsSpeakerPresets}.$speakerPresetFileExtension';
  try {
    final where = await c.showFiles.saveSpeakerPresets(name, c.speakerPresets.exportLibrary());
    if (where == null) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(done)));
  } on Object {
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(failed)));
  }
}

Future<void> _importPresets(BuildContext context, AppController c) async {
  final l10n = context.l10n;
  final messenger = ScaffoldMessenger.of(context);
  final picked = await c.showFiles.openSpeakerPresets();
  if (picked == null) return;
  String text;
  if (picked.bytes.length > speakerPresetFileMaxBytes) {
    text = l10n.settingsImportBadFile;
  } else {
    try {
      final r = await c.speakerPresets.importLibrary(picked.bytes);
      text = [
        l10n.settingsImported(r.added),
        if (r.known > 0) l10n.settingsImportedKnown(r.known),
        if (r.renamed > 0) l10n.settingsImportedRenamed(r.renamed),
      ].join(' · ');
    } on ShowFormatException {
      text = l10n.settingsImportBadFile;
    }
  }
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(key: AppKeys.settingsPresetImportResult, content: Text(text)));
}

/// "Netzwerk für die Amps": Automatisch or one connection, with what was
/// found below the title (DECISIONS 10, gap A6).
class _AmpNetworkRow extends StatelessWidget {
  const _AmpNetworkRow({required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final touch = TouchLayout.of(context);
    final s = controller.settings;
    final list = controller.interfaces;
    String label(HostInterface i) => interfaceLabel(context, i);
    final chosen = controller.ampInterface;
    final missing = controller.ampInterfaceMissing;

    final String hint;
    final missingName = s.ampNetworkName.isEmpty ? s.ampNetwork : s.ampNetworkName;
    if (missing) {
      hint = l10n.settingsAmpNetworkMissing(missingName);
    } else if (chosen != null) {
      hint = '${label(chosen)} · ${chosen.address}';
    } else if (list.isEmpty) {
      hint = l10n.settingsAmpNetworkNone;
    } else if (list.length == 1 && touch) {
      hint = '${label(list.single)} · ${list.single.address}';
    } else {
      hint = l10n.settingsAmpNetworkFound(
        [for (final i in list) '${label(i)} ${i.address}'].join(' · '),
      );
    }

    final items = <String, String>{
      '': touch ? l10n.settingsAmpNetworkAutoShort : l10n.settingsAmpNetworkAuto,
      for (final i in list) i.id: '${label(i)} · ${i.address}',
      if (missing) s.ampNetwork: l10n.settingsAmpNetworkNotConnected(missingName),
    };
    return _Row(
      title: l10n.settingsAmpNetwork,
      hint: hint,
      hintLevel: missing ? StatusLevel.warning : null,
      trailing: _Popup<String>(
        key: AppKeys.settingsAmpNetwork,
        label: l10n.settingsAmpNetwork,
        value: s.ampNetwork,
        itemKey: (v) => AppKeys.settingsAmpNetworkItem(v.isEmpty ? 'auto' : v),
        items: items,
        // The button shows the connection's name only; the menu adds the IP.
        shown: s.ampNetwork.isEmpty
            ? items['']!
            : chosen != null
            ? label(chosen)
            : items[s.ampNetwork]!,
        onChanged: (v) {
          final i = list.where((i) => i.id == v).firstOrNull;
          controller.updateSettings(
            s.copyWith(
              ampNetwork: v,
              ampNetworkName: i == null ? (v.isEmpty ? '' : null) : label(i),
            ),
          );
        },
      ),
    );
  }
}

/// "Ethernet", "WLAN" or the system name of a connection.
String interfaceLabel(BuildContext context, HostInterface i) {
  if (i.name.isNotEmpty) return i.name;
  final l10n = context.l10n;
  return switch (i.kind) {
    HostInterfaceKind.wifi => l10n.netKindWifi,
    HostInterfaceKind.ethernet => l10n.netKindEthernet,
    HostInterfaceKind.other => i.id,
  };
}

/// A titled group of rows on one card.
class _Group extends StatelessWidget {
  const _Group(this.title, this.rows);

  final String title;
  final List<Widget> rows;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpace.l),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: AppSpace.xs, bottom: AppSpace.s),
            child: Semantics(
              header: true,
              child: Text(
                title,
                style: AppText.body.copyWith(color: t.textSecondary, fontWeight: FontWeight.w600),
              ),
            ),
          ),
          Container(
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: t.bgSurface,
              borderRadius: BorderRadius.circular(AppRadii.card),
              border: Border.all(color: t.borderHairline),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < rows.length; i++) ...[
                  if (i > 0) Divider(height: 1, thickness: 1, color: t.borderHairline),
                  rows[i],
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// One setting: title, optional hint line, control on the right.
class _Row extends StatelessWidget {
  const _Row({
    super.key,
    required this.title,
    this.hint,
    this.hintLevel,
    this.titleExtra,
    this.trailing,
    this.onTap,
  });

  final String title;
  final String? hint;
  final StatusLevel? hintLevel;
  final Widget? titleExtra;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final touch = TouchLayout.of(context);
    final fs = touch ? 16.0 : 13.5;
    final text = Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Flexible(
              child: Text(
                title,
                style: AppText.body.copyWith(color: t.textPrimary, fontSize: fs),
              ),
            ),
            if (titleExtra != null) ...[const SizedBox(width: AppSpace.s), titleExtra!],
          ],
        ),
        if (hint != null) ...[
          const SizedBox(height: 2),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (hintLevel != null) ...[
                Padding(
                  padding: const EdgeInsets.only(top: 1),
                  child: StatusIcon(statusLook(hintLevel!, t), size: 14),
                ),
                const SizedBox(width: AppSpace.xs),
              ],
              Expanded(
                child: Text(
                  hint!,
                  style: AppText.label.copyWith(color: t.textSecondary, fontSize: fs - 1.5),
                ),
              ),
            ],
          ),
        ],
      ],
    );
    final row = ConstrainedBox(
      constraints: BoxConstraints(minHeight: touch ? 56 : 40),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: AppSpace.l,
          vertical: hint != null ? AppSpace.s : AppSpace.xs,
        ),
        child: LayoutBuilder(
          builder: (context, box) {
            if (trailing == null) return text;
            // Never wider than the row: a long translation shrinks the
            // control a little instead of running out of the card.
            final control = FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: trailing,
            );
            // Narrow column: the control goes under the text, on the right.
            if (box.maxWidth < 300) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  text,
                  const SizedBox(height: AppSpace.s),
                  Align(alignment: Alignment.centerRight, child: control),
                ],
              );
            }
            return Row(
              children: [
                Expanded(child: text),
                const SizedBox(width: AppSpace.m),
                ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: box.maxWidth * 0.6),
                  child: control,
                ),
              ],
            );
          },
        ),
      ),
    );
    if (onTap == null) return row;
    return Semantics(
      button: true,
      child: InkWell(onTap: onTap, child: row),
    );
  }
}

/// A fixed value on the right (`2 s halten`).
class _Value extends StatelessWidget {
  const _Value(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final fs = TouchLayout.of(context) ? 15.5 : 13.0;
    return Text(
      text,
      style: AppText.body.copyWith(color: t.textSecondary, fontSize: fs),
    );
  }
}

/// `12 Presets ›`: a value that opens more.
class _Link extends StatelessWidget {
  const _Link(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final fs = TouchLayout.of(context) ? 15.5 : 13.0;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          text,
          style: AppText.body.copyWith(color: t.textSecondary, fontSize: fs),
        ),
        Icon(Icons.chevron_right, size: fs + 3, color: t.textTertiary),
      ],
    );
  }
}

/// A pop-up button (`⇕ Wie System (Deutsch)`) for a setting with a few
/// values; works with mouse, touch and keyboard.
class _Popup<T> extends StatelessWidget {
  const _Popup({
    super.key,
    required this.label,
    required this.value,
    required this.items,
    required this.itemKey,
    required this.onChanged,
    this.shown,
  });

  final String label;
  final T value;
  final Map<T, String> items;
  final Key Function(T) itemKey;
  final ValueChanged<T> onChanged;

  /// Text on the button; the chosen item's text when null.
  final String? shown;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final touch = TouchLayout.of(context);
    final fs = touch ? 15.5 : 13.0;
    return PopupMenuButton<T>(
      tooltip: label,
      initialValue: value,
      onSelected: onChanged,
      itemBuilder: (context) => [
        for (final e in items.entries)
          PopupMenuItem(key: itemKey(e.key), value: e.key, child: Text(e.value)),
      ],
      child: Container(
        height: touch ? 44 : 28,
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.m),
        decoration: BoxDecoration(
          color: t.bgControl,
          borderRadius: BorderRadius.circular(AppRadii.control),
          border: Border.all(color: t.borderHairline),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.unfold_more, size: fs + 1, color: t.textSecondary),
            const SizedBox(width: AppSpace.s),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 260),
              child: Text(
                shown ?? items[value] ?? '',
                overflow: TextOverflow.ellipsis,
                style: AppText.body.copyWith(
                  color: t.textPrimary,
                  fontSize: fs,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
