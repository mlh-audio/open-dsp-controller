import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Marks a control that stays usable in "Betrieb" (DECISIONS 10): level,
/// mute and scene recall. Everything else under an active [OperateGate]
/// is view only.
class OperateAllowed extends SingleChildRenderObjectWidget {
  const OperateAllowed({super.key, super.child});

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderOperateAllowed();
}

class _RenderOperateAllowed extends RenderProxyBox {}

/// Whether [context] sits inside an [OperateAllowed] control.
bool isOperateAllowed(BuildContext context) =>
    context.findAncestorWidgetOfExactType<OperateAllowed>() != null;

/// Keyboard focus under an [OperateGate] (DECISIONS 10).
///
/// [level] none: normal reading order. Betrieb ([allowOperate]): Tab and
/// arrow keys only reach [OperateAllowed] controls, so level and mute can
/// still be typed. Gesperrt ([locked]): nothing below takes focus.
class OperateFocus extends StatefulWidget {
  const OperateFocus({
    super.key,
    required this.locked,
    required this.allowOperate,
    required this.child,
  });

  final bool locked;
  final bool allowOperate;
  final Widget child;

  @override
  State<OperateFocus> createState() => _OperateFocusState();
}

class _OperateFocusState extends State<OperateFocus> {
  final _scope = FocusNode(skipTraversal: true, canRequestFocus: false);

  bool get _operate => widget.locked && widget.allowOperate;

  @override
  void didUpdateWidget(OperateFocus old) {
    super.didUpdateWidget(old);
    // A control that is locked now gives its focus up (a half typed
    // value in a field that is view only from here on).
    final f = FocusManager.instance.primaryFocus;
    final ctx = f?.context;
    if (_operate && f != null && ctx != null && f.ancestors.contains(_scope)) {
      if (!isOperateAllowed(ctx)) f.unfocus();
    }
  }

  @override
  void dispose() {
    _scope.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Focus(
    focusNode: _scope,
    child: ExcludeFocus(
      excluding: widget.locked && !widget.allowOperate,
      child: FocusTraversalGroup(
        policy: _operate ? OperateTraversalPolicy() : ReadingOrderTraversalPolicy(),
        child: widget.child,
      ),
    ),
  );
}

/// Reading order over the [OperateAllowed] controls only.
class OperateTraversalPolicy extends ReadingOrderTraversalPolicy {
  @override
  Iterable<FocusNode> sortDescendants(Iterable<FocusNode> descendants, FocusNode currentNode) =>
      super.sortDescendants(
        descendants.where((n) => n.context != null && isOperateAllowed(n.context!)),
        currentNode,
      );
}

/// The operating lock over the screen and the inspector (DECISIONS 10).
///
/// [allowOperate] (Betrieb): a pointer that lands on an [OperateAllowed]
/// control goes through; every other control ignores it. Without it
/// (Gesperrt) no control gets a pointer. Scrolling keeps working in both:
/// the scroll views take the pointer, the controls inside them do not.
/// [onBlocked] is called when a press hits a locked control, so the app can
/// say why nothing happens.
class OperateGate extends SingleChildRenderObjectWidget {
  const OperateGate({
    super.key,
    required this.active,
    this.allowOperate = false,
    this.onBlocked,
    super.child,
  });

  final bool active;
  final bool allowOperate;
  final VoidCallback? onBlocked;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      RenderOperateGate(active: active, allowOperate: allowOperate, onBlocked: onBlocked);

  @override
  void updateRenderObject(BuildContext context, RenderOperateGate renderObject) {
    renderObject
      ..active = active
      ..allowOperate = allowOperate
      ..onBlocked = onBlocked;
  }
}

/// Render object of [OperateGate].
class RenderOperateGate extends RenderProxyBox {
  RenderOperateGate({required this.active, required this.allowOperate, this.onBlocked});

  bool active;
  bool allowOperate;
  VoidCallback? onBlocked;

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) {
    if (!active) return super.hitTest(result, position: position);
    if (!size.contains(position)) return false;
    final probe = BoxHitTestResult();
    final c = child;
    if (c == null || !c.hitTest(probe, position: position)) return false;
    final path = probe.path.toList();
    if (allowOperate && path.any((e) => e.target is _RenderOperateAllowed)) {
      return super.hitTest(result, position: position);
    }
    // The path runs from the deepest target outwards. Keep the innermost
    // scroll view and everything around it (scrolling), drop the controls
    // inside it.
    final viewport = path.indexWhere((e) => e.target is RenderAbstractViewport);
    if (viewport >= 0) {
      for (final e in path.skip(viewport)) {
        final transform = e.transform;
        // Copy the entry with its type: render boxes and slivers expect
        // their own entry (local position). Its transform is relative to
        // this gate, so put it on top of the transform around the gate.
        final copy = _copy(e);
        if (transform == null) {
          result.add(copy);
        } else {
          result.addWithRawTransform(
            transform: transform,
            position: position,
            hitTest: (result, _) {
              result.add(copy);
              return true;
            },
          );
        }
      }
    }
    // A control was under the pointer (something that handles pointers or
    // hover inside the dropped part), not just text or the scroll view.
    final dropped = viewport < 0 ? path : path.take(viewport);
    final blocked = dropped.any(
      (e) => e.target is RenderPointerListener || e.target is RenderMouseRegion,
    );
    result.add(_GateEntry(this, position, blocked: blocked));
    return true;
  }

  static HitTestEntry _copy(HitTestEntry e) => switch (e) {
    BoxHitTestEntry(:final target, :final localPosition) => BoxHitTestEntry(target, localPosition),
    SliverHitTestEntry(:final target, :final mainAxisPosition, :final crossAxisPosition) =>
      SliverHitTestEntry(
        target,
        mainAxisPosition: mainAxisPosition,
        crossAxisPosition: crossAxisPosition,
      ),
    _ => HitTestEntry(e.target),
  };

  @override
  void handleEvent(PointerEvent event, HitTestEntry entry) {
    if (event is PointerDownEvent && entry is _GateEntry && entry.blocked) onBlocked?.call();
  }
}

class _GateEntry extends BoxHitTestEntry {
  _GateEntry(super.target, super.localPosition, {required this.blocked});
  final bool blocked;
}
