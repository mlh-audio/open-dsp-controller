import '../model/amp_codes.dart';
import '../problem/problem.dart';

/// Hardware platform, taken from the platform digits of the device name.
enum PlatformGeneration {
  /// Platform `005`, firmware 1.18 family. Fully documented in this project.
  v118('005', '118'),

  /// Platform `106`, firmware 1.19 family. Only partly documented.
  v119('106', '119'),

  /// Any other platform digits. Nothing is sent to such a device.
  unknown('', '');

  const PlatformGeneration(this.platformDigits, this.expectedFirmware);
  final String platformDigits;
  final String expectedFirmware;

  static PlatformGeneration fromDigits(String digits) =>
      values.firstWhere((g) => g != unknown && g.platformDigits == digits, orElse: () => unknown);
}

/// How serious an [IdentityIssue] is for control.
enum IssueSeverity {
  /// Worth showing, control is not affected.
  info,

  /// Control works, but values the user sees may be wrong.
  warning,

  /// The device should not be controlled until the user has looked at it.
  blocking,
}

enum IdentityIssueKind {
  malformedName,
  gainClassNotNumeric,
  gainClassOutsideDocumentedRange,
  gainClassDiffersFromExpected,
  unknownPlatform,
  firmwareDoesNotMatchPlatform,
  unexpectedFlow,
  unexpectedChannelLayout,
}

class IdentityIssue {
  const IdentityIssue(this.kind, this.severity, this.message);
  final IdentityIssueKind kind;
  final IssueSeverity severity;
  final String message;

  @override
  String toString() => '${severity.name}: $message';
}

/// Fields of a device name such as `39404B06-005118`, following the
/// project's documentation of the naming scheme:
///
/// | index | meaning |
/// |---|---|
/// | 0-1 | gain class G = maximum gain in dB; the firmware derives every limiter voltage from it |
/// | 2, 3, 4 | inputs, interface digit (see [DeviceIdentity.cardSources]), outputs |
/// | 5 | flow letter (`B` = four-channel DSP platform) |
/// | 6-7 | vendor code (kept raw, not interpreted) |
/// | 8 | `-` |
/// | 9-11 | platform (`005` = v118 board, `106` = v119 board) |
/// | 12-14 | firmware version digits |
///
/// The name is the only place the device keeps its gain class. A wrong class
/// in the name makes every limiter voltage wrong, so [issues] and
/// [checkExpectedGainClass] are meant to be shown to the user.
class DeviceIdentity {
  DeviceIdentity._({
    required this.name,
    required this.gainClass,
    required this.inputs,
    required this.link,
    required this.outputs,
    required this.flow,
    required this.vendorCode,
    required this.platformDigits,
    required this.firmwareDigits,
    required this.issues,
  });

  /// Documented range of the gain class field (29-44 dB). Names of the
  /// 70 V / 100 V variants carry the class plus 30 (59-74) [derived from the
  /// documentation of the update tool, not seen on a device].
  static const int minGainClass = 29;
  static const int maxGainClass = 44;
  static const int highVoltageOffset = 30;

  /// The four-channel flow this app is written for.
  static const String fourChannelFlow = 'B';

  final String name;

  /// Raw two-digit class from the name, or null if not numeric.
  final int? gainClass;
  final int? inputs;
  final int? link;
  final int? outputs;
  final String flow;
  final String vendorCode;
  final String platformDigits;
  final String firmwareDigits;
  final List<IdentityIssue> issues;

  /// Digital sources ([InputSource]) of the plug-in card, by the interface
  /// digit, as the vendor software offers them for the newer platform:
  /// 0 and 3 none, 1, 4 and 6 AES, 2 network audio, 5 both. Null for a digit
  /// without a known meaning.
  List<int>? get cardSources => switch (link) {
    0 || 3 => const [],
    1 || 4 || 6 => const [InputSource.aes],
    2 => const [InputSource.network],
    5 => const [InputSource.network, InputSource.aes],
    _ => null,
  };

  PlatformGeneration get generation => PlatformGeneration.fromDigits(platformDigits);

  /// True if the class field is in the documented 70 V / 100 V range.
  bool get isHighVoltageVariant {
    final g = gainClass;
    return g != null &&
        g >= minGainClass + highVoltageOffset &&
        g <= maxGainClass + highVoltageOffset;
  }

  /// Maximum gain in dB that the name announces (class minus the 70 V /
  /// 100 V offset where that applies), or null.
  int? get maxGainDb {
    final g = gainClass;
    if (g == null) return null;
    return isHighVoltageVariant ? g - highVoltageOffset : g;
  }

  bool get hasBlockingIssue => issues.any((i) => i.severity == IssueSeverity.blocking);

