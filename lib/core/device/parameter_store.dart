import 'dart:async';
import 'dart:typed_data';

import '../model/device_parameter.dart';

/// Sync state of one parameter, as in UI spec 7.1.
enum ParameterSyncState {
  /// Nothing read from the device yet.
  unknown,

  /// The last read-back holds the value the app shows.
  confirmed,

  /// A write of this app is queued or in flight.
  sending,

  /// This app wrote a value and the device kept another one (clamped,
  /// rejected, lost). [ParameterEntry.target] and
  /// [ParameterEntry.deviceValue] show both.
  deviating,

  /// The device cannot prove the live value (peak limiter after an import,
  /// recall or power-up on the documented platforms).
  unverified,

  /// The value changed outside this app (front-panel encoder, another
  /// controller, a preset recall on the device). Shown for
  /// [ParameterStoreConfig.changedHighlight], then confirmed.
  changedOnDevice,
}

/// Where a value change came from.
enum ChangeOrigin {
  /// A read of the full device state (periodic re-read, before or after an
  /// own write).
  readBack,

  /// A change notice from the device (newer platform; static analysis only).
  notice,
}

/// A value that changed outside this app.
class ExternalChange {
  ExternalChange({
    required this.parameter,
    required this.oldValue,
    required this.newValue,
    required this.origin,
    required this.at,
  });

  final DeviceParameter parameter;

  /// Null if nothing was known before.
  final Object? oldValue;
  final Object newValue;
  final ChangeOrigin origin;
  final Duration at;

  @override
  String toString() => 'ExternalChange($parameter $oldValue -> $newValue via ${origin.name})';
}

class ParameterStoreConfig {
  const ParameterStoreConfig({this.changedHighlight = const Duration(seconds: 3)});

  /// How long a parameter stays [ParameterSyncState.changedOnDevice] before
  /// it counts as confirmed again. UI timing, not a device property.
  final Duration changedHighlight;
}

/// What the app knows about one parameter.
class ParameterEntry {
  ParameterEntry(this.parameter);

  final DeviceParameter parameter;

  /// Last value read from (or announced by) the device.
  Object? deviceValue;

  /// Value this app asked for and the device has not confirmed, or null.
  Object? target;
  ParameterSyncState _state = ParameterSyncState.unknown;
  Duration? changedAt;

  /// Why the parameter is deviating or unverified, for a tooltip or the log.
  String? note;

  ParameterSyncState stateAt(Duration now, Duration highlight) {
    if (_state == ParameterSyncState.changedOnDevice &&
        changedAt != null &&
        now - changedAt! >= highlight) {
      return ParameterSyncState.confirmed;
    }
    return _state;
  }

  @override
  String toString() =>
      'ParameterEntry($parameter ${_state.name} device=$deviceValue'
      '${target == null ? '' : ' target=$target'})';
}

/// Per-device parameter model: the last known device state, every
/// parameter's sync state, and the stream of changes made outside this app.
///
/// The store does no I/O. [ParameterController] feeds it with read-backs,
/// own writes and change notices. All read-backs come from jobs of the
/// device's session, which run one at a time, so consecutive images
/// describe the device in order: a byte that differs between two images and
/// was not written by this app in between changed on the device.
class ParameterStore {
  /// [parameters] defaults to the v118 catalogue; the newer platform uses
  /// [DeviceParameter.allNewerPlatform].
  ParameterStore({
    this.config = const ParameterStoreConfig(),
    Duration Function()? now,
    List<DeviceParameter>? parameters,
  }) : _now = now ?? _stopwatch(),
       _entries = {for (final p in parameters ?? DeviceParameter.all) p: ParameterEntry(p)};

  static Duration Function() _stopwatch() {
    final sw = Stopwatch()..start();
    return () => sw.elapsed;
  }

  final ParameterStoreConfig config;
  final Duration Function() _now;
  final Map<DeviceParameter, ParameterEntry> _entries;
  Uint8List? _image;

  final StreamController<ExternalChange> _external = StreamController.broadcast();
  final StreamController<DeviceParameter> _updates = StreamController.broadcast();

  /// Changes made outside this app, as they are detected.
  Stream<ExternalChange> get externalChanges => _external.stream;

  /// Every parameter whose value or state changed.
  Stream<DeviceParameter> get updates => _updates.stream;

  /// Copy of the last known device state image, or null before the first
  /// read.
  Uint8List? get image => _image == null ? null : Uint8List.fromList(_image!);

  ParameterEntry entry(DeviceParameter p) =>
      _entries[p] ?? (throw ArgumentError.value(p, 'parameter', 'not in the model'));

  ParameterSyncState stateOf(DeviceParameter p) =>
      entry(p).stateAt(_now(), config.changedHighlight);

