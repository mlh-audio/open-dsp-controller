// Pictures for the README, taken from the demo show at double resolution.
// Regenerate them on Linux, in app/, after a UI change that shows in the README:
//   flutter test tool/screenshots/readme_screenshots_test.dart
// The files land in doc/screenshots/. This is not part of the normal test
// run and compares nothing; look at the pictures before committing them.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:open_dsp_controller/app/app_controller.dart';
import 'package:open_dsp_controller/app/settings.dart';
import 'package:open_dsp_controller/app/show_library.dart';
import 'package:open_dsp_controller/core/core.dart';
import 'package:open_dsp_controller/demo/demo_fleet.dart';
import 'package:open_dsp_controller/ui/keys.dart';

import '../../test/ui/support/app_fonts.dart';
import '../../test/ui/support/app_harness.dart';

const _outDir = '../doc/screenshots';

/// Pages that would be cut off at the bottom at the desktop size.
const _tall = Size(1280, 920);

const _settings = AppSettings(language: AppLanguage.english, theme: AppThemeChoice.dark);

final String _amp1 = DemoFleet.hosts[0];
final String _amp2 = DemoFleet.hosts[1];
final String _amp3 = DemoFleet.hosts[2];
final String _amp4 = DemoFleet.hosts[3];

void main() {
  setUpAll(loadAppFonts);

  _shot('start', (h) async {}, mode: null, library: _library);

  _shot('overview', (h) async {
    await _groups(h);
    await h.tap(find.byKey(AppKeys.channelRow(_amp1, 2)));
  }, size: const Size(1440, 900));

  _shot('live', (h) async {
    await _groups(h);
    await _scenes(h);
    await h.tap(find.byKey(AppKeys.navLivePage));
    await h.tap(find.byKey(AppKeys.liveColumnHeader(h.controller.groups.groups.first.id)));
  }, size: TestSizes.ipadLandscape);

  _shot('groups', (h) async {
    await _groups(h);
    await h.tap(find.byKey(AppKeys.sidebarGroup(h.controller.groups.groups.first.id)));
  }, size: _tall);

  _shot('scenes', (h) async {
    await _groups(h);
    await _scenes(h);
    await h.run(h.controller.fleet!.setOutputVolume(_amp3, 1, -12), 1);
    await h.tap(find.byKey(AppKeys.navScenes));
  });

  _shot('eq', (h) async {
    await _topEq(h);
    await _openBlock(h, channel: 2, block: 'peq');
  }, size: _tall);

  _shot('crossover', (h) async {
    await _openBlock(h, channel: 0, block: 'hplp');
    await h.choose(find.byKey(AppKeys.xoMore), AppKeys.eqPhaseOverlayItem);
  });

  _shot('fir', (h) => _openBlock(h, channel: 2, block: 'fir'), size: _tall);

  _shot('limiter', (h) async {
    await _openBlock(h, channel: 0, block: 'limiter');
    await h.tester.enterText(find.byKey(AppKeys.limiterCalcPower(_amp1, 0)), '500');
  }, size: _tall);

  _shot('matrix', (h) async {
    await _openBlock(h, channel: 1, block: 'matrix');
    await h.tap(find.byKey(AppKeys.matrixMenuOpen));
    await h.tap(find.byKey(AppKeys.matrixCell(_amp1, 1, 1)));
  });

  _shot('amp', (h) async {
    await h.openAmpPage(_amp4);
    await h.tap(find.byKey(AppKeys.deviceSelect(_amp4)));
  });
}

/// Runs [prepare] in the demo show and writes `doc/screenshots/[name].png`.
void _shot(
  String name,
  Future<void> Function(AppHarness h) prepare, {
  Size size = TestSizes.desktop,
  AppMode? mode = AppMode.demo,
  ShowLibrary Function()? library,
}) {
  testApp(
    name,
    (h) async {
      // Tests draw shadows as black borders; the README shows real ones.
      debugDisableShadows = false;
      try {
        await prepare(h);
        await h.settle(const Duration(seconds: 1));
        await _capture(h.tester, name, size);
      } finally {
        debugDisableShadows = true;
      }
    },
    mode: mode,
    settings: _settings,
    size: size,
    library: library,
  );
}

