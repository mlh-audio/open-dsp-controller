import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../app/event_log.dart';
import '../app/fleet.dart';
import '../app/undo_history.dart';
import '../core/core.dart';
import 'l10n_ext.dart';
import 'problem_texts.dart';
import 'theme/tokens.dart';
import 'widgets/state_badges.dart';

/// The event log in the user's words (design v4 9): "Top L · Limiter
/// 40,0 Vp am Amp bestätigt", never the technical `out1.noiseGate=true`
/// ([LogEvent.detail] stays for the diagnostic file only).
class LogTexts {
  LogTexts(this.l10n, this.locale, {this.fleet});

  factory LogTexts.of(BuildContext context, {Fleet? fleet}) =>
      LogTexts(context.l10n, Localizations.localeOf(context).toLanguageTag(), fleet: fleet);

  final AppLocalizations l10n;
  final String locale;

  /// For channel names; without it channels read `Aus 2`.
  final Fleet? fleet;

  /// The text of [e] (without the amp, which has its own column).
  String event(LogEvent e) {
    final s = e.subject;
    final what = s == null ? null : subject(s, e.host);
    String named(String text) {
      final name = s?.name;
      if (name == null || name.isEmpty) return text;
      final c = s?.channel == null ? null : _channel(s!, e.host);
      return c == null ? l10n.evNamed(text, name) : '$c · ${l10n.evNamed(text, name)}';
    }

    String withValue(String text) {
      final name = s?.name;
      return name == null || name.isEmpty ? text : l10n.evWith(text, name);
    }

    switch (e.kind) {
      case EventKind.problem || EventKind.transportFailed when e.code != null:
        final title = l10n.problemTitle(e.code!);
        final c = s == null ? null : _channel(s, e.host);
        return c == null ? title : '$c · $title';
      case EventKind.problemEnded:
        final title = e.code == null ? l10n.evProblem : l10n.problemTitle(e.code!);
        final c = s == null ? null : _channel(s, e.host);
        final text = l10n.problemEnded(title);
        return c == null ? text : '$c · $text';
      case EventKind.writeConfirmed:
        return l10n.evWriteConfirmed(what ?? l10n.evValues(1));
      case EventKind.writeDeviating:
        final sent = s == null ? null : value(s.parameter, s.value);
        final amp = s == null ? null : value(s.parameter, s.deviceValue);
        return sent != null && amp != null
            ? l10n.evWriteDeviatingValues(_bare(s!, e.host), sent, amp)
            : l10n.evWriteDeviating(what ?? l10n.evValues(1));
      case EventKind.writeFailed:
        final text = l10n.evWriteFailed(what ?? l10n.evValues(1));
        return e.code == null ? text : '$text · ${l10n.problemTitle(e.code!)}';
      case EventKind.changedOnDevice:
        return what == null ? l10n.paramChangedOnDevice : l10n.evChangedOnDevice(what);
      case EventKind.undone || EventKind.redone:
        final text = e.kind == EventKind.undone ? l10n.evUndone : l10n.evRedone;
        return what == null ? text : l10n.evWith(text, what);
      case EventKind.sceneStored || EventKind.sceneRecalled:
        final text = named(_base(e.kind));
        final failed = s?.count ?? 0;
        return failed > 0 && s?.name != null ? l10n.evAmpsFailed(text, failed) : text;
      case EventKind.showSent:
        final n = s?.count ?? 0;
        return n > 0 ? l10n.evValuesDiffer(l10n.evShowSent, n) : l10n.evShowSent;
      case EventKind.firFailed when e.code != null:
        final c = s == null ? null : _channel(s, e.host);
        final text = '${l10n.evFirFailed} · ${l10n.problemTitle(e.code!)}';
        return c == null ? text : '$c · $text';
      case EventKind.firLoaded || EventKind.firRemoved || EventKind.firFailed:
        final c = s == null ? null : _channel(s, e.host);
        final text = named(_base(e.kind));
        return c == null || s?.name != null ? text : '$c · $text';
      case EventKind.hostAdded ||
          EventKind.hostRemoved ||
          EventKind.hostMoved ||
          EventKind.networkChanged ||
          EventKind.networkNotFound:
        return withValue(_base(e.kind));
      case EventKind.showOpened ||
          EventKind.showOpenFailed ||
          EventKind.showSaved ||
          EventKind.showRestored ||
          EventKind.showRestored ||
          EventKind.presetImported ||
          EventKind.presetExported ||
          EventKind.speakerPresetApplied ||
          EventKind.speakerPresetLocked ||
          EventKind.speakerPresetUnlocked:
        return named(_base(e.kind));
      default:
        final base = _base(e.kind);
        if (e.code != null && e.severity != EventSeverity.info) {
          return '$base · ${l10n.problemTitle(e.code!)}';
        }
        return base;
    }
  }