  Object? valueOf(DeviceParameter p) => entry(p).deviceValue;

  /// Parameters currently in [state].
  List<DeviceParameter> inState(ParameterSyncState state) => [
    for (final p in _entries.keys)
      if (stateOf(p) == state) p,
  ];

  /// Takes a full state image read from the device.
  ///
  /// [ownWrites] are the parameters this app wrote since the previous image;
  /// their differences are expected. Every other difference is reported as
  /// an [ExternalChange]. The very first image only fills the model.
  List<ExternalChange> ingest(
    Uint8List image, {
    Set<DeviceParameter> ownWrites = const {},
    ChangeOrigin origin = ChangeOrigin.readBack,
  }) {
    final previous = _image;
    _image = Uint8List.fromList(image);
    final now = _now();
    final changes = <ExternalChange>[];
    for (final e in _entries.values) {
      final p = e.parameter;
      // A shorter image (v118 state on a store for the newer platform) has
      // no bytes for the newer fields.
      if (p.offset + p.length > image.length) continue;
      final value = p.decode(image);
      final changed =
          previous != null && previous.length >= p.offset + p.length && p.differs(previous, image);
      e.deviceValue = value;
      if (previous == null) {
        if (e._state == ParameterSyncState.unknown) e._state = ParameterSyncState.confirmed;
        _emit(p);
        continue;
      }
      if (!changed) continue;
      if (ownWrites.contains(p)) {
        _emit(p);
        continue;
      }
      changes.add(_markExternal(e, p.decode(previous), value, origin, now));
    }
    for (final c in changes) {
      if (!_external.isClosed) _external.add(c);
    }
    return changes;
  }

  /// A change notice announced [value] for [p]; the image is patched so the
  /// next read-back does not report the same change again.
  ExternalChange? applyNotice(DeviceParameter p, Object value) {
    final img = _image;
    final e = entry(p);
    if (img != null && p.holds(img, value)) return null;
    final old = e.deviceValue;
    if (img != null) p.writeInto(img, value);
    final c = _markExternal(
      e,
      old,
      img == null ? value : p.decode(img),
      ChangeOrigin.notice,
      _now(),
    );
    if (!_external.isClosed) _external.add(c);
    return c;
  }

  ExternalChange _markExternal(
    ParameterEntry e,
    Object? old,
    Object value,
    ChangeOrigin origin,
    Duration now,
  ) {
    e
      ..deviceValue = value
      // The device's change wins over a target this app could not get
      // confirmed: the app never re-sends it silently.
      ..target = null
      ..note = null
      .._state = ParameterSyncState.changedOnDevice
      ..changedAt = now;
    _emit(e.parameter);
    return ExternalChange(
      parameter: e.parameter,
      oldValue: old,
      newValue: value,
      origin: origin,
      at: now,
    );
  }

  /// A write of [p] to [target] was queued.
  void beginWrite(DeviceParameter p, Object target) {
    entry(p)
      ..target = target
      ..note = null
      .._state = ParameterSyncState.sending;
    _emit(p);
  }

  /// The write of [p] ended. [image] is the last read-back, if any.
  void finishWrite(DeviceParameter p, {Uint8List? image, String? error}) {
    final e = entry(p);
    final target = e.target;
    if (image != null) e.deviceValue = p.decode(image);
    if (target != null && image != null && p.holds(image, target)) {
      e
        ..target = null
        ..note = null
        .._state = ParameterSyncState.confirmed;
    } else if (target != null) {
      e
        .._state = ParameterSyncState.deviating
        ..note = error ?? 'set $target, device ${e.deviceValue}';
    }
    _emit(p);
  }

  /// The user accepts the device's value of a deviating parameter.
  void acceptDeviceValue(DeviceParameter p) {
    final e = entry(p);
    e
      ..target = null
      ..note = null
      .._state = e.deviceValue == null ? ParameterSyncState.unknown : ParameterSyncState.confirmed;
    _emit(p);
  }

  /// Marks [params] as not provable by read-back (see
  /// [ParameterSyncState.unverified]).
  void markUnverified(Iterable<DeviceParameter> params, String reason) {
    for (final p in params) {
      entry(p)
        .._state = ParameterSyncState.unverified
        ..note = reason;
      _emit(p);
    }
  }

  /// Clears an unverified mark (after "write again" or after the user
  /// measured the output).
  void clearUnverified(DeviceParameter p) {
    final e = entry(p);
    if (e._state != ParameterSyncState.unverified) return;
    e
      .._state = ParameterSyncState.confirmed
      ..note = null;
    _emit(p);
  }

  void _emit(DeviceParameter p) {
    if (!_updates.isClosed) _updates.add(p);
  }

  Future<void> close() async {
    await _external.close();
    await _updates.close();
  }
}
