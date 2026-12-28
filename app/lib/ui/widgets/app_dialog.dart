import 'package:material_ui/material_ui.dart';

import '../l10n_ext.dart';
import '../theme/layout.dart';
import '../theme/tokens.dart';

/// The dialog of design v4 (DECISIONS 14, dialog patterns). A drop-in for
/// [AlertDialog] that keeps the button order of each platform:
///
/// * Callers list the actions in Mac order: side action (link) first, then
///   Abbrechen, the main action last (right). A [TextButton] among the
///   actions (Abbrechen) is drawn as a neutral control button (sheet ds2);
///   the main action is a [FilledButton] or a [HoldButton].
/// * macOS and iPad keep that order (cancel left, action right); Windows
///   reverses it (action left, cancel right).
/// * Esc cancels (the dialog route's dismiss). Enter activates only the
///   focused button; a [HoldButton] never fires on a key press.
///
/// Title = a question naming the thing and the action; the main button
/// carries the action word.
class AppDialog extends StatelessWidget {
  const AppDialog({
    super.key,
    this.icon,
    this.title,
    this.content,
    this.actions,
    this.actionsOverflowAlignment,
  });

  final Widget? icon;
  final Widget? title;
  final Widget? content;
  final List<Widget>? actions;
  final OverflowBarAlignment? actionsOverflowAlignment;

  /// [actions] (given in Mac order) in the order of [platform].
  static List<Widget> ordered(List<Widget> actions, TargetPlatform platform) =>
      platform == TargetPlatform.windows ? actions.reversed.toList() : actions;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final t = AppTokens.of(context);
    final neutral = theme.copyWith(
      textButtonTheme: TextButtonThemeData(
        style: theme.outlinedButtonTheme.style?.copyWith(
          foregroundColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.disabled) ? t.textTertiary : t.textPrimary,
          ),
        ),
      ),
    );
    final a = actions;
    return AlertDialog(
      icon: icon,
      title: title,
      content: content,
      actions: a == null
          ? null
          : [for (final w in ordered(a, theme.platform)) Theme(data: neutral, child: w)],
      actionsOverflowAlignment: actionsOverflowAlignment,
    );
  }
}

/// The red main button of a data-only confirmation (DECISIONS 14: deleting
/// asks once, red "Löschen", no hold). The darker `mute` red, so white
/// text keeps 4.5:1 in both themes (the `error` red reaches only 4.3:1).
class DangerButton extends StatelessWidget {
  const DangerButton({super.key, required this.onPressed, required this.child});

  final VoidCallback? onPressed;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    return FilledButton(
      style: FilledButton.styleFrom(
        backgroundColor: t.mute,
        foregroundColor: const Color(0xFFFFFFFF),
      ),
      onPressed: onPressed,
      child: child,
    );
  }
}

/// One text field with Cancel and a confirm button (rename an amp, change
/// its location). Returns the trimmed text, or null when cancelled. With
/// [allowEmpty] an empty answer is allowed (removes the value).
class TextEntryDialog extends StatefulWidget {
  const TextEntryDialog({
    super.key,
    required this.title,
    required this.label,
    required this.confirm,
    required this.initial,
    this.hint,
    this.allowEmpty = false,
    this.maxLength = 40,
    this.fieldKey,
    this.confirmKey,
  });

  final String title;
  final String label;
  final String confirm;
  final String initial;
  final String? hint;
  final bool allowEmpty;
  final int maxLength;
  final Key? fieldKey;
  final Key? confirmKey;

  static Future<String?> open(BuildContext context, TextEntryDialog dialog) => showDialog<String>(
    context: context,
    builder: (_) => TouchButtons(child: dialog),
  );

  @override
  State<TextEntryDialog> createState() => _TextEntryDialogState();
}

class _TextEntryDialogState extends State<TextEntryDialog> {
  late final TextEditingController _text = TextEditingController(text: widget.initial)
    ..selection = TextSelection(baseOffset: 0, extentOffset: widget.initial.length);

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  bool _ok(String v) => widget.allowEmpty || v.trim().isNotEmpty;

  void _done() {
    final v = _text.text.trim();
    if (_ok(v)) Navigator.of(context).pop(v);
  }

  @override
  Widget build(BuildContext context) {
    return AppDialog(
      title: Text(widget.title),
      content: SizedBox(
        width: 400,
        child: TextField(
          key: widget.fieldKey,
          controller: _text,
          autofocus: true,
          maxLength: widget.maxLength,
          buildCounter: (_, {required currentLength, required isFocused, maxLength}) => null,
          decoration: InputDecoration(labelText: widget.label, helperText: widget.hint),
          onSubmitted: (_) => _done(),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(context.l10n.cancel)),
        ValueListenableBuilder(
          valueListenable: _text,
          builder: (context, v, _) => FilledButton(
            key: widget.confirmKey,
            onPressed: _ok(v.text) ? _done : null,
            child: Text(widget.confirm),
          ),
        ),
      ],
    );
  }
}
