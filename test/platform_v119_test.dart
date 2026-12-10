// The v119 adapter is a deliberate stub: everything our documentation does
// not support throws before anything is sent.

import 'dart:typed_data';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:open_dsp_controller/core/core.dart';

import 'support/sim_network.dart';

void main() {
  const host = '10.0.5.11';
  final identity = DeviceIdentity.parse('39404B06-106119');

  test('unsupported operations throw and send nothing', () {
    fakeAsync((async) {
      final net = SimNetwork(seed: 1, loss: 0);
      net.addAmp(host);
      final router = DeviceRouter(net);
      final a = V119Adapter(router.session(DeviceAddress(host)), identity);
      expect(a.generation, PlatformGeneration.v119);
      expect(a.knownIssues, contains(KnownIssue.unverifiedProtocol));
      expect(a.knownIssues, isNot(contains(KnownIssue.peakThresholdSafeloadRace)));
      expect(
        () => a.setLimiter(0, const LimiterTarget(peakThresholdVp: 50)),
        throwsUnsupportedError,
      );
      expect(() => a.checkLimiters(), throwsUnsupportedError);
      expect(() => a.importPreset(Uint8List(2016)), throwsUnsupportedError);
      expect(() => a.recallPreset(1), throwsUnsupportedError);
      expect(() => a.setOutputMode(0, OutputMode.line70V), throwsUnsupportedError);
      expect(() => a.refreshPeakThreshold(0), throwsUnsupportedError);
      expect(net.clientLog, isEmpty);
      router.close();
      async.flushMicrotasks();
    });
  });

  test('opt-in: thresholds are sent and acknowledged, never claimed verified', () {
    fakeAsync((async) {
      final net = SimNetwork(seed: 1, loss: 0.15);
      net.addAmp(host);
      final router = DeviceRouter(net);
      final a = V119Adapter(
        router.session(DeviceAddress(host)),
        identity,
        allowUnverifiedWrites: true,
      );
      expect(() => a.setLimiter(0, const LimiterTarget(peakHoldMs: 10)), throwsUnsupportedError);
      LimiterWriteResult? r;
      a
          .setLimiter(2, const LimiterTarget(rmsThresholdVrms: 40, peakThresholdVp: 60))
          .then((x) => r = x);
      async.elapse(const Duration(seconds: 30));
      expect(r!.ok, isTrue);
      expect(r!.readBackVerified, isFalse);
      expect(r!.sentFields, ['rms.threshold', 'peak.threshold']);
      expect(r!.caveats, contains(KnownIssue.unverifiedProtocol));
      // No sync read was attempted.
      final reads = net.clientLog[host]!.where((d) {
        final nd = NetworkData.tryParse(d);
        return nd != null && !nd.isAck && d[networkDataSize + 1] == FunctionCode.sync;
      });
      expect(reads, isEmpty);
      router.close();
      async.flushMicrotasks();
    });
  });
}