  /// `Top L · Limiter 40,0 Vp`, `Top L · PEQ`, `Top L · 3 Werte`.
  String? subject(LogSubject s, String? host) {
    final parts = <String>[?_channel(s, host)];
    final block = s.block == null ? null : blockLabel(s.block!);
    final v = value(s.parameter, s.value);
    if (block != null) {
      parts.add(v == null ? block : '$block $v');
    } else if (s.count > 1) {
      parts.add(l10n.evValues(s.count));
    }
    return parts.isEmpty ? null : parts.join(' · ');
  }

  /// What an undo step is about, for the undo and redo buttons:
  /// `Amp 1 · Top L · Limiter`.
  String undoStep(UndoStep step) {
    final part = step.writes.length == 1 ? step.writes.single : null;
    String? channel() {
      if (part == null) return null;
      final s = LogSubject.ofValues({
        ...part.before,
        for (final ch in part.firBefore.keys) DeviceParameter.firBypass(ch): false,
      });
      return subject(LogSubject(channel: s.channel, io: s.io), part.host);
    }

    String? what;
    switch (step.ownName) {
      case UndoWhat.paste:
        what = [?channel(), l10n.undoWhatPaste].join(' · ');
      case UndoWhat.eqAsFir:
        what = [?channel(), l10n.undoWhatEqAsFir].join(' · ');
      case UndoWhat.crossoverPhase:
        what = [?channel(), l10n.undoWhatCrossoverPhase].join(' · ');
      case UndoWhat.removeAmp:
        what = l10n.undoWhatRemoveAmp;
      case UndoWhat.deleteGroup:
        what = l10n.undoWhatDeleteGroup;
      case UndoWhat.removeChannel:
        what = l10n.undoWhatRemoveChannel;
      case UndoWhat.volume:
        what = l10n.fieldLevel;
      case UndoWhat.mute:
        what = l10n.fieldMute;
      case UndoWhat.peq:
        what = l10n.blockPeq;
      case final own?:
        what = [?channel(), own].join(' · ');
      case null:
        final keys = [
          ...step.before.keys,
          for (final ch in step.firBefore.keys) DeviceParameter.firBypass(ch),
        ];
        // Without values: the button says what goes back, not to where.
        final s = LogSubject.ofValues({for (final k in keys) k: null});
        what = subject(s, step.host);
    }
    return [if (step.deviceName.isNotEmpty) step.deviceName, ?what].join(' · ');
  }

  /// [subject] without the value (the deviating text has both values).
  String _bare(LogSubject s, String? host) =>
      subject(LogSubject(channel: s.channel, io: s.io, block: s.block, count: s.count), host) ??
      l10n.evValues(1);

  String? _channel(LogSubject s, String? host) {
    final ch = s.channel;
    final io = s.io;
    if (ch == null || io == null) return null;
    final d = host == null ? null : fleet?.device(host);
    final stored = d == null
        ? null
        : io == ChannelIo.input
        ? d.sourceName(ch)
        : d.speakerName(ch);
    return stored == null || stored.trim().isEmpty ? l10n.channel(io, ch) : stored.trim();
  }

