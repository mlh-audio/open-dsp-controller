import 'package:flutter_test/flutter_test.dart';
import 'package:open_dsp_controller/core/core.dart';

List<IdentityIssueKind> kinds(DeviceIdentity id) => [for (final i in id.issues) i.kind];

void main() {
  test('parses the documented v118 example', () {
    final id = DeviceIdentity.parse('39404B06-005118');
    expect(id.gainClass, 39);
    expect(id.maxGainDb, 39);
    expect(id.isHighVoltageVariant, isFalse);
    expect([id.inputs, id.link, id.outputs], [4, 0, 4]);
    expect(id.flow, 'B');
    expect(id.vendorCode, '06');
    expect(id.platformDigits, '005');
    expect(id.firmwareDigits, '118');
    expect(id.generation, PlatformGeneration.v118);
    expect(id.issues, isEmpty);
  });

  test('network-audio variant on platform 106 is v119', () {
    final id = DeviceIdentity.parse('42424B06-106119');
    expect(id.generation, PlatformGeneration.v119);
    expect(id.link, 2);
    expect(id.issues, isEmpty);
  });

  test('warns when the class differs from the model the user expects', () {
    final id = DeviceIdentity.parse('39404B06-005118');
    expect(id.checkExpectedGainClass(39), isNull);
    final issue = id.checkExpectedGainClass(42)!;
    expect(issue.kind, IdentityIssueKind.gainClassDiffersFromExpected);
    expect(issue.severity, IssueSeverity.warning);
    expect(issue.message, contains('wrong class'));
  });

  test('70 V / 100 V variants carry the class plus 30', () {
    final id = DeviceIdentity.parse('69404B06-005118');
    expect(id.isHighVoltageVariant, isTrue);
    expect(id.maxGainDb, 39);
    expect(id.issues, isEmpty);
    expect(id.checkExpectedGainClass(39), isNull);
  });

  test('implausible class and firmware digits are warnings, not blocking', () {
    final id = DeviceIdentity.parse('12404B06-005119');
    expect(kinds(id), [
      IdentityIssueKind.gainClassOutsideDocumentedRange,
      IdentityIssueKind.firmwareDoesNotMatchPlatform,
    ]);
    expect(id.hasBlockingIssue, isFalse);
    expect(id.generation, PlatformGeneration.v118);
  });

  test('non-numeric class is a warning', () {
    final id = DeviceIdentity.parse('XX404B06-005118');
    expect(id.gainClass, isNull);
    expect(kinds(id), [IdentityIssueKind.gainClassNotNumeric]);
  });

  test('unknown platform, other flow and malformed names block control', () {
    expect(kinds(DeviceIdentity.parse('39404B06-007118')), [IdentityIssueKind.unknownPlatform]);
    expect(DeviceIdentity.parse('39404B06-007118').hasBlockingIssue, isTrue);
    expect(
      kinds(DeviceIdentity.parse('39404C06-005118')),
      contains(IdentityIssueKind.unexpectedFlow),
    );
    final bad = DeviceIdentity.parse('39404B');
    expect(kinds(bad), contains(IdentityIssueKind.malformedName));
    expect(bad.hasBlockingIssue, isTrue);
  });

  test('channel layout other than 4/4 is only info', () {
    final id = DeviceIdentity.parse('39202B06-005118');
    expect(kinds(id), [IdentityIssueKind.unexpectedChannelLayout]);
    expect(id.issues.single.severity, IssueSeverity.info);
  });
}
