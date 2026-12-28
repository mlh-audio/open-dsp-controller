// Taps everything: walks through the pages, taps every control that has a
// key, then every control of the dialog or menu that opened, and demands
// that nothing throws, nothing overflows and the app stays usable.
//
// It knows nothing about what a control should do (that is the job of the
// page scenarios); it finds the crash nobody thought of.

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:open_dsp_controller/app/app_controller.dart';

import 'stage.dart';

class Crawler {
  Crawler(this.s, {this.skip = const []});

  final Stage s;

  /// Keys (as text) that leave the show or the page set on purpose.
  final List<Pattern> skip;

  /// Every key tapped, in order.
  final List<String> tapped = [];

  /// What went wrong: control path and first line of the error.
  final List<String> failures = [];

  WidgetTester get _t => s.tester;

  bool _skipped(String k) => skip.any((p) => p.allMatches(k).isNotEmpty);

  /// Text keys of everything that reacts to a tap: what can be hit now, or
  /// with [hidden] also what must be scrolled into view first.
  List<String> _controls({bool hidden = false}) {
    final out = <String>{};
    for (final e in find.byWidgetPredicate((w) => w.key is ValueKey<String>).evaluate()) {
      final k = (e.widget.key! as ValueKey<String>).value;
      if (_skipped(k) || out.contains(k)) continue;
      final own = _reacts(e.widget);
      var child = false;
      if (!own) {
        // A keyed wrapper around exactly one control (tooltip, padding …).
        var n = 0;
        void visit(Element c) {
          if (c.widget.key is ValueKey<String>) {
            n = 99;
            return;
          }
          if (_reacts(c.widget)) {
            n++;
            return;
          }
          c.visitChildren(visit);
        }

        e.visitChildren(visit);
        child = n == 1;
      }
      if (!own && !child) continue;
      if (!hidden && find.byKey(ValueKey(k)).hitTestable().evaluate().isEmpty) continue;
      out.add(k);
    }
    return out.toList();
  }

  static bool _reacts(Widget w) => switch (w) {
    ButtonStyleButton(:final onPressed) => onPressed != null,
    IconButton(:final onPressed) => onPressed != null,
    InkResponse(:final onTap) => onTap != null,
    GestureDetector(:final onTap, :final onTapUp) => onTap != null || onTapUp != null,
    Switch(:final onChanged) => onChanged != null,
    Checkbox(:final onChanged) => onChanged != null,
    PopupMenuItem(:final enabled) => enabled,
    _ => false,
  };

  /// Scrolls the control into view; false when it is gone or covered.
  Future<bool> _show(String k) async {
    final f = find.byKey(ValueKey(k));
    if (f.evaluate().isEmpty) return false;
    if (f.hitTestable().evaluate().isEmpty) {
      await _t.ensureVisible(f.first);
      await _t.pump();
    }
    return f.hitTestable().evaluate().isNotEmpty;
  }

  Future<void> _tap(String k, String path) async {
    tapped.add(k);
    await _t.tap(find.byKey(ValueKey(k)).hitTestable().first, warnIfMissed: false);
    await s.h.settle(const Duration(milliseconds: 500));
    _check(path);
  }

  void _check(String path) {
    for (Object? e = _t.takeException(); e != null; e = _t.takeException()) {
      failures.add('$path: ${'$e'.split('\n').take(3).join(' ')}');
    }
  }

  /// Closes dialogs, menus and text entries.
  Future<void> _close() async {
    for (var i = 0; i < 4 && _open; i++) {
      await _t.sendKeyEvent(LogicalKeyboardKey.escape);
      await s.h.settle(const Duration(milliseconds: 300));
    }
    if (_open) {
      _t.state<NavigatorState>(find.byType(Navigator).first).popUntil((r) => r.isFirst);
      await s.h.settle(const Duration(milliseconds: 300));
    }
  }

  /// A dialog, menu or full page lies over the app.
  bool get _open => _t.state<NavigatorState>(find.byType(Navigator).first).canPop();

  /// Crawls the page [open] shows. [name] is for the messages.
  Future<void> page(String name, Future<void> Function() open) async {
    Future<Set<String>> enter() async {
      await _close();
      // A lock tapped on the way would hide everything after it.
      s.h.controller.setLevel(OperatingLevel.edit);
      try {
        await open();
      } on Object catch (e) {
        fail('$name is not reachable after ${tapped.reversed.take(3).toList()}: $e');
      }
      await s.h.settle(const Duration(milliseconds: 300));
      _check(name);
      return _controls().toSet();
    }

    await enter();
    final first = _controls(hidden: true);
    for (final k in first) {
      final before = await enter();
      if (!await _show(k)) continue;
      await _tap(k, '$name > $k');
      final second = _controls().where((c) => !before.contains(c)).toList();
      if (!_open) continue;
      for (final c in second) {
        if (!_controls().contains(c)) {
          await enter();
          if (!await _show(k)) break;
          await _tap(k, '$name > $k');
        }
        if (!_controls().contains(c)) continue;
        await _tap(c, '$name > $k > $c');
      }
    }
    await _close();
  }
}