  String blockLabel(LogBlock b) => switch (b) {
    LogBlock.level => l10n.fieldLevel,
    LogBlock.mute => l10n.fieldMute,
    LogBlock.delay => l10n.fieldDelay,
    LogBlock.polarity => l10n.fieldPolarity,
    LogBlock.gate => l10n.blockNoiseGate,
    LogBlock.matrix => l10n.blockMatrix,
    LogBlock.crossover => l10n.blockHpLp,
    LogBlock.peq => l10n.blockPeq,
    LogBlock.fir => l10n.blockFir,
    LogBlock.dynamicEq => l10n.blockDynamicEq,
    LogBlock.limiter => l10n.blockLimiter,
    LogBlock.output => l10n.blockOutput,
    LogBlock.source => l10n.blockSource,
    LogBlock.standby => l10n.standby,
    LogBlock.identify => l10n.evBlockIdentify,
    LogBlock.name => l10n.evBlockName,
    LogBlock.device => l10n.rotaryLock,
  };

  /// A value with its unit (`−3,0 dB`, `40,0 Vp`, `stumm`), or null.
  String? value(ParameterKind? kind, Object? v) {
    if (v == null) return null;
    if (v is bool) {
      return switch (kind) {
        ParameterKind.mute || ParameterKind.matrixMute => v ? l10n.evMuted : l10n.evUnmuted,
        ParameterKind.polarity => v ? l10n.polarityInverted : l10n.polarityNormal,
        _ => v ? l10n.factOn : l10n.factOff,
      };
    }
    if (v is String) return v.isEmpty ? null : '„$v“';
    if (v is! num) return null;
    final unit = switch (kind) {
      ParameterKind.volume ||
      ParameterKind.matrixGain ||
      ParameterKind.noiseGateThreshold ||
      ParameterKind.gainMatchingLevel => 'dB',
      ParameterKind.delay ||
      ParameterKind.gainMatchingDelay ||
      ParameterKind.rmsAttack ||
      ParameterKind.peakHold ||
      ParameterKind.peakDecay ||
      ParameterKind.deqAttack ||
      ParameterKind.deqHold ||
      ParameterKind.deqRelease => 'ms',
      ParameterKind.rmsThreshold => 'Vrms',
      ParameterKind.peakThreshold => 'Vp',
      ParameterKind.rmsRelease || ParameterKind.deqKnee || ParameterKind.priorityThreshold => '',
      // Codes (source, priority, mode …) have their own words on the
      // pages; the log only names the block.
      _ => null,
    };
    if (unit == null) return null;
    final d = v.toDouble();
    final decimals = v is int ? 0 : (kind == ParameterKind.delay ? 2 : 1);
    final text = formatNumber(d, locale, decimals: decimals);
    return unit.isEmpty ? text : '$text $unit';
  }

