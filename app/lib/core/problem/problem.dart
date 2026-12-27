/// Error codes and the problem type the whole app reports with.
///
/// Every failure the engine can detect carries a stable [ProblemCode]
/// plus typed facts. The UI turns a code into a localised title, cause and
/// next step (error catalogue, F1b); the event log and the diagnostics
/// export use the code id and the English [AppProblem.technical] text.
///
/// Codes are stable: never rename or reuse an id, support and statistics
/// depend on them. Firmware quirks are described as limitations or
/// workarounds, never as fixes.
library;

/// How bad a problem is for the user.
enum ProblemSeverity {
  /// Worth knowing, nothing to do (`changed on device`).
  info,

  /// A hint the user may act on (open load, value read only).
  hint,

  /// Something did not work as asked; the app is still usable.
  warning,

  /// Something failed or the hardware reports a fault.
  error,
}

/// Where a problem belongs, which decides where the UI shows it.
enum ProblemScope {
  /// The whole app (unexpected error, settings).
  app,

  /// The local network or the socket (banner).
  network,

  /// One amplifier (card / inspector line).
  device,

  /// One channel of an amplifier (status chip).
  channel,

  /// One parameter (at the control).
  parameter,

  /// A file the user opened or saves.
  file,

  /// A multi-step operation (import, recall, mute all, group, show send).
  operation,
}

/// Every problem the app reports. [id] is the stable external name.
///
/// [report] is true when the problem points at an app or firmware issue
/// worth sending to crash/error reporting (F2, only with the user's
/// consent). Device states such as offline or a shorted output are not app
/// errors and are never reported.
enum ProblemCode {
  // -- A. Network and discovery
  netPortInUse('NET_PORT_IN_USE', ProblemScope.network, ProblemSeverity.error, report: true),
  netBindFailed('NET_BIND_FAILED', ProblemScope.network, ProblemSeverity.error, report: true),
  netNoInterface('NET_NO_INTERFACE', ProblemScope.network, ProblemSeverity.error),
  netPermissionDenied('NET_PERMISSION_DENIED', ProblemScope.network, ProblemSeverity.error),
  netSendFailed('NET_SEND_FAILED', ProblemScope.device, ProblemSeverity.warning, report: true),
  netSocketLost('NET_SOCKET_LOST', ProblemScope.network, ProblemSeverity.error, report: true),
  discNothingFound('DISC_NOTHING_FOUND', ProblemScope.network, ProblemSeverity.hint),
  discMultiNic('DISC_MULTI_NIC', ProblemScope.network, ProblemSeverity.info),
  discIpProblem('DISC_IP_PROBLEM', ProblemScope.device, ProblemSeverity.hint),
  discDuplicateIp('DISC_DUPLICATE_IP', ProblemScope.device, ProblemSeverity.warning),
  discInvalidIp('DISC_INVALID_IP', ProblemScope.parameter, ProblemSeverity.warning),

  // -- B. Connection and device state
  devNoAnswer('DEV_NO_ANSWER', ProblemScope.device, ProblemSeverity.warning),
  devConnectSlow('DEV_CONNECT_SLOW', ProblemScope.device, ProblemSeverity.warning),
  devOffline('DEV_OFFLINE', ProblemScope.device, ProblemSeverity.warning),
  devBackOnline('DEV_BACK_ONLINE', ProblemScope.device, ProblemSeverity.info),
  devTelemetryStale('DEV_TELEMETRY_STALE', ProblemScope.device, ProblemSeverity.warning),
  devHeartbeatFailed('DEV_HEARTBEAT_FAILED', ProblemScope.device, ProblemSeverity.info),
  devHeartbeatMalformed(
    'DEV_HEARTBEAT_MALFORMED',
    ProblemScope.device,
    ProblemSeverity.warning,
    report: true,
  ),
  devUnsupportedFirmware(
    'DEV_UNSUPPORTED_FIRMWARE',
    ProblemScope.device,
    ProblemSeverity.warning,
    report: true,
  ),
  devUnsupportedLayout(
    'DEV_UNSUPPORTED_LAYOUT',
    ProblemScope.device,
    ProblemSeverity.warning,
    report: true,
  ),
  devClassMismatch('DEV_CLASS_MISMATCH', ProblemScope.device, ProblemSeverity.warning),
  devLockedForeign('DEV_LOCKED_FOREIGN', ProblemScope.device, ProblemSeverity.info),
  devLockedOwn('DEV_LOCKED_OWN', ProblemScope.device, ProblemSeverity.info),
  devChangedOnDevice('DEV_CHANGED_ON_DEVICE', ProblemScope.parameter, ProblemSeverity.info),
  devCommError('DEV_COMM_ERROR', ProblemScope.device, ProblemSeverity.error, report: true),
  devStateUndecodable(
    'DEV_STATE_UNDECODABLE',
    ProblemScope.device,
    ProblemSeverity.error,
    report: true,
  ),
  devResumed('DEV_RESUMED', ProblemScope.app, ProblemSeverity.info),

