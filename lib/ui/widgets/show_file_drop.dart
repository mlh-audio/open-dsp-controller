import 'dart:async';
import 'dart:io' show File;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app_controller.dart';
import '../keys.dart';
import '../l10n_ext.dart';
import '../theme/app_theme.dart';
import '../theme/tokens.dart';

/// Show files dragged into the window (design v4 section 1, start screen).
/// The native side ([nativeFilesChannel]) reports `dropEntered`,
/// `dropExited` and `dropped`; `dropped` carries a list of files, each a map
/// with `name` and either `bytes` (macOS reads the file itself: the sandbox
/// lets the app read a dropped file only there; `tooLarge` instead when it
/// is over [showFileMaxBytes]) or `path` (Windows). The
/// first file that is not too large is handed to [onDropped]; the app then
/// reads it like "Show-Datei öffnen …".
///
/// iPad has no drop target here (it would need a native drop interaction);
/// show files come in through "Show-Datei öffnen …" there.
class ShowFileDropTarget extends StatefulWidget {
  const ShowFileDropTarget({
    super.key,
    required this.enabled,
    required this.onDropped,
    required this.child,
  });

  final bool enabled;
  final ValueChanged<PickedFile> onDropped;
  final Widget child;

  @override
  State<ShowFileDropTarget> createState() => _ShowFileDropTargetState();
}

class _ShowFileDropTargetState extends State<ShowFileDropTarget> {
  bool _over = false;

  @override
  void initState() {
    super.initState();
    if (widget.enabled) nativeFilesChannel.setMethodCallHandler(_handle);
  }

  @override
  void didUpdateWidget(ShowFileDropTarget old) {
    super.didUpdateWidget(old);
    if (old.enabled != widget.enabled) {
      nativeFilesChannel.setMethodCallHandler(widget.enabled ? _handle : null);
    }
  }

  @override
  void dispose() {
    if (widget.enabled) nativeFilesChannel.setMethodCallHandler(null);
    super.dispose();
  }

  Future<Object?> _handle(MethodCall call) async {
    if (!mounted) return null;
    switch (call.method) {
      case 'dropEntered':
        setState(() => _over = true);
      case 'dropExited':
        setState(() => _over = false);
      case 'dropped':
        setState(() => _over = false);
        final file = await pickedFromDrop(call.arguments);
        if (file != null && mounted) widget.onDropped(file);
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    return Stack(
      children: [
        widget.child,
        if (_over)
          Positioned.fill(
            child: IgnorePointer(
              child: Container(
                key: AppKeys.startDropZone,
                margin: const EdgeInsets.all(AppSpace.m),
                decoration: BoxDecoration(
                  color: t.accent.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(AppRadii.dialog),
                  border: Border.all(color: t.accent, width: 2),
                ),
                alignment: Alignment.center,
                child: Text(
                  context.l10n.startDropHere,
                  style: AppText.cardHeader.copyWith(color: t.textPrimary, fontSize: 16),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// The first usable file of a `dropped` call (see [ShowFileDropTarget]);
/// null when there is none. A file over [showFileMaxBytes] comes back as
/// that many bytes plus one, so opening it reports "too large" like the
/// file dialog does.
Future<PickedFile?> pickedFromDrop(Object? arguments) async {
  if (arguments is! List) return null;
  for (final item in arguments) {
    if (item is! Map) continue;
    final name = item['name'];
    if (name is! String) continue;
    if (item['tooLarge'] == true) return PickedFile(name, Uint8List(showFileMaxBytes + 1));
    final bytes = item['bytes'];
    if (bytes is Uint8List) return PickedFile(name, bytes);
    final path = item['path'];
    if (path is String) {
      try {
        final f = File(path);
        if (await f.length() > showFileMaxBytes) {
          return PickedFile(name, Uint8List(showFileMaxBytes + 1));
        }
        return PickedFile(name, await f.readAsBytes());
      } on Object {
        continue;
      }
    }
  }
  return null;
}
