import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:open_dsp_controller/ui/theme/app_theme.dart';
import 'package:open_dsp_controller/ui/theme/tokens.dart';
import 'package:open_dsp_controller/ui/widgets/app_dialog.dart';
import 'package:open_dsp_controller/ui/widgets/hold_button.dart';
import 'package:open_dsp_controller/ui/widgets/state_badges.dart';

/// Building blocks of design v4 (sheets ds1 and ds2, DECISIONS 14).
void main() {
  group('status levels', () {
    for (final (name, t) in [('dark', AppTokens.dark), ('light', AppTokens.light)]) {
      test('$name: every level has its own glyph (never colour alone)', () {
        final icons = {for (final l in StatusLevel.values) statusLook(l, t).icon};
        expect(icons, hasLength(StatusLevel.values.length));
      });
    }

    test('normal is calm: info and sending carry no hue', () {
      const t = AppTokens.dark;
      expect(statusLook(StatusLevel.info, t).color, t.textSecondary);
      expect(statusLook(StatusLevel.sending, t).color, t.textSecondary);
      expect(statusLook(StatusLevel.unverified, t).icon, Icons.help_outline);
      expect(statusLook(StatusLevel.error, t).color, t.error);
      expect(statusLook(StatusLevel.muted, t).color, t.mute);
    });
  });

  group('dialog button order', () {
    final actions = [const Text('Abbrechen'), const Text('Umbenennen')];

    test('macOS and iPad: cancel left, action right', () {
      for (final p in [TargetPlatform.macOS, TargetPlatform.iOS]) {
        expect(AppDialog.ordered(actions, p), actions);
      }
    });

    test('Windows: action left, cancel right', () {
      expect(AppDialog.ordered(actions, TargetPlatform.windows), actions.reversed.toList());
    });

    testWidgets('Windows renders the action first', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(Brightness.dark).copyWith(platform: TargetPlatform.windows),
          home: AppDialog(
            title: const Text('Gruppe umbenennen?'),
            actions: [
              TextButton(onPressed: () {}, child: const Text('Abbrechen')),
              FilledButton(onPressed: () {}, child: const Text('Umbenennen')),
            ],
          ),
        ),
      );
      final action = tester.getCenter(find.text('Umbenennen'));
      final cancel = tester.getCenter(find.text('Abbrechen'));
      expect(action.dx, lessThan(cancel.dx));
    });
  });

  group('hold button', () {
    Future<void> pump(WidgetTester tester, HoldLevel level, VoidCallback onConfirmed) =>
        tester.pumpWidget(
          MaterialApp(
            theme: buildAppTheme(Brightness.dark),
            home: Scaffold(
              body: Center(
                child: HoldButton(
                  icon: Icons.play_arrow_rounded,
                  label: 'Szene abrufen',
                  text: 'Szene abrufen',
                  level: level,
                  hold: const Duration(seconds: 2),
                  onConfirmed: onConfirmed,
                ),
              ),
            ),
          ),
        );

    testWidgets('fires only after the full hold; stands in the level colour', (tester) async {
      var fired = 0;
      await pump(tester, HoldLevel.danger, () => fired++);
      // In a dialog it is the main action: red before the hold starts.
      final rest = tester.widgetList<ColoredBox>(find.byType(ColoredBox)).map((b) => b.color);
      expect(rest, contains(AppTokens.dark.mute));
      final before = rest.length;
      final g = await tester.startGesture(tester.getCenter(find.text('Szene abrufen')));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(
        tester.widgetList<ColoredBox>(find.byType(ColoredBox)),
        hasLength(before + 1),
        reason: 'the fill grows over the button',
      );
      expect(fired, 0);
      await tester.pump(const Duration(milliseconds: 1100));
      expect(fired, 1);
      await g.up();
    });

    test('the word on a hold button is readable in both themes', () {
      double contrast(Color a, Color b) {
        final x = a.computeLuminance() + 0.05, y = b.computeLuminance() + 0.05;
        return x > y ? x / y : y / x;
      }

      for (final t in [AppTokens.dark, AppTokens.light]) {
        expect(contrast(Colors.white, t.mute), greaterThanOrEqualTo(4.5));
        expect(contrast(t.onAccent, t.accent), greaterThanOrEqualTo(4.5));
      }
    });

    testWidgets('releasing early cancels', (tester) async {
      var fired = 0;
      await pump(tester, HoldLevel.confirm, () => fired++);
      final g = await tester.startGesture(tester.getCenter(find.text('Szene abrufen')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1500));
      await g.up();
      await tester.pump(const Duration(seconds: 3));
      expect(fired, 0);
    });

    testWidgets('Enter never triggers a hold', (tester) async {
      var fired = 0;
      await pump(tester, HoldLevel.confirm, () => fired++);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump(const Duration(seconds: 3));
      expect(fired, 0);
    });
  });
}
