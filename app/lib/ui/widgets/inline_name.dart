import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import '../theme/tokens.dart';

/// Inline renaming (addendum 4.2): double-click (iPad: long press) turns
/// the name into a text field. Enter or leaving the field keeps the new
/// name, Escape keeps the old one. An empty name is not taken.
///
/// [child] is the normal look; without it the name is shown in [style].
/// [onTap] keeps a single tap for what the name did before (for example
/// opening the channel).
class InlineName extends StatefulWidget {
  const InlineName({
    super.key,
    required this.value,
    required this.onSubmit,
    required this.semanticsLabel,
    required this.fieldKey,
    this.enabled = true,
    this.style,
    this.placeholder,
    this.maxLength,
    this.allowEmpty = false,
    this.onTap,
    this.child,
  });

  final String value;
  final ValueChanged<String> onSubmit;

  /// Read by screen readers, for example `Amp name, Demo Amp 1`; the hint
  /// to rename is added.
  final String semanticsLabel;

  /// Key of the text field while editing (tests type into it).
  final Key fieldKey;
  final bool enabled;
  final TextStyle? style;

  /// Shown dimmed when [value] is empty (for example `Add location`).
  final String? placeholder;
  final int? maxLength;

  /// Locations may be cleared; names may not.
  final bool allowEmpty;
  final VoidCallback? onTap;
  final Widget? child;

  @override
  State<InlineName> createState() => _InlineNameState();
}

class _InlineNameState extends State<InlineName> {
  bool _editing = false;
  late final TextEditingController _text = TextEditingController();
  late final FocusNode _focus = FocusNode()..addListener(_focusChanged);

  void _start() {
    if (!widget.enabled) return;
    _text.text = widget.value;
    _text.selection = TextSelection(baseOffset: 0, extentOffset: widget.value.length);
    setState(() => _editing = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focus.requestFocus();
    });
  }

  void _commit() {
    if (!_editing) return;
    final next = _text.text.trim();
    setState(() => _editing = false);
    if (next == widget.value.trim()) return;
    if (next.isEmpty && !widget.allowEmpty) return;
    widget.onSubmit(next);
  }

  void _cancel() {
    if (!_editing) return;
    setState(() => _editing = false);
  }

  void _focusChanged() {
    if (!_focus.hasFocus) _commit();
  }

  @override
  void dispose() {
    _focus.dispose();
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final style = widget.style ?? AppText.body.copyWith(color: t.textPrimary);
    if (_editing) {
      return CallbackShortcuts(
        bindings: {const SingleActivator(LogicalKeyboardKey.escape): _cancel},
        child: TextField(
          key: widget.fieldKey,
          controller: _text,
          focusNode: _focus,
          style: style,
          maxLength: widget.maxLength,
          maxLengthEnforcement: MaxLengthEnforcement.enforced,
          decoration: const InputDecoration(
            isDense: true,
            counterText: '',
            contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          ),
          onSubmitted: (_) => _commit(),
        ),
      );
    }
    final empty = widget.value.isEmpty;
    final shown =
        widget.child ??
        Text(
          empty ? (widget.placeholder ?? '') : widget.value,
          style: empty ? style.copyWith(color: t.textTertiary) : style,
          overflow: TextOverflow.ellipsis,
        );
    return Semantics(
      label: widget.semanticsLabel,
      button: widget.onTap != null,
      onTap: widget.onTap,
      onLongPress: widget.enabled ? _start : null,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        onDoubleTap: widget.enabled ? _start : null,
        onLongPress: widget.enabled ? _start : null,
        child: MouseRegion(
          cursor: widget.enabled ? SystemMouseCursors.text : MouseCursor.defer,
          child: shown,
        ),
      ),
    );
  }
}