  String _base(EventKind k) => switch (k) {
    EventKind.modeLive => l10n.evModeLive,
    EventKind.modeDemo => l10n.evModeDemo,
    EventKind.modeOffline => l10n.evModeOffline,
    EventKind.hostAdded => l10n.evHostAdded,
    EventKind.hostRemoved => l10n.evHostRemoved,
    EventKind.transportFailed => l10n.evTransportFailed,
    EventKind.deviceConnecting => _cap(l10n.healthConnecting),
    EventKind.deviceNoAnswer => _cap(l10n.healthNoAnswer),
    EventKind.deviceOnline => l10n.evDeviceOnline,
    EventKind.deviceInSync => _cap(l10n.healthInSync),
    EventKind.deviceOffline => l10n.evDeviceOffline,
    EventKind.deviceError => l10n.evDeviceError,
    EventKind.deviceLocked => _cap(l10n.healthLocked),
    EventKind.deviceDeviating => l10n.evDeviceDeviating,
    EventKind.devicePeakUnverified => l10n.peakLimiterUnchecked,
    EventKind.deviceTelemetryStale => _cap(l10n.healthTelemetryStale),
    EventKind.deviceUnsupported => l10n.evDeviceUnsupported,
    EventKind.uiLocked => l10n.evUiLocked,
    EventKind.uiUnlocked => l10n.evUiUnlocked,
    EventKind.uiOperate => l10n.evUiOperate,
    EventKind.muteAllJoined => l10n.evMuteAllJoined,
    EventKind.writeConfirmed => l10n.evWriteConfirmed(l10n.evValues(1)),
    EventKind.writeDeviating => l10n.evWriteDeviating(l10n.evValues(1)),
    EventKind.writeFailed => l10n.evWriteFailed(l10n.evValues(1)),
    EventKind.muteAll => l10n.evMuteAll,
    EventKind.unmuteAll => l10n.evUnmuteAll,
    EventKind.mutesRestored => l10n.evMutesRestored,
    EventKind.undone => l10n.evUndone,
    EventKind.redone => l10n.evRedone,
    EventKind.changedOnDevice => _cap(l10n.paramChangedOnDevice),
    EventKind.showOpened => l10n.evShowOpened,
    EventKind.showOpenFailed => l10n.evShowOpenFailed,
    EventKind.showSaveFailed => l10n.evShowSaveFailed,
    EventKind.showSaved => l10n.evShowSaved,
    EventKind.showRestored => l10n.evShowRestored,
    EventKind.showSent => l10n.evShowSent,
    EventKind.showTaken => l10n.evShowTaken,
    EventKind.sceneStored => l10n.evSceneStored,
    EventKind.sceneRecalled => l10n.evSceneRecalled,
    EventKind.sceneNamesCleared => l10n.evSceneNamesCleared,
    EventKind.presetImported => l10n.evPresetImported,
    EventKind.presetExported => l10n.evPresetExported,
    EventKind.networkChanged => l10n.evNetworkChanged,
    EventKind.networkReverted => l10n.evNetworkReverted,
    EventKind.networkNotFound => l10n.evNetworkNotFound,
    EventKind.hostMoved => l10n.evHostMoved,
    EventKind.firLoaded => l10n.evFirLoaded,
    EventKind.firRemoved => l10n.evFirRemoved,
    EventKind.firFailed => l10n.evFirFailed,
    EventKind.speakerPresetApplied => l10n.evSpeakerPresetApplied,
    EventKind.speakerPresetUnlocked => l10n.evSpeakerPresetUnlocked,
    EventKind.speakerPresetLocked => l10n.evSpeakerPresetLocked,
    EventKind.problem => l10n.evProblem,
    EventKind.problemEnded => l10n.evProblem,
  };

  static String _cap(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

  /// Time of day with seconds (`14:05:40`).
  String time(DateTime t) => DateFormat.Hms(locale).format(t);
}

/// The status glyph of a log entry (design v4 9, sheet ds1): ok dot for
/// things that work again or were confirmed, sending dots, offline ring,
/// warning, error, info; never colour alone.
StatusLevel eventLevel(LogEvent e) {
  if (e.severity == EventSeverity.error) return StatusLevel.error;
  if (e.severity == EventSeverity.warning) {
    return e.kind == EventKind.deviceOffline || e.kind == EventKind.deviceNoAnswer
        ? StatusLevel.offline
        : StatusLevel.warning;
  }
  return switch (e.kind) {
    EventKind.deviceOnline ||
    EventKind.deviceInSync ||
    EventKind.writeConfirmed ||
    EventKind.problemEnded ||
    EventKind.showOpened ||
    EventKind.showSaved ||
    EventKind.showRestored ||
    EventKind.showSent ||
    EventKind.showTaken ||
    EventKind.sceneStored ||
    EventKind.sceneRecalled ||
    EventKind.firLoaded ||
    EventKind.mutesRestored ||
    EventKind.unmuteAll ||
    EventKind.networkChanged ||
    EventKind.presetImported ||
    EventKind.presetExported ||
    EventKind.speakerPresetApplied => StatusLevel.ok,
    EventKind.muteAll || EventKind.muteAllJoined => StatusLevel.muted,
    EventKind.deviceConnecting => StatusLevel.sending,
    _ => StatusLevel.info,
  };
}

/// Colour of an entry's text: error red, else secondary (sheet ds1).
Color eventTextColor(LogEvent e, AppTokens t) =>
    e.severity == EventSeverity.error ? t.error : t.textPrimary;
