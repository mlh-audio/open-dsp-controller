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

    testWidgets('fires only after the full hold; the fill uses the level colour', (tester) async {
      var fired = 0;
      await pump(tester, HoldLevel.danger, () => fired++);
      final g = await tester.startGesture(tester.getCenter(find.text('Szene abrufen')));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      final fill = tester.widgetList<ColoredBox>(find.byType(ColoredBox)).map((b) => b.color);
      expect(fill, contains(AppTokens.dark.error));
      expect(fired, 0);
      await tester.pump(const Duration(milliseconds: 1100));
      expect(fired, 1);
      await g.up();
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
