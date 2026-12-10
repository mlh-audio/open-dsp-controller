import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:open_dsp_controller/app/fleet.dart';
import 'package:open_dsp_controller/core/core.dart';
import 'package:open_dsp_controller/ui/l10n_ext.dart';
import 'package:open_dsp_controller/ui/theme/app_theme.dart';
import 'package:open_dsp_controller/ui/widgets/level_meter.dart';
import 'package:open_dsp_controller/ui/widgets/state_badges.dart';
import 'package:open_dsp_controller/ui/widgets/sync_parameter_field.dart';

Widget host(Widget child, {Locale locale = const Locale('en')}) => MaterialApp(
  theme: buildAppTheme(Brightness.dark),
  locale: locale,
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: Scaffold(body: Center(child: child)),
);

void main() {
  testWidgets('every device state has its own icon and a word', (tester) async {
    final icons = <IconData>{};
    for (final h in FleetHealth.values) {
      await tester.pumpWidget(host(HealthBadge(h)));
      final icon = tester.widget<Icon>(find.byType(Icon)).icon!;
      icons.add(icon);
      final l10n = AppLocalizations.of(tester.element(find.byType(HealthBadge)));
      expect(find.text(l10n.health(h)), findsOneWidget, reason: h.name);
      expect(find.bySemanticsLabel(l10n.health(h)), findsOneWidget);
    }
    expect(icons.length, FleetHealth.values.length);
  });

  testWidgets('confirmed parameters carry no glyph, others do', (tester) async {
    await tester.pumpWidget(host(const ParameterStateGlyph(ParameterSyncState.confirmed)));
    expect(find.byType(Icon), findsNothing);
    for (final s in ParameterSyncState.values.where((s) => s != ParameterSyncState.confirmed)) {
      await tester.pumpWidget(host(ParameterStateGlyph(s)));
      expect(find.byType(Icon), findsOneWidget, reason: s.name);
    }
  });

  testWidgets('channel status words are localised (German)', (tester) async {
    await tester.pumpWidget(
      host(
        ChannelStatusChip(ChannelStatus.decode(PlatformGeneration.v118, 3)),
        locale: const Locale('de'),
      ),
    );
    expect(find.text('Keine Last (Hinweis)'), findsOneWidget);
  });

  testWidgets('stale meter is announced by its label only', (tester) async {
    await tester.pumpWidget(
      host(
        const SizedBox(
          width: 200,
          child: LevelMeter(level: 0.5, stale: true, semanticsLabel: 'Out 1 signal'),
        ),
      ),
    );
    expect(find.bySemanticsLabel('Out 1 signal'), findsOneWidget);
  });

  group('SyncParameterField', () {
    testWidgets('shows the device value in the locale format with state', (tester) async {
      await tester.pumpWidget(
        host(
          const SyncParameterField(
            label: 'Volume',
            value: -3.5,
            unit: 'dB',
            state: ParameterSyncState.deviating,
          ),
          locale: const Locale('de'),
        ),
      );
      expect(find.text('−3,5 dB'), findsOneWidget);
      expect(find.bySemanticsLabel('Volume, −3,5 dB, abweichend'), findsOneWidget);
    });

    testWidgets('numeric entry accepts comma, rejects out of range', (tester) async {
      final submitted = <double>[];
      await tester.pumpWidget(
        host(
          SyncParameterField(
            label: 'Volume',
            value: 0,
            unit: 'dB',
            state: ParameterSyncState.confirmed,
            min: -60,
            max: 15,
            onSubmitted: submitted.add,
          ),
        ),
      );
      await tester.tap(find.byType(SyncParameterField));
      await tester.pump();
      await tester.enterText(find.byType(TextField), '99');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();
      expect(submitted, isEmpty);
      await tester.enterText(find.byType(TextField), '-2,5');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();
      expect(submitted, [-2.5]);
      // The field still shows the device value until a read-back arrives.
      expect(find.text('0.0 dB'), findsOneWidget);
    });
  });

  group('numbers', () {
    test('format follows the locale and uses a real minus', () {
      expect(formatNumber(-3.5, 'de'), '−3,5');
      expect(formatNumber(-3.5, 'en'), '−3.5');
      expect(formatNumber(-0.01, 'en'), '0.0');
      expect(formatNumber(1200, 'de', decimals: 0), '1.200');
    });

    test('parse accepts comma and dot, nothing else', () {
      expect(parseNumber('-3,5'), -3.5);
      expect(parseNumber(' 2.25 '), 2.25);
      expect(parseNumber('−6'), -6);
      expect(parseNumber('.5'), 0.5);
      expect(parseNumber('1.200,5'), isNull);
      expect(parseNumber('abc'), isNull);
      expect(parseNumber(''), isNull);
    });
  });
}