  /// Why this app does not control the device, or null when it does.
  /// [ProblemCode.devUnsupportedLayout] for a malformed name or another
  /// flow (not this four-channel device type), otherwise
  /// [ProblemCode.devUnsupportedFirmware] (unknown platform digits).
  AppProblem? get supportProblem {
    final blocking = issues.where((i) => i.severity == IssueSeverity.blocking).toList();
    if (blocking.isEmpty && generation != PlatformGeneration.unknown) return null;
    const layoutKinds = {
      IdentityIssueKind.malformedName,
      IdentityIssueKind.unexpectedFlow,
      IdentityIssueKind.unexpectedChannelLayout,
    };
    final layout = blocking.any((i) => layoutKinds.contains(i.kind));
    return AppProblem(
      layout ? ProblemCode.devUnsupportedLayout : ProblemCode.devUnsupportedFirmware,
      facts: {
        ProblemFact.deviceName: name,
        ProblemFact.firmware: firmwareDigits,
        ProblemFact.issues: [for (final i in blocking) i.kind.name],
      },
      technical: blocking.isEmpty
          ? 'unknown platform "$platformDigits"'
          : blocking.map((i) => i.message).join('; '),
    );
  }

  /// Parses [name]. Never throws: problems end up in [issues].
  static DeviceIdentity parse(String name) {
    final issues = <IdentityIssue>[];
    final trimmed = name.trim();
    String at(int from, int to) => trimmed.length >= to ? trimmed.substring(from, to) : '';
    int? digit(int i) => trimmed.length > i ? int.tryParse(trimmed[i]) : null;

    if (trimmed.length < 15 || trimmed[8] != '-') {
      issues.add(
        IdentityIssue(
          IdentityIssueKind.malformedName,
          IssueSeverity.blocking,
          'device name "$trimmed" does not follow the documented 15-character scheme',
        ),
      );
    }

    final classText = at(0, 2);
    final gainClass = RegExp(r'^\d\d$').hasMatch(classText) ? int.parse(classText) : null;
    if (gainClass == null) {
      issues.add(
        IdentityIssue(
          IdentityIssueKind.gainClassNotNumeric,
          IssueSeverity.warning,
          'gain class "$classText" is not a number; limiter voltages cannot be trusted',
        ),
      );
    } else {
      final normal = gainClass >= minGainClass && gainClass <= maxGainClass;
      final high =
          gainClass >= minGainClass + highVoltageOffset &&
          gainClass <= maxGainClass + highVoltageOffset;
      if (!normal && !high) {
        issues.add(
          IdentityIssue(
            IdentityIssueKind.gainClassOutsideDocumentedRange,
            IssueSeverity.warning,
            'gain class $gainClass is outside the documented range '
            '$minGainClass-$maxGainClass; limiter voltages are probably wrong',
          ),
        );
      }
    }

    final flow = at(5, 6);
    if (flow.isNotEmpty && flow != fourChannelFlow) {
      issues.add(
        IdentityIssue(
          IdentityIssueKind.unexpectedFlow,
          IssueSeverity.blocking,
          'flow "$flow" is not the four-channel flow "$fourChannelFlow" this app supports',
        ),
      );
    }

    final inputs = digit(2);
    final link = digit(3);
    final outputs = digit(4);
    if (flow == fourChannelFlow && (inputs != 4 || outputs != 4)) {
      issues.add(
        IdentityIssue(
          IdentityIssueKind.unexpectedChannelLayout,
          IssueSeverity.info,
          'name announces ${inputs ?? '?'} inputs / ${outputs ?? '?'} outputs; the '
          'documented four-channel platform has 4 / 4',
        ),
      );
    }

    final platform = at(9, 12);
    final firmware = at(12, 15);
    final generation = PlatformGeneration.fromDigits(platform);
    if (generation == PlatformGeneration.unknown) {
      issues.add(
        IdentityIssue(
          IdentityIssueKind.unknownPlatform,
          IssueSeverity.blocking,
          'platform "$platform" is not one of the documented platforms '
          '(${PlatformGeneration.v118.platformDigits}, ${PlatformGeneration.v119.platformDigits})',
        ),
      );
    } else if (firmware != generation.expectedFirmware) {
      issues.add(
        IdentityIssue(
          IdentityIssueKind.firmwareDoesNotMatchPlatform,
          IssueSeverity.warning,
          'firmware digits "$firmware" do not match platform $platform '
          '(documented: ${generation.expectedFirmware}); treated as ${generation.name}',
        ),
      );
    }

    return DeviceIdentity._(
      name: trimmed,
      gainClass: gainClass,
      inputs: inputs,
      link: link,
      outputs: outputs,
      flow: flow,
      vendorCode: at(6, 8),
      platformDigits: platform,
      firmwareDigits: firmware,
      issues: List.unmodifiable(issues),
    );
  }

  /// Compares the class in the name with the maximum gain the user expects
  /// for their amplifier model (from its data sheet). Returns an issue on
  /// mismatch, null if they agree.
  ///
  /// This is the documented failure mode where an amplifier carries the
  /// name of a smaller class: the device then computes every limiter
  /// voltage for the wrong class, so the limiters protect too late.
  IdentityIssue? checkExpectedGainClass(int expectedMaxGainDb) {
    final have = maxGainDb;
    if (have == expectedMaxGainDb) return null;
    return IdentityIssue(
      IdentityIssueKind.gainClassDiffersFromExpected,
      IssueSeverity.warning,
      'device name announces gain class ${have ?? '?'} but this model should be '
      '$expectedMaxGainDb; every limiter voltage on this device is computed for '
      'the wrong class',
    );
  }

  @override
  String toString() => 'DeviceIdentity($name, ${generation.name}, class $gainClass)';
}