  // -- C. Writes, read-back and values
  writeNoAck('WRITE_NO_ACK', ProblemScope.parameter, ProblemSeverity.warning),
  writeNoReadback('WRITE_NO_READBACK', ProblemScope.parameter, ProblemSeverity.warning),
  writeDeviating('WRITE_DEVIATING', ProblemScope.parameter, ProblemSeverity.warning, report: true),
  writeOutOfRange('WRITE_OUT_OF_RANGE', ProblemScope.parameter, ProblemSeverity.warning),
  writeInvalid('WRITE_INVALID', ProblemScope.parameter, ProblemSeverity.warning, report: true),
  writeNameInvalid('WRITE_NAME_INVALID', ProblemScope.parameter, ProblemSeverity.warning),
  writeBlockedPlatform('WRITE_BLOCKED_PLATFORM', ProblemScope.parameter, ProblemSeverity.hint),
  writeNotTakenByImport('WRITE_NOT_TAKEN_BY_IMPORT', ProblemScope.parameter, ProblemSeverity.hint),
  writeNotNow('WRITE_NOT_NOW', ProblemScope.parameter, ProblemSeverity.hint),
  writeViaImport('WRITE_VIA_IMPORT', ProblemScope.parameter, ProblemSeverity.info),
  muteAllPartial('MUTE_ALL_PARTIAL', ProblemScope.operation, ProblemSeverity.error, report: true),
  limPeakUnverified('LIM_PEAK_UNVERIFIED', ProblemScope.parameter, ProblemSeverity.warning),
  limAboveClassMax('LIM_ABOVE_CLASS_MAX', ProblemScope.parameter, ProblemSeverity.warning),
  outModeKept('OUT_MODE_KEPT', ProblemScope.parameter, ProblemSeverity.warning, report: true),

  // -- D. Channel status (heartbeat)
  chFault('CH_FAULT', ProblemScope.channel, ProblemSeverity.error),
  chShortOverload('CH_SHORT_OVERLOAD', ProblemScope.channel, ProblemSeverity.error),
  chDcProtect('CH_DC_PROTECT', ProblemScope.channel, ProblemSeverity.error),
  chPowerError('CH_POWER_ERROR', ProblemScope.channel, ProblemSeverity.error),
  chOverTemp('CH_OVER_TEMP', ProblemScope.channel, ProblemSeverity.error),
  chOpenLoad('CH_OPEN_LOAD', ProblemScope.channel, ProblemSeverity.hint),

  /// Open load on a channel that drove a load earlier in this session
  /// (design v4 9): a speaker or cable was lost, not a spare output.
  chLoadLost('CH_LOAD_LOST', ProblemScope.channel, ProblemSeverity.warning),

  /// The dynamic EQ of an output is on (factory: off); what it does is not
  /// checked on an amp (DECISIONS 4e).
  chDeqActive('CH_DEQ_ACTIVE', ProblemScope.channel, ProblemSeverity.warning),
  chClip('CH_CLIP', ProblemScope.channel, ProblemSeverity.warning),
  chLimiting('CH_LIMITING', ProblemScope.channel, ProblemSeverity.info),
  chUnknown('CH_UNKNOWN', ProblemScope.channel, ProblemSeverity.info, report: true),

