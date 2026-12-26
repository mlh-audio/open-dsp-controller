import 'dart:typed_data';

import 'package:open_dsp_controller/core/core.dart';

import 'package:open_dsp_controller/demo/simulated_amp.dart';

/// A valid, made-up v118 preset for tests: a 2-way setup with a crossover on
/// channels 1-2, neutral PEQs and disabled filters with in-range values.
/// Values are chosen by this project; none come from a device or firmware.
PresetV118 buildTestPreset({String name = SimulatedAmp.simName}) {
  Uint8List text(int n, String s) {
    final b = Uint8List(n);
    setFixedText(b, s);
    return b;
  }

  FilterBlock eq({FilterBand? hp, FilterBand? lp}) {
    const peq = [50.0, 100.0, 200.0, 500.0, 1000.0, 2000.0, 5000.0, 10000.0];
    return FilterBlock(
      slots: [
        FilterSlot(
          hp ?? const FilterBand(type: 0, enabled: false, gainDb: 0, freqHz: 20, q: 0.707),
        ),
        for (final f in peq)
          FilterSlot(FilterBand(type: 0, enabled: true, gainDb: 0, freqHz: f, q: 1)),
        FilterSlot(
          lp ?? const FilterBand(type: 0, enabled: false, gainDb: 0, freqHz: 20000, q: 0.707),
        ),
      ],
      bypass: 0,
    );
  }

  ChannelPresetV118 channel(int ch) => ChannelPresetV118(
    gainMatching: [for (var k = 0; k < 3; k++) GainMatching(volumeDb: 0, delayMs: 0)],
    matrix: [
      for (var j = 0; j < 4; j++) MatrixCell(gainDb: j == ch ? 0 : -80, mute: j == ch ? 0 : 1),
    ],
    volumeOutDb: -3.5,
    muteOut: 1,
    source: 0,
    delayInMs: 0,
    delayOutMs: ch * 0.25,
    polarity: ch == 3 ? 1 : 0,
    rmsLimiter: RmsLimiter(
      attackMs: 10,
      release: 16,
      thresholdVrms: 40,
      bypass: 0,
      auto: 1,
      max: 0,
    ),
    peakLimiter: PeakLimiter(holdMs: 10, decayMs: 100, thresholdVp: 56, bypass: 0, max: 0),
    inputEq: ch < 2
        ? eq(
            hp: const FilterBand(type: 4, enabled: true, gainDb: 0, freqHz: 38, q: 0.707),
            lp: const FilterBand(type: 6, enabled: true, gainDb: 0, freqHz: 125, q: 0.707),
          )
        : eq(),
    outputEq: eq(),
    outputMode: 0,
    firBypass: 1,
    volumeInDb: 0,
    noiseGate: 1,
    loadOhms: 8,
    sourceName: text(16, 'In${ch + 1}'),
    speakerName: text(16, ch < 2 ? 'Sub' : 'Top'),
    dynamicEq: DynamicEq(
      attackTimes: [10, 10, 10, 10],
      holdTimes: [0, 0, 0, 0],
      releaseTimes: [100, 100, 100, 100],
      knees: [0, 0, 0, 0],
      bandPoints: List.filled(16, 0),
      frequencies: [200, 2000, 8000],
      bypass: 1,
    ),
  );

  return PresetV118(
    deviceName: text(32, name),
    standby: 0,
    rotaryLock: 0,
    bridge: [1, 1],
    channels: [for (var ch = 0; ch < 4; ch++) channel(ch)],
    linkInput: List.filled(8, 0),
    linkOutput: List.filled(8, 0),
    sceneName: text(32, 'Test scene'),
    inputMutes: [1, 1, 1, 1],
    analogMatrix: [0, 0, 0, 0],
    priorities: [
      for (var i = 0; i < 4; i++) SourcePriority(first: 0, second: 1, backup: 2, threshold: -40),
    ],
    gains: [0, 0, 0, 0],
  );
}