Future<void> _capture(WidgetTester tester, String name, Size size) async {
  final layer = tester.binding.renderViews.single.debugLayer! as OffsetLayer;
  await tester.runAsync(() async {
    final image = await layer.toImage(Offset.zero & size, pixelRatio: 2);
    final png = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    File('$_outDir/$name.png')
      ..createSync(recursive: true)
      ..writeAsBytesSync(png!.buffer.asUint8List());
  });
}

Future<void> _openBlock(AppHarness h, {required int channel, required String block}) async {
  await h.tap(find.byKey(AppKeys.openChannel(_amp1, channel)));
  await h.tap(find.byKey(AppKeys.block(block)));
}

/// A plausible tuning of Top L, so the EQ page shows several bands.
Future<void> _topEq(AppHarness h) async {
  const bands = [
    FilterBand(type: 0, enabled: true, gainDb: -3.5, freqHz: 180, q: 1.4),
    FilterBand(type: 0, enabled: true, gainDb: 2, freqHz: 420, q: 1),
    FilterBand(type: 0, enabled: true, gainDb: -4.5, freqHz: 1250, q: 2.5),
    FilterBand(type: 0, enabled: true, gainDb: -3, freqHz: 3150, q: 3),
    FilterBand(type: 0, enabled: true, gainDb: 1.5, freqHz: 6300, q: 2),
    FilterBand(type: 2, enabled: true, gainDb: 3.5, freqHz: 11000, q: 0.8),
  ];
  for (final (i, band) in bands.indexed) {
    await h.run(
      h.controller.fleet!.setParameter(
        _amp1,
        DeviceParameter.filterBand(2, ChannelIo.output, i + 1),
        band,
      ),
      1,
    );
  }
}

Future<void> _groups(AppHarness h) async {
  final groups = h.controller.groups;
  GroupChannel out(String host, int ch) => (host: host, io: ChannelIo.output, channel: ch);
  final subs = groups.create('Subs', [out(_amp1, 0), out(_amp1, 1)])!;
  groups
    ..create('Tops', [out(_amp1, 2), out(_amp1, 3)])
    ..create('Delays', [out(_amp2, 1), out(_amp2, 2)])
    ..create('Monitors', [out(_amp3, 0), out(_amp3, 1), out(_amp3, 2), out(_amp3, 3)]);
  await h.run(groups.setVolume(subs.id, -2), 1);
  await h.run(groups.reserve(subs.id), 1);
  for (final (band, value) in const [
    (7, FilterBand(type: 0, enabled: true, gainDb: -3, freqHz: 80, q: 1.4)),
    (8, FilterBand(type: 1, enabled: true, gainDb: 3, freqHz: 45, q: 0.7)),
  ]) {
    await h.run(groups.setBand(subs.id, band, value), 1);
  }
}

/// Three scenes with different group levels; the first one is active.
Future<void> _scenes(AppHarness h) async {
  final groups = h.controller.groups;
  final scenes = h.controller.scenes;
  for (final (i, name) in ['Concert', 'Speeches', 'Break / DJ'].indexed) {
    if (i > 0) await h.run(groups.setVolume(groups.groups[i].id, -2.0 * i), 1);
    await h.run(scenes.store(name), 2);
  }
  await h.run(scenes.update(scenes.scenes.first.id), 2);
  scenes.dismissOutcome();
}

/// Recently opened shows for the start screen.
MemoryShowLibrary _library() {
  final library = MemoryShowLibrary();
  // MemoryShowLibrary.save completes synchronously.
  for (final (i, (name, modified, amps, groups, scenes)) in [
    ('City Festival 2027', DateTime(2026, 12, 9, 21, 40), 4, 3, 2),
    ('Club Monitors', DateTime(2026, 11, 28, 18, 5), 2, 1, 1),
    ('Rehearsal Hall', DateTime(2026, 11, 2, 10, 15), 6, 4, 3),
  ].indexed) {
    library.save(
      ShowEntry(
        id: 'show-$i',
        name: name,
        modified: modified,
        ampCount: amps,
        groupCount: groups,
        sceneCount: scenes,
      ),
      ShowFile(name: name),
    );
  }
  return library;
}