  // -- E. Import, scenes, FIR, files
  importPlatformMismatch('IMPORT_PLATFORM_MISMATCH', ProblemScope.operation, ProblemSeverity.error),
  importV119AsV118('IMPORT_V119_AS_V118', ProblemScope.operation, ProblemSeverity.error),
  importPresetInvalid(
    'IMPORT_PRESET_INVALID',
    ProblemScope.operation,
    ProblemSeverity.error,
    report: true,
  ),
  importReadFailed('IMPORT_READ_FAILED', ProblemScope.operation, ProblemSeverity.error),
  importReadbackDiffers(
    'IMPORT_READBACK_DIFFERS',
    ProblemScope.operation,
    ProblemSeverity.error,
    report: true,
  ),
  importFieldsIgnored('IMPORT_FIELDS_IGNORED', ProblemScope.operation, ProblemSeverity.info),
  importConverted('IMPORT_CONVERTED', ProblemScope.operation, ProblemSeverity.info),
  sceneDirUnreadable('SCENE_DIR_UNREADABLE', ProblemScope.operation, ProblemSeverity.error),
  sceneSlotEmpty('SCENE_SLOT_EMPTY', ProblemScope.operation, ProblemSeverity.warning),
  sceneSlotErasedRestored(
    'SCENE_SLOT_ERASED_RESTORED',
    ProblemScope.operation,
    ProblemSeverity.error,
    report: true,
  ),
  sceneSlotErasedNotRestored(
    'SCENE_SLOT_ERASED_NOT_RESTORED',
    ProblemScope.operation,
    ProblemSeverity.error,
    report: true,
  ),
  sceneSaveUnconfirmed(
    'SCENE_SAVE_UNCONFIRMED',
    ProblemScope.operation,
    ProblemSeverity.error,
    report: true,
  ),
  firFileInvalid('FIR_FILE_INVALID', ProblemScope.file, ProblemSeverity.warning),
  firNoReadback('FIR_NO_READBACK', ProblemScope.operation, ProblemSeverity.error, report: true),
  firReadbackDiffers(
    'FIR_READBACK_DIFFERS',
    ProblemScope.operation,
    ProblemSeverity.error,
    report: true,
  ),
  fileSdInvalid('FILE_SD_INVALID', ProblemScope.file, ProblemSeverity.warning),
  fileShowInvalid('FILE_SHOW_INVALID', ProblemScope.file, ProblemSeverity.error, report: true),
  fileShowNewer('FILE_SHOW_NEWER', ProblemScope.file, ProblemSeverity.warning),
  fileIo('FILE_IO', ProblemScope.file, ProblemSeverity.error, report: true),

  // -- F. App, groups, show, reporting
  appUnexpected('APP_UNEXPECTED', ProblemScope.app, ProblemSeverity.error, report: true),
  appCrashNative('APP_CRASH_NATIVE', ProblemScope.app, ProblemSeverity.error, report: true),
  appSettingsReset('APP_SETTINGS_RESET', ProblemScope.app, ProblemSeverity.warning, report: true),
  appAutosaveRecovered('APP_AUTOSAVE_RECOVERED', ProblemScope.app, ProblemSeverity.info),
  appUiPinWrong('APP_UI_PIN_WRONG', ProblemScope.app, ProblemSeverity.warning),
  groupMemberFailed('GROUP_MEMBER_FAILED', ProblemScope.operation, ProblemSeverity.error),
  groupBandConflict('GROUP_BAND_CONFLICT', ProblemScope.operation, ProblemSeverity.warning),
  showAmpMissing('SHOW_AMP_MISSING', ProblemScope.device, ProblemSeverity.warning),
  showSendPartial('SHOW_SEND_PARTIAL', ProblemScope.operation, ProblemSeverity.error, report: true),
  showMacDuplicate('SHOW_MAC_DUPLICATE', ProblemScope.operation, ProblemSeverity.warning),
  reportQueued('REPORT_QUEUED', ProblemScope.app, ProblemSeverity.info),
  reportSent('REPORT_SENT', ProblemScope.app, ProblemSeverity.info),
  reportFailed('REPORT_FAILED', ProblemScope.app, ProblemSeverity.warning);

  const ProblemCode(this.id, this.scope, this.severity, {this.report = false});

  /// Stable external name (event log, diagnostics, error reporting).
  final String id;
  final ProblemScope scope;

  /// Default severity; a single [AppProblem] may raise or lower it.
  final ProblemSeverity severity;

  /// Worth sending to error reporting (F2) when the user agreed.
  final bool report;

  static final Map<String, ProblemCode> _byId = {for (final c in values) c.id: c};

  /// The code with [id], or null.
  static ProblemCode? fromId(String id) => _byId[id];
}

/// Keys of [AppProblem.facts]. Only these keys are used, so the UI can fill
/// placeholders and the diagnostics export can scrub them (labels, file
/// names and IPs are personal data, F2).
abstract final class ProblemFact {
  static const host = 'host';
  static const channel = 'channel';
  static const io = 'io';
  static const parameter = 'parameter';
  static const requested = 'requested';
  static const deviceValue = 'deviceValue';
  static const min = 'min';
  static const max = 'max';
  static const unit = 'unit';
  static const attempts = 'attempts';
  static const firmware = 'firmware';
  static const deviceName = 'deviceName';
  static const errno = 'errno';
  static const line = 'line';
  static const fields = 'fields';
  static const slot = 'slot';
  static const count = 'count';
  static const length = 'length';
  static const statusCode = 'statusCode';
  static const filePlatform = 'filePlatform';
  static const devicePlatform = 'devicePlatform';
  static const issues = 'issues';
}

/// One problem: a [code], typed [facts] for the message, the original
/// English text for the log, and the causing error if there was one.
class AppProblem {
  const AppProblem(this.code, {this.facts = const {}, this.technical, this.severity, this.cause});

  final ProblemCode code;

  /// Typed details, keys from [ProblemFact].
  final Map<String, Object?> facts;

  /// English technical text (event log and diagnostics only, never shown
  /// as the main message).
  final String? technical;

  /// Overrides [ProblemCode.severity] for this occurrence.
  final ProblemSeverity? severity;

  /// The original error, if any (not exported).
  final Object? cause;

  ProblemSeverity get effectiveSeverity => severity ?? code.severity;

  /// Copy with more facts or another technical text.
  AppProblem copyWith({
    Map<String, Object?>? facts,
    String? technical,
    ProblemSeverity? severity,
  }) => AppProblem(
    code,
    facts: facts == null ? this.facts : {...this.facts, ...facts},
    technical: technical ?? this.technical,
    severity: severity ?? this.severity,
    cause: cause,
  );

  /// One line for logs and tests: `CODE key=value … — technical`.
  @override
  String toString() {
    final f = facts.entries.where((e) => e.value != null).map((e) => '${e.key}=${e.value}');
    return [code.id, ...f, if (technical != null) '— $technical'].join(' ');
  }

  @override
  bool operator ==(Object other) =>
      other is AppProblem &&
      other.code == code &&
      other.technical == technical &&
      other.severity == severity &&
      _mapEquals(other.facts, facts);

  @override
  int get hashCode => Object.hash(code, technical, severity, facts.length);

  static bool _mapEquals(Map<String, Object?> a, Map<String, Object?> b) {
    if (a.length != b.length) return false;
    for (final e in a.entries) {
      if (!b.containsKey(e.key) || b[e.key] != e.value) return false;
    }
    return true;
  }
}

/// An error that already knows its [AppProblem].
abstract interface class ProblemException implements Exception {
  AppProblem get problem;
}

/// Communication with one device failed (no answer, or the socket refused
/// to send). Raised inside a session job; a transaction turns it into a
/// failed result, so it never reaches the UI as an exception.
abstract class DeviceCommException implements ProblemException {
  DeviceCommException(this.message);
  final String message;
}
