// Golden pictures of the app screens: dark and light, English and German,
// desktop and iPad (UI spec 15). Regenerate after an intended UI change:
//   flutter test --update-goldens test/ui/golden
// and review the PNG diff in the pull request.
@Tags(['golden'])
library;

import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:open_dsp_controller/app/app_controller.dart';
import 'package:open_dsp_controller/app/host_system.dart';
import 'package:open_dsp_controller/app/settings.dart';
import 'package:open_dsp_controller/app/show_library.dart';
import 'package:open_dsp_controller/core/core.dart';
import 'package:open_dsp_controller/demo/demo_fleet.dart';
import 'package:open_dsp_controller/ui/app.dart';
import 'package:open_dsp_controller/ui/app_menus.dart' show AppMenuBar;
import 'package:open_dsp_controller/ui/keys.dart';
import 'package:open_dsp_controller/ui/widgets/block_chain.dart';

import '../support/app_harness.dart';

void main() {
  final variants = [
    for (final theme in [AppThemeChoice.dark, AppThemeChoice.light])
      for (final lang in [AppLanguage.english, AppLanguage.german])
        for (final (sizeName, size) in [('desktop', TestSizes.desktop), ('ipad', TestSizes.ipad)])
          (theme, lang, sizeName, size),
  ];

  for (final (theme, lang, sizeName, size) in variants) {
    final tag = '${theme.name}_${lang == AppLanguage.german ? 'de' : 'en'}_$sizeName';
    final settings = AppSettings(language: lang, theme: theme);

    testApp(
      'overview $tag',
      (h) async {
        // One amp with a fault, one with an open-load hint and one offline,
        // so the states show.
        h.demo.setScenario(
          DemoFleet.hosts[1],
          const DemoScenario(DemoScenarioKind.channelStatus, 2),
        );
        h.demo.setScenario(
          DemoFleet.hosts[2],
          const DemoScenario(DemoScenarioKind.channelStatus, 3),
        );
        h.demo.setScenario(DemoFleet.hosts[3], const DemoScenario(DemoScenarioKind.offline));
        await h.settle(const Duration(milliseconds: 4500));
        await expectLater(
          find.byType(Directionality).first,
          matchesGoldenFile('goldens/overview_$tag.png'),
        );
      },
      settings: settings,
      size: size,
    );

    // Design v4 R5c: the inspector with a channel (mockup mac_01; iPad
    // slides it in from the right, ipad_01b).
    testApp(
      'overview inspector $tag',
      (h) async {
        await h.settle(const Duration(seconds: 2));
        await h.tap(find.byKey(AppKeys.channelRow(DemoFleet.hosts[0], 2)));
        await h.settle(const Duration(milliseconds: 600));
        await expectLater(
          find.byType(Directionality).first,
          matchesGoldenFile('goldens/overview_inspector_$tag.png'),
        );
      },
      settings: settings,
      size: size,
    );

    // Design v4 R5b: the amp's "…" menu (mockup mac_01g) and the standby
    // question with its 2 s hold (mac_01h).
    testApp(
      'overview amp menu $tag',
      (h) async {
        await h.settle(const Duration(seconds: 2));
        await h.tap(find.byKey(AppKeys.ampMenu(DemoFleet.hosts[0])));
        await h.settle(const Duration(milliseconds: 400));
        await expectLater(
          find.byType(Directionality).first,
          matchesGoldenFile('goldens/overview_amp_menu_$tag.png'),
        );
      },
      settings: settings,
      size: size,
    );

    testApp(
      'standby dialog $tag',
      (h) async {
        await h.settle(const Duration(seconds: 2));
        await h.tap(find.byKey(AppKeys.standby(DemoFleet.hosts[0])));
        await h.settle(const Duration(milliseconds: 400));
        await expectLater(
          find.byType(Directionality).first,
          matchesGoldenFile('goldens/standby_dialog_$tag.png'),
        );
      },
      settings: settings,
      size: size,
    );

    // Design v4 R9b: "Amp per IP" names the amp before it is added
    // (mockup mac_60d) and "Aus der Show entfernen" lists what the show
    // loses (mac_60f).
    testApp(
      'add amp by IP answered $tag',
      (h) async {
        await h.settle(const Duration(seconds: 1));
        // The open amp search would sit behind the dialog; close it.
        final closeSearch = find.byKey(AppKeys.discoveryClose);
        if (closeSearch.evaluate().isNotEmpty) await h.tap(closeSearch);
        final empty = find.byKey(AppKeys.emptyAddIp);
        await h.tap(empty.evaluate().isNotEmpty ? empty : find.byKey(AppKeys.overviewAddIp));
        await h.tester.enterText(find.byKey(AppKeys.addIpField), '10.0.0.21');
        await h.tap(find.byKey(AppKeys.addIpCheck));
        await h.settle(const Duration(seconds: 2));
        await expectLater(
          find.byType(Directionality).first,
          matchesGoldenFile('goldens/add_ip_answered_$tag.png'),
        );
      },
      settings: settings,
      size: size,
      mode: AppMode.live,
      liveNetwork: discoveryNetwork,
    );

    testApp(
      'remove amp dialog $tag',
      (h) async {
        const host = '10.0.0.21';
        await h.settle(const Duration(seconds: 1));
        // The open amp search would sit behind the dialog; close it.
        final closeSearch = find.byKey(AppKeys.discoveryClose);
        if (closeSearch.evaluate().isNotEmpty) await h.tap(closeSearch);
        final empty = find.byKey(AppKeys.emptyAddIp);
        await h.tap(empty.evaluate().isNotEmpty ? empty : find.byKey(AppKeys.overviewAddIp));
        await h.tester.enterText(find.byKey(AppKeys.addIpField), host);
        await h.tap(find.byKey(AppKeys.addIpCheck));
        await h.settle(const Duration(seconds: 2));
        await h.tap(find.byKey(AppKeys.addIpConfirm));
        await h.settle(const Duration(seconds: 4));
        h.controller.groups.create('Subs', [
          (host: host, io: ChannelIo.output, channel: 0),
          (host: host, io: ChannelIo.output, channel: 1),
        ]);
        await h.settle(const Duration(milliseconds: 400));
        await h.ampMenu(host, AppKeys.removeHost(host));
        await h.settle(const Duration(milliseconds: 400));
        await expectLater(
          find.byType(Directionality).first,
          matchesGoldenFile('goldens/remove_amp_dialog_$tag.png'),
        );
      },
      settings: settings,
      size: size,
      mode: AppMode.live,
      liveNetwork: discoveryNetwork,
    );

    // Design v4 R4b: all muted (red bar with restore; one amp offline) and
    // the "Betrieb" level (bar with the 2 s hold back to editing).
    testApp(
      'mute all $tag',
      (h) async {
        h.demo.setScenario(DemoFleet.hosts[3], const DemoScenario(DemoScenarioKind.offline));
        await h.settle(const Duration(milliseconds: 4500));
        await h.hold(find.byKey(AppKeys.muteAll), const Duration(milliseconds: 1300));
        await h.settle(const Duration(seconds: 2));
        await expectLater(
          find.byType(Directionality).first,
          matchesGoldenFile('goldens/mute_all_$tag.png'),
        );
      },
      settings: settings,
      size: size,
    );

    testApp(
      'operate level $tag',
      (h) async {
        h.controller.setLevel(OperatingLevel.operate);
        await h.settle(const Duration(seconds: 1));
        await expectLater(
          find.byType(Directionality).first,
          matchesGoldenFile('goldens/operate_level_$tag.png'),
        );
      },
      settings: settings,
      size: size,
    );

    // Design v4 R11a (section 9): the problem list with JETZT (fault,
    // deviating limiter, offline amp), KURZ AUFGETRETEN (a DC protect
    // that came and went) and HINWEISE (open load on a spare output),
    // mockup mac_53 / ipad_43.
    Future<void> problemScene(AppHarness h) async {
      h.demo.setScenario(DemoFleet.hosts[0], const DemoScenario(DemoScenarioKind.channelStatus, 6));
      h.demo.setScenario(DemoFleet.hosts[1], const DemoScenario(DemoScenarioKind.channelStatus, 2));
      h.demo.setScenario(DemoFleet.hosts[2], const DemoScenario(DemoScenarioKind.channelStatus, 3));
      h.demo.setScenario(DemoFleet.hosts[3], const DemoScenario(DemoScenarioKind.offline));
      await h.settle(const Duration(milliseconds: 1500));
      h.demo.setScenario(DemoFleet.hosts[0], DemoScenario.normal);
      final d = h.controller.fleet!.device(DemoFleet.hosts[0])!;
      final store = d.parameters!.store;
      final p = DeviceParameter.limiter(ParameterKind.peakThreshold, 0);
      store.beginWrite(p, (d.value(p)! as double) + 4);
      store.finishWrite(p, image: store.image);
      await h.settle(const Duration(milliseconds: 3000));
    }

    testApp(
      'problems $tag',
      (h) async {
        await problemScene(h);
        await h.tap(find.byKey(AppKeys.problemCounter));
        await h.settle(const Duration(milliseconds: 400));
        await expectLater(
          find.byType(Directionality).first,
          matchesGoldenFile('goldens/problems_$tag.png'),
        );
      },
      settings: settings,
      size: size,
    );

    // mac_53b: nothing counts, the last solved problem below.
    testApp(
      'problems empty $tag',
      (h) async {
        final host = DemoFleet.hosts[3];
        h.demo.setScenario(host, const DemoScenario(DemoScenarioKind.offline));
        await h.settle(const Duration(milliseconds: 4500));
        await h.tap(find.byKey(AppKeys.problemCounter));
        await h.settle(const Duration(milliseconds: 200));
        await h.tap(find.byKey(AppKeys.problemCounter));
        h.demo.setScenario(host, DemoScenario.normal);
        await h.settle(const Duration(milliseconds: 6000));
        await h.tap(find.byKey(AppKeys.problemCounter));
        await h.settle(const Duration(milliseconds: 400));
        await expectLater(
          find.byType(Directionality).first,
          matchesGoldenFile('goldens/problems_empty_$tag.png'),
        );
      },
      settings: settings,
      size: size,
    );

    // mac_53c: details of a channel in protection.
    testApp(
      'problem help $tag',
      (h) async {
        final host = DemoFleet.hosts[1];
        h.demo.setScenario(host, const DemoScenario(DemoScenarioKind.channelStatus, 2));
        await h.settle(const Duration(milliseconds: 4500));
        await h.tap(find.byKey(AppKeys.problemCounter));
        await h.tap(find.byKey(AppKeys.problemHelp('ch:$host:1:${ProblemCode.chFault.id}')));
        await h.settle(const Duration(milliseconds: 400));
        await expectLater(
          find.byType(Directionality).first,
          matchesGoldenFile('goldens/problem_help_$tag.png'),
        );
      },
      settings: settings,
      size: size,
    );

    // mac_53d: a value the amp did not take (sent above the amp's value:
    // "Erneut senden" is the red hold).
    testApp(
      'problem deviating $tag',
      (h) async {
        await problemScene(h);
        final p = DeviceParameter.limiter(ParameterKind.peakThreshold, 0);
        await h.tap(find.byKey(AppKeys.problemCounter));
        await h.tap(
          find.byKey(
            AppKeys.problemHelp(
              'par:${DemoFleet.hosts[0]}:${p.name}:${ProblemCode.writeDeviating.id}',
            ),
          ),
        );
        await h.settle(const Duration(milliseconds: 400));
        await expectLater(
          find.byType(Directionality).first,
          matchesGoldenFile('goldens/problem_deviating_$tag.png'),
        );
      },
      settings: settings,
      size: size,
    );

    // mac_53e / ipad_43c: the log as a table (iPad: a sheet).
    testApp(
      'log $tag',
      (h) async {
        await problemScene(h);
        await h.tap(find.byKey(AppKeys.problemCounter));
        await h.tap(find.byKey(AppKeys.problemFullLog));
        await h.settle(const Duration(milliseconds: 600));
        await expectLater(
          find.byType(Directionality).first,
          matchesGoldenFile('goldens/log_$tag.png'),
        );
      },
      settings: settings,
      size: size,
    );

    // Design v4 R5a (section 1): start screen with a missing show file,
    // the "Neue Show" dialog, the row menu, the first start without shows
    // and a new show without amps.
    for (final (sub, sz) in [
      (sizeName, size),
      if (size == TestSizes.ipad) ('ipad_landscape', TestSizes.ipadLandscape),
    ]) {
      final t = '${theme.name}_${lang == AppLanguage.german ? 'de' : 'en'}_$sub';
      testApp(
        'start $t',
        (h) async {
          await expectLater(
            find.byType(Directionality).first,
            matchesGoldenFile('goldens/start_$t.png'),
          );
        },
        settings: settings,
        size: sz,
        mode: null,
        library: _library,
      );

      testApp(
        'empty overview $t',
        (h) async {
          await h.newShowFromStart(name: 'Stadtfest 2027');
          await h.settle(const Duration(seconds: 1));
          await expectLater(
            find.byType(Directionality).first,
            matchesGoldenFile('goldens/overview_empty_$t.png'),
          );
        },
        settings: settings,
        size: sz,
        mode: null,
        library: MemoryShowLibrary.new,
      );
    }

    testApp(
      'start new show $tag',
      (h) async {
        await h.tap(find.byKey(AppKeys.startNewShow));
        await h.tap(find.byKey(AppKeys.newShowGroupsTopSub));
        await h.settle(const Duration(milliseconds: 400));
        await expectLater(
          find.byType(Directionality).first,
          matchesGoldenFile('goldens/start_new_show_$tag.png'),
        );
      },
      settings: settings,
      size: size,
      mode: null,
      library: _library,
    );

    testApp(
      'start row menu $tag',
      (h) async {
        await h.tap(find.byKey(AppKeys.recentShowMenu('show-1')));
        await h.settle(const Duration(milliseconds: 400));
        await expectLater(
          find.byType(Directionality).first,
          matchesGoldenFile('goldens/start_row_menu_$tag.png'),
        );
      },
      settings: settings,
      size: size,
      mode: null,
      library: _library,
    );

    testApp(
      'start empty $tag',
      (h) async {
        await expectLater(
          find.byType(Directionality).first,
          matchesGoldenFile('goldens/start_empty_$tag.png'),
        );
      },
      settings: settings,
      size: size,
      mode: null,
      library: MemoryShowLibrary.new,
    );

    testApp(
      'discovery $tag',
      (h) async {
        // Live on a simulated network: one normal amp, one with fault,
        // network offline and IP problem, one without MAC; one opened.
        await h.settle(const Duration(seconds: 1));
        await h.tap(find.byKey(AppKeys.discoveryOpen('10.0.0.21')));
        await h.settle(const Duration(seconds: 2));
        await expectLater(
          find.byType(Directionality).first,
          matchesGoldenFile('goldens/discovery_$tag.png'),
        );
      },
      settings: settings,
      size: size,
      mode: AppMode.live,
      liveNetwork: discoveryNetwork,
    );

    testApp(
      'workspace routing $tag',
      (h) async {
        await h.openAmpPage(DemoFleet.hosts[0]);
        await h.settle(const Duration(seconds: 1));
        await expectLater(
          find.byType(Directionality).first,
          matchesGoldenFile('goldens/workspace_routing_$tag.png'),
        );
      },
      settings: settings,
      size: size,
    );

    testApp(
      'workspace routing newer $tag',
      (h) async {
        // The newer platform switches on signal loss: connection
        // "Automatic" with the failover card (the older platform has none).
        final host = DemoFleet.hosts[3];
        await h.openAmpPage(host);
        await h.tap(find.byKey(AppKeys.sourceItem(host, 0, 3)));
        await h.settle(const Duration(seconds: 2));
        await expectLater(
          find.byType(Directionality).first,
          matchesGoldenFile('goldens/workspace_routing_newer_$tag.png'),
        );
      },
      settings: settings,
      size: size,
    );

    testApp(
      'workspace input crossover $tag',
      (h) async {
        // The input Weiche page (DECISIONS 3b).
        await h.openAmpPage(DemoFleet.hosts[0]);
        await h.tap(find.byKey(AppKeys.block('hplp')));
        await h.tester.ensureVisible(find.byKey(AppKeys.eqPassCard(highPassSlot)));
        await h.settle(const Duration(seconds: 1));
        await expectLater(
          find.byType(Directionality).first,
          matchesGoldenFile('goldens/workspace_input_crossover_$tag.png'),
        );
      },
      settings: settings,
      size: size,
    );

    testApp(
      'workspace input peq $tag',
      (h) async {
        // The input PEQ page (DECISIONS 3c): table on desktop, band
        // buttons + editor on iPad.
        await h.openAmpPage(DemoFleet.hosts[0]);
        await h.tap(find.byKey(AppKeys.block('peq')));
        await h.tester.ensureVisible(find.byKey(AppKeys.eqGraph));
        await h.settle(const Duration(seconds: 1));
        await expectLater(
          find.byType(Directionality).first,
          matchesGoldenFile('goldens/workspace_input_peq_$tag.png'),
        );
      },
      settings: settings,
      size: size,
    );

    testApp(
      'workspace bypass dialog $tag',
      (h) async {
        // "Filter überbrücken" with an active high-pass: level 3 question
        // naming the high-pass and the outputs it protects (mac_32c).
        await h.openAmpPage(DemoFleet.hosts[0]);
        await h.tap(find.byKey(AppKeys.block('peq')));
        await h.tap(find.byKey(AppKeys.eqBypass));
        await h.settle(const Duration(milliseconds: 400));
        await expectLater(
          find.byType(Directionality).first,
          matchesGoldenFile('goldens/workspace_bypass_dialog_$tag.png'),
        );
      },
      settings: settings,
      size: size,
    );

    testApp(
      'workspace matrix $tag',
      (h) async {
        // Design v4 R6a: the central matrix page, opened from the matrix
        // junction of output 2 (its row is marked; the subs sum), with
        // the cell Mix R → Sub R selected.
        await h.tap(find.byKey(AppKeys.openChannel(DemoFleet.hosts[0], 1)));
        await h.tap(find.byKey(AppKeys.block('matrix')));
        await h.tap(find.byKey(AppKeys.matrixMenuOpen));
        await h.tap(find.byKey(AppKeys.matrixCell(DemoFleet.hosts[0], 1, 1)));
        await h.settle(const Duration(seconds: 1));
        await expectLater(
          find.byType(Directionality).first,
          matchesGoldenFile('goldens/workspace_matrix_$tag.png'),
        );
      },
      settings: settings,
      size: size,
    );

    testApp(
      'workspace matrix menu $tag',
      (h) async {
        // The matrix junction's menu at the end of an input chain.
        await h.openAmpPage(DemoFleet.hosts[0]);
        await h.tap(find.byKey(AppKeys.block('matrix')));
        await h.settle(const Duration(milliseconds: 400));
        await expectLater(
          find.byType(Directionality).first,
          matchesGoldenFile('goldens/workspace_matrix_menu_$tag.png'),
        );
      },
      settings: settings,
      size: size,
    );

    testApp(
      'workspace gate $tag',
      (h) async {
        // Design v4 R7a (mockup mac_41b): Sub L on firmware 1.18 with the
        // gate switched on: fixed threshold, sub hint with "Gate
        // ausschalten", preset bar under the chain.
        final host = DemoFleet.hosts[0];
        await h.tap(find.byKey(AppKeys.openChannel(host, 0)));
        await h.tap(find.byKey(AppKeys.noiseGate(host, 0)));
        await h.settle(const Duration(seconds: 1));
        await expectLater(
          find.byType(Directionality).first,
          matchesGoldenFile('goldens/workspace_gate_$tag.png'),
        );
      },
      settings: settings,
      size: size,
    );

    testApp(
      'workspace gate threshold $tag',
      (h) async {
        // Firmware 1.19: threshold field and slider with scale (mac_41).
        await h.tap(find.byKey(AppKeys.openChannel(DemoFleet.hosts[3], 1)));
        await h.settle(const Duration(seconds: 1));
        await expectLater(
          find.byType(Directionality).first,
          matchesGoldenFile('goldens/workspace_gate_threshold_$tag.png'),
        );
      },
      settings: settings,
      size: size,
    );

    testApp(
      'workspace eq $tag',
      (h) async {
        // Output PEQ of Sub L: curve, table, compare row (mac_43).
        await h.tap(find.byKey(AppKeys.openChannel(DemoFleet.hosts[0], 0)));
        await h.tap(find.byKey(AppKeys.block('peq')));
        await h.settle(const Duration(seconds: 1));
        await expectLater(
          find.byType(Directionality).first,
          matchesGoldenFile('goldens/workspace_eq_$tag.png'),
        );
      },
      settings: settings,
      size: size,
    );

    testApp(
      'workspace eq compare $tag',
      (h) async {
        // Output Weiche of Sub L with Top L, sum and whole path (mac_42).
        await h.tap(find.byKey(AppKeys.openChannel(DemoFleet.hosts[0], 0)));
        await h.tap(find.byKey(AppKeys.block('hplp')));
        await h.choose(
          find.byKey(AppKeys.eqCompare),
          AppKeys.eqCompareItem(DemoFleet.hosts[0], 'out3'),
        );
        await h.settle(const Duration(seconds: 1));
        await expectLater(
          find.byType(Directionality).first,
          matchesGoldenFile('goldens/workspace_eq_compare_$tag.png'),
        );
      },
      settings: settings,
      size: size,
    );

    testApp(
      'workspace eq large $tag',
      (h) async {
        // The curve fills the page, the band list is one row.
        await h.tap(find.byKey(AppKeys.openChannel(DemoFleet.hosts[0], 0)));
        await h.tap(find.byKey(AppKeys.block('peq')));
        await h.tap(find.byKey(AppKeys.eqLarge));
        await h.settle(const Duration(seconds: 1));
        await expectLater(
          find.byType(Directionality).first,
          matchesGoldenFile('goldens/workspace_eq_large_$tag.png'),
        );
      },
      settings: settings,
      size: size,
    );

    testApp(
      'workspace eq phase overlay $tag',
      (h) async {
        // The phase of the crossover curve over it, axis on the right.
        await h.tap(find.byKey(AppKeys.openChannel(DemoFleet.hosts[0], 0)));
        await h.tap(find.byKey(AppKeys.block('hplp')));
        await h.choose(find.byKey(AppKeys.xoMore), AppKeys.eqPhaseOverlayItem);
        await h.settle(const Duration(seconds: 1));
        await expectLater(
          find.byType(Directionality).first,
          matchesGoldenFile('goldens/workspace_eq_phase_overlay_$tag.png'),
        );
      },
      settings: settings,
      size: size,
    );

    testApp(
      'workspace eq phase $tag',
      (h) async {
        // Phase of the whole path, Top L dashed, marker at the crossover (mac_42b).
        await h.tap(find.byKey(AppKeys.openChannel(DemoFleet.hosts[0], 0)));
        await h.tap(find.byKey(AppKeys.block('hplp')));
        await h.choose(
          find.byKey(AppKeys.eqCompare),
          AppKeys.eqCompareItem(DemoFleet.hosts[0], 'out3'),
        );
        await h.tap(find.byKey(AppKeys.eqViewPhase));
        await h.settle(const Duration(seconds: 1));
        await expectLater(
          find.byType(Directionality).first,
          matchesGoldenFile('goldens/workspace_eq_phase_$tag.png'),
        );
      },
      settings: settings,
      size: size,
    );

    testApp(
      'workspace eq delay $tag',
      (h) async {
        // Group delay of the whole path vs Top L (mac_42e).
        await h.tap(find.byKey(AppKeys.openChannel(DemoFleet.hosts[0], 0)));
        await h.tap(find.byKey(AppKeys.block('hplp')));
        await h.choose(
          find.byKey(AppKeys.eqCompare),
          AppKeys.eqCompareItem(DemoFleet.hosts[0], 'out3'),
        );
        await h.tap(find.byKey(AppKeys.eqViewGroupDelay));
        await h.settle(const Duration(seconds: 1));
        await expectLater(
          find.byType(Directionality).first,
          matchesGoldenFile('goldens/workspace_eq_delay_$tag.png'),
        );
      },
      settings: settings,
      size: size,
    );

    testApp(
      'channel paste $tag',
      (h) async {
        // Tools package: Top L copied, paste dialog on Sub R with a second
        // target on Amp 2.
        await h.tap(find.byKey(AppKeys.openChannel(DemoFleet.hosts[0], 2)));
        await h.tap(find.byKey(AppKeys.channelCopy));
        await h.settle(const Duration(seconds: 3));
        await h.tap(find.byKey(AppKeys.channelSelect(DemoFleet.hosts[0], 'out2')));
        await h.tap(find.byKey(AppKeys.channelPaste));
        await h.tap(find.byKey(AppKeys.channelPasteTarget(DemoFleet.hosts[1], 'out1')));
        await h.settle(const Duration(seconds: 1));
        await expectLater(
          find.byType(Directionality).first,
          matchesGoldenFile('goldens/channel_paste_$tag.png'),
        );
      },
      settings: settings,
      size: size,
    );

    testApp(
      'speaker preset locked $tag',
      (h) async {
        // Tools package: Top L saved as speaker preset (locked); limiter
        // block open with the lock note and lock glyphs in the chain.
        final host = DemoFleet.hosts[0];
        await h.tap(find.byKey(AppKeys.openChannel(host, 2)));
        await h.settle(const Duration(seconds: 2));
        final presets = h.controller.speakerPresets;
        final p = presets.capture(h.device(host), 2, 'Top 12/1', withPeq: false, withFir: false)!;
        await presets.saveToLibrary(p);
        presets.attach(host, 2, p);
        await h.tap(find.byKey(AppKeys.block(ChainBlock.limiter.id)));
        await h.settle(const Duration(seconds: 1));
        await expectLater(
          find.byType(Directionality).first,
          matchesGoldenFile('goldens/speaker_preset_locked_$tag.png'),
        );
      },
      settings: settings,
      size: size,
    );

    testApp(
      'speaker preset library $tag',
      (h) async {
        // Tools package: library dialog on Sub R with one preset selected.
        final host = DemoFleet.hosts[0];
        await h.tap(find.byKey(AppKeys.openChannel(host, 2)));
        await h.settle(const Duration(seconds: 2));
        final presets = h.controller.speakerPresets;
        await presets.saveToLibrary(
          presets.capture(h.device(host), 2, 'Top 12/1', withPeq: true, withFir: false)!,
        );
        await presets.saveToLibrary(
          presets.capture(h.device(host), 0, 'Sub 18', withPeq: false, withFir: false)!,
        );
        await h.tap(find.byKey(AppKeys.channelSelect(host, 'out2')));
        await h.tap(find.byKey(AppKeys.presetBar));
        await h.tap(find.byKey(AppKeys.presetLoad));
        await h.tap(find.byKey(AppKeys.presetItem(presets.library.last.id)));
        await h.settle(const Duration(seconds: 1));
        await expectLater(
          find.byType(Directionality).first,
          matchesGoldenFile('goldens/speaker_preset_library_$tag.png'),
        );
      },
      settings: settings,
      size: size,
    );

    testApp(
      'device class $tag',
      (h) async {
        // Tools package: power class and bridge on the first amp, with a
        // rated voltage that does not fit the class (warning + estimate).
        final host = DemoFleet.hosts[0];
        await h.openAmpPage(host);
        await h.tap(find.byKey(AppKeys.deviceSelect(host)));
        h.controller.setRatedVrms(host, 126.5);
        await h.settle(const Duration(seconds: 1));
        await h.tester.ensureVisible(find.byKey(AppKeys.classSection(host)));
        await h.settle(const Duration(seconds: 1));
        await expectLater(
          find.byType(Directionality).first,
          matchesGoldenFile('goldens/device_class_$tag.png'),
        );
      },
      settings: settings,
      size: size,
    );

    testApp(
      'workspace eq group $tag',
      (h) async {
        // U6 part 2: Top L in group Tops; band 8 belongs to the group
        // (group colour, banner), band 3 was in use (conflict, stays its own).
        await _demoGroups(h);
        await h.tap(find.byKey(AppKeys.navOverview));
        await h.tap(find.byKey(AppKeys.openChannel(DemoFleet.hosts[0], 2)));
        await h.tap(find.byKey(AppKeys.block('peq')));
        await h.settle(const Duration(seconds: 1));
        await h.tap(find.byKey(AppKeys.eqBand(8)));
        await h.settle(const Duration(seconds: 1));
        await expectLater(
          find.byType(Directionality).first,
          matchesGoldenFile('goldens/workspace_eq_group_$tag.png'),
        );
      },
      settings: settings,
      size: size,
    );

    testApp(
      'workspace fir $tag',
      (h) async {
        // Output 3 of the first amp (Top L): demo FIR, active, curve.
        await h.tap(find.byKey(AppKeys.openChannel(DemoFleet.hosts[0], 2)));
        await h.tap(find.byKey(AppKeys.block('fir')));
        await h.settle(const Duration(seconds: 1));
        await expectLater(
          find.byType(Directionality).first,
          matchesGoldenFile('goldens/workspace_fir_$tag.png'),
        );
      },
      settings: settings,
      size: size,
    );

    testApp(
      'speaker preset save $tag',
      (h) async {
        final host = DemoFleet.hosts[0];
        await h.run(
          h.controller.fleet!.setChannelValues(host, {
            DeviceParameter.delay(2, ChannelIo.output): 1.8,
            DeviceParameter.polarity(2): true,
          }),
          2,
        );
        await h.tap(find.byKey(AppKeys.openChannel(host, 2)));
        await h.tap(find.byKey(AppKeys.presetBar));
        await h.tap(find.byKey(AppKeys.presetSave));
        await h.settle(const Duration(seconds: 1));
        await expectLater(
          find.byType(Directionality).first,
          matchesGoldenFile('goldens/speaker_preset_save_$tag.png'),
        );
      },
      settings: settings,
      size: size,
    );

    if (!TestSizes.isIpad(size)) {
      // Windows only: macOS shows the same menus in its own menu bar.
      testApp(
        'menu bar $tag',
        (h) async {
          OpenDspApp.shellKey.currentState!.openDevice(DemoFleet.hosts[0]);
          await h.settle(const Duration(seconds: 1));
          for (final id in ['show', 'amp', 'control']) {
            await h.tester.tap(find.byKey(AppKeys.menuBarItem(id)));
            await h.settle(const Duration(milliseconds: 500));
            await expectLater(
              find.byType(Directionality).first,
              matchesGoldenFile('goldens/menu_bar_${id}_$tag.png'),
            );
            await h.tester.tap(find.byKey(AppKeys.menuBarItem(id)));
            await h.settle(const Duration(milliseconds: 500));
          }
        },
        settings: settings,
        size: size,
        menuBar: AppMenuBar.window,
      );
    }

    testApp(
      'show versions $tag',
      (h) async {
        await h.tap(find.byKey(AppKeys.recentShowMenu('show-1')));
        await h.tap(find.byKey(AppKeys.recentShowVersions('show-1')));
        await h.tap(find.byKey(AppKeys.showVersion('20261209T191500Z')));
        await h.settle();
        await expectLater(
          find.byType(Directionality).first,
          matchesGoldenFile('goldens/show_versions_$tag.png'),
        );
      },
      settings: settings,
      size: size,
      mode: null,
      library: () {
        final lib = MemoryShowLibrary();
        for (final (i, t) in [
          DateTime.utc(2026, 12, 6, 21, 40),
          DateTime.utc(2026, 12, 9, 18, 5),
          DateTime.utc(2026, 12, 9, 19, 15),
          DateTime.utc(2026, 12, 9, 20, 30),
        ].indexed) {
          unawaited(
            lib.save(
              ShowEntry(id: 'show-1', name: 'Club', modified: t),
              ShowFile(
                name: 'Club',
                groups: [for (var g = 0; g < i; g++) ShowGroup(id: 'g$g', name: 'G$g')],
              ),
            ),
          );
        }
        return lib;
      },
    );

    testApp(
      'eq as fir $tag',
      (h) async {
        // EQ as FIR: the bands 512 taps can follow are chosen.
        await h.tap(find.byKey(AppKeys.openChannel(DemoFleet.hosts[0], 2)));
        await h.tap(find.byKey(AppKeys.block('fir')));
        await h.settle(const Duration(seconds: 1));
        await h.choose(find.byKey(AppKeys.firMore), AppKeys.eqAsFir);
        await h.settle(const Duration(seconds: 1));
        await expectLater(
          find.byType(Directionality).first,
          matchesGoldenFile('goldens/eq_as_fir_$tag.png'),
        );
      },
      settings: settings,
      size: size,
    );

    testApp(
      'xo phase $tag',
      (h) async {
        // Phase correction of the crossover: both tops and both subs.
        await h.tap(find.byKey(AppKeys.openChannel(DemoFleet.hosts[0], 2)));
        await h.tap(find.byKey(AppKeys.block('hplp')));
        await h.choose(find.byKey(AppKeys.xoMore), AppKeys.xoPhase);
        await h.settle(const Duration(seconds: 3));
        await expectLater(
          find.byType(Directionality).first,
          matchesGoldenFile('goldens/xo_phase_$tag.png'),
        );
      },
      settings: settings,
      size: size,
    );

    testApp(
      'fir load boost $tag',
      (h) async {
        // Load dialog with a file that boosts > 6 dB: orange, 2 s hold (mac_44b).
        await h.tap(find.byKey(AppKeys.openChannel(DemoFleet.hosts[0], 0)));
        await h.tap(find.byKey(AppKeys.block('fir')));
        final taps = List<double>.generate(48, (i) => i == 0 ? 1.0 : (i < 24 ? 0.09 : 0.0));
        (h.controller.firFiles as MemoryFirFileSource).next = PickedFile(
          'sub18_v3.txt',
          Uint8List.fromList(utf8.encode(taps.join('\n'))),
        );
        await h.tap(find.byKey(AppKeys.firLoad));
        await h.settle(const Duration(seconds: 1));
        await expectLater(
          find.byType(Directionality).first,
          matchesGoldenFile('goldens/fir_load_boost_$tag.png'),
        );
      },
      settings: settings,
      size: size,
    );

    testApp(
      'fir off ask $tag',
      (h) async {
        // Switching an active FIR off: level 3 (mac_44c).
        await h.tap(find.byKey(AppKeys.openChannel(DemoFleet.hosts[0], 2)));
        await h.tap(find.byKey(AppKeys.block('fir')));
        await h.tap(find.byKey(AppKeys.firBypass));
        await h.settle(const Duration(seconds: 1));
        await expectLater(
          find.byType(Directionality).first,
          matchesGoldenFile('goldens/fir_off_ask_$tag.png'),
        );
      },
      settings: settings,
      size: size,
    );

    testApp(
      'workspace deq $tag',
      (h) async {
        // Dyn. EQ reported on by the amp: warn block and page (mac_45).
        final host = DemoFleet.hosts[3];
        unawaited(
          h.controller.fleet!.setParameter(
            host,
            DeviceParameter.deq(ParameterKind.deqBypass, 0),
            false,
          ),
        );
        await h.settle(const Duration(seconds: 1));
        await h.tap(find.byKey(AppKeys.openChannel(host, 0)));
        await h.tap(find.byKey(AppKeys.block('dynamiceq')));
        await h.settle(const Duration(seconds: 1));
        await expectLater(
          find.byType(Directionality).first,
          matchesGoldenFile('goldens/workspace_deq_$tag.png'),
        );
      },
      settings: settings,
      size: size,
    );

    testApp(
      'workspace limiter $tag',
      (h) async {
        // Sub L of the first amp limits a little; its peak limiter is
        // unverified (after a recall), with Write again.
        h.device(DemoFleet.hosts[0]).parameters!.markPeakUnverified([0], 'golden');
        await h.tap(find.byKey(AppKeys.openChannel(DemoFleet.hosts[0], 0)));
        await h.tap(find.byKey(AppKeys.block('limiter')));
        await h.settle(const Duration(seconds: 1));
        await expectLater(
          find.byType(Directionality).first,
          matchesGoldenFile('goldens/workspace_limiter_$tag.png'),
        );
      },
      settings: settings,
      size: size,
    );

    testApp(
      'workspace limiter calc $tag',
      (h) async {
        // Calculator: 500 W continuous at 8 Ω -> 63.2 Vrms / 89.1 Vp,
        // applied: thresholds and the white speaker mark.
        const host = '192.0.2.11';
        await h.tap(find.byKey(AppKeys.openChannel(host, 0)));
        await h.tap(find.byKey(AppKeys.block('limiter')));
        await h.settle(const Duration(milliseconds: 500));
        await h.tester.enterText(find.byKey(AppKeys.limiterCalcPower(host, 0)), '500');
        await h.tap(find.byKey(AppKeys.limiterCalcOhms(8)));
        await h.tester.ensureVisible(find.byKey(AppKeys.limiterCalcApply(host, 0)));
        await h.tap(find.byKey(AppKeys.limiterCalcApply(host, 0)));
        await h.settle(const Duration(seconds: 1));
        await h.tester.ensureVisible(find.byKey(AppKeys.limiterCalcApply(host, 0)));
        await h.settle(const Duration(milliseconds: 300));
        await expectLater(
          find.byType(Directionality).first,
          matchesGoldenFile('goldens/workspace_limiter_calc_$tag.png'),
        );
        // Raising the RMS threshold above the mark asks (level 3).
        await h.tester.ensureVisible(find.byKey(AppKeys.limiterRmsThreshold(host, 0)));
        await h.tap(find.byKey(AppKeys.limiterRmsThreshold(host, 0)));
        await h.tester.enterText(
          find.descendant(
            of: find.byKey(AppKeys.limiterRmsThreshold(host, 0)),
            matching: find.byType(EditableText),
          ),
          '75',
        );
        await h.tester.testTextInput.receiveAction(TextInputAction.done);
        await h.settle(const Duration(milliseconds: 500));
        await expectLater(
          find.byType(Directionality).first,
          matchesGoldenFile('goldens/limiter_raise_ask_$tag.png'),
        );
      },
      settings: settings,
      size: size,
    );

    testApp(
      'workspace output $tag',
      (h) async {
        // Newer platform: output mode, load, polarity hint.
        await h.tap(find.byKey(AppKeys.openChannel(DemoFleet.hosts[3], 0)));
        await h.tap(find.byKey(AppKeys.block('output')));
        await h.settle(const Duration(milliseconds: 500));
        await expectLater(
          find.byType(Directionality).first,
          matchesGoldenFile('goldens/workspace_output_$tag.png'),
        );
      },
      settings: settings,
      size: size,
    );

    testApp(
      'output mode ask $tag',
      (h) async {
        // Level 3 question for 70 V on the newer platform (mac_47b).
        await h.tap(find.byKey(AppKeys.openChannel(DemoFleet.hosts[3], 0)));
        await h.tap(find.byKey(AppKeys.block('output')));
        await h.tap(
          find.byKey(AppKeys.outputModeItem(DemoFleet.hosts[3], 0, OutputMode.line70V.code)),
        );
        await h.settle(const Duration(milliseconds: 500));
        await expectLater(
          find.byType(Directionality).first,
          matchesGoldenFile('goldens/output_mode_ask_$tag.png'),
        );
      },
      settings: settings,
      size: size,
    );

    testApp(
      'workspace device $tag',
      (h) async {
        // Newer platform: identify, serial / run time, rotary lock, standby.
        await h.openAmpPage(DemoFleet.hosts[3]);
        await h.tap(find.byKey(AppKeys.deviceSelect(DemoFleet.hosts[3])));
        await h.settle(const Duration(seconds: 1));
        await expectLater(
          find.byType(Directionality).first,
          matchesGoldenFile('goldens/workspace_device_$tag.png'),
        );
      },
      settings: settings,
      size: size,
    );

    // Groups (design v4 R10a, mac_50 / ipad_40): the Subs page with its
    // level, the channels (Sub R left out of the group EQ) and the group
    // EQ; then the delete question (mac_50b). The Tops page shows a band
    // in use (conflict).
    for (final (sub, sz) in [
      (sizeName, size),
      if (size == TestSizes.ipad) ('ipad_landscape', TestSizes.ipadLandscape),
    ]) {
      final t = '${theme.name}_${lang == AppLanguage.german ? 'de' : 'en'}_$sub';
      testApp(
        'groups $t',
        (h) async {
          await _demoGroups(h);
          final groups = h.controller.groups;
          final subs = groups.groups.first;
          final pending = groups.setBand(
            subs.id,
            7,
            const FilterBand(type: 0, enabled: true, gainDb: 2, freqHz: 63, q: 1.4),
          );
          await h.settle(const Duration(seconds: 1));
          await pending;
          await groups.setExcluded(subs.id, subs.members.last, excluded: true);
          await h.tap(find.byKey(AppKeys.sidebarGroup(subs.id)));
          await h.settle(const Duration(seconds: 1));
          await expectLater(
            find.byType(Directionality).first,
            matchesGoldenFile('goldens/groups_$t.png'),
          );
          await h.tap(find.byKey(AppKeys.groupMenu));
          await h.tap(find.byKey(AppKeys.groupDelete));
          await h.settle(const Duration(milliseconds: 400));
          await expectLater(
            find.byType(Directionality).first,
            matchesGoldenFile('goldens/group_delete_$t.png'),
          );
          await h.tap(find.byKey(AppKeys.groupDeleteCancel));
          await h.tap(find.byKey(AppKeys.sidebarGroup(groups.groups.last.id)));
          await h.settle(const Duration(seconds: 1));
          await expectLater(
            find.byType(Directionality).first,
            matchesGoldenFile('goldens/group_conflict_$t.png'),
          );
        },
        settings: settings,
        size: sz,
      );
    }

    testApp(
      'overview groups $tag',
      (h) async {
        await _demoGroups(h);
        await h.tap(find.byKey(AppKeys.overviewSelect));
        await h.tap(find.byKey(AppKeys.rowSelect(DemoFleet.hosts[1], 1)));
        await h.tap(find.byKey(AppKeys.rowSelect(DemoFleet.hosts[1], 2)));
        await h.tester.drag(find.byKey(AppKeys.screenOverview), const Offset(0, 2000));
        await h.settle(const Duration(seconds: 1));
        await expectLater(
          find.byType(Directionality).first,
          matchesGoldenFile('goldens/overview_groups_$tag.png'),
        );
      },
      settings: settings,
      size: size,
    );

    // R10b: the live page (mac_51 / ipad_41): scene line with the active
    // scene, strips with one meter per channel, GR bar, partial mute;
    // Subs selected (inspector on the Mac); then `Szene wechseln` (mac_51b).
    for (final (sub, sz) in [
      (sizeName, size),
      if (size == TestSizes.ipad) ('ipad_landscape', TestSizes.ipadLandscape),
    ]) {
      final t = '${theme.name}_${lang == AppLanguage.german ? 'de' : 'en'}_$sub';
      testApp(
        'live $t',
        (h) async {
          await _demoGroups(h);
          final groups = h.controller.groups;
          GroupChannel out(String host, int ch) => (host: host, io: ChannelIo.output, channel: ch);
          final a2 = DemoFleet.hosts[1];
          final a3 = DemoFleet.hosts[2];
          groups.create('Delays', [out(a2, 1), out(a2, 2)]);
          groups.create('Monitors', [out(a3, 0), out(a3, 1), out(a3, 2), out(a3, 3)]);
          await h.settle(const Duration(seconds: 1));
          await _demoScenes(h, ['Konzert', 'Rede', 'Pause / DJ']);
          // Konzert takes the state now: it is the active scene.
          final scenes = h.controller.scenes;
          final update = scenes.update(scenes.scenes.first.id);
          await h.settle(const Duration(seconds: 2));
          await update;
          scenes.dismissOutcome();
          // Delay R muted: the Delays strip shows the partial M.
          final mute = h.controller.fleet!.setParameter(
            a2,
            DeviceParameter.mute(2, ChannelIo.output),
            true,
          );
          await h.settle(const Duration(seconds: 1));
          await mute;
          await h.tap(find.byKey(AppKeys.navLivePage));
          await h.tap(find.byKey(AppKeys.liveColumnHeader(groups.groups.first.id)));
          await h.settle(const Duration(seconds: 2));
          await expectLater(
            find.byType(Directionality).first,
            matchesGoldenFile('goldens/live_$t.png'),
          );
          if (sub == 'ipad_landscape') return;
          await h.tap(find.byKey(AppKeys.liveSceneSwitch));
          await h.settle(const Duration(milliseconds: 600));
          await expectLater(
            find.byType(Directionality).first,
            matchesGoldenFile('goldens/live_switch_$t.png'),
          );
        },
        settings: settings,
        size: sz,
      );
    }

    // U7: scenes of the show with stored slots, differences and the
    // result of the last store; then the recall sheet.
    testApp(
      'scenes $tag',
      (h) async {
        // R10c (mac_52/52b/52c): Konzert active with a change since,
        // Rede and Pause / DJ with their difference; then the recall
        // dialog of Pause / DJ and the result after a recall.
        await _demoGroups(h);
        await _demoScenes(h, ['Konzert', 'Rede', 'Pause / DJ']);
        final scenes = h.controller.scenes;
        final update = scenes.update(scenes.scenes.first.id);
        await h.settle(const Duration(seconds: 2));
        await update;
        scenes.dismissOutcome();
        final change = h.controller.fleet!.setOutputVolume(DemoFleet.hosts[2], 1, -12);
        await h.settle(const Duration(seconds: 1));
        await change;
        await h.tap(find.byKey(AppKeys.navScenes));
        await h.settle(const Duration(seconds: 1));
        await expectLater(
          find.byType(Directionality).first,
          matchesGoldenFile('goldens/scenes_$tag.png'),
        );
        await h.tap(find.byKey(AppKeys.sceneRecall(scenes.scenes.last.id)));
        await h.settle(const Duration(milliseconds: 600));
        await expectLater(
          find.byType(Directionality).first,
          matchesGoldenFile('goldens/scene_recall_$tag.png'),
        );
        if (size != TestSizes.desktop) return;
        await h.hold(find.byKey(AppKeys.sceneRecallHold), const Duration(milliseconds: 2200));
        await h.settle(const Duration(seconds: 6));
        await expectLater(
          find.byType(Directionality).first,
          matchesGoldenFile('goldens/scene_recalled_$tag.png'),
        );
      },
      settings: settings,
      size: size,
    );

    // U7 part 2: a show file opened offline (stand-ins, OFFLINE frame).
    testApp(
      'offline $tag',
      (h) async {
        await h.controller.saveShowFile();
        final files = h.controller.showFiles as MemoryShowFileSource;
        files.next = PickedFile('Demo.dspshow', files.saved.values.first);
        final opened = h.controller.openShowFile();
        await h.settle(const Duration(seconds: 3));
        await opened;
        // Design v4 R11c (mac_55): no live values offline, prepared changes
        // per amp.
        final host = h.controller.fleet!.devices.first.host;
        unawaited(h.controller.fleet!.setOutputVolume(host, 0, -9));
        await h.settle(const Duration(seconds: 1));
        await expectLater(
          find.byType(Directionality).first,
          matchesGoldenFile('goldens/offline_$tag.png'),
        );
      },
      settings: settings,
      size: size,
    );

    // Design v4 R11c (mac_55b): an amp page offline says "Nur in der Show"
    // with the changes on this page.
    testApp(
      'offline page $tag',
      (h) async {
        await h.controller.saveShowFile();
        final files = h.controller.showFiles as MemoryShowFileSource;
        files.next = PickedFile('Demo.dspshow', files.saved.values.first);
        final opened = h.controller.openShowFile();
        await h.settle(const Duration(seconds: 3));
        await opened;
        final host = h.controller.fleet!.devices.first.host;
        await h.tap(find.byKey(AppKeys.openChannel(host, 0)));
        await h.tap(find.byKey(AppKeys.noiseGate(host, 0)));
        unawaited(
          h.controller.fleet!.setParameter(
            host,
            DeviceParameter.noiseGate(0),
            !(h.controller.fleet!.device(host)!.value(DeviceParameter.noiseGate(0))! as bool),
          ),
        );
        await h.settle(const Duration(seconds: 1));
        await expectLater(
          find.byType(Directionality).first,
          matchesGoldenFile('goldens/offline_page_$tag.png'),
        );
      },
      settings: settings,
      size: size,
    );

    // Design v4 R11 (mac_56, mac_56b/c, ipad_46): connected after offline
    // work, the dialog asks per amp; Stage left gets the show (with a
    // limiter the amp had lowered: red hold), Stage right gives its state.
    Future<void> syncScene(AppHarness h) async {
      h.controller.addManualHost('10.0.0.21');
      h.controller.addManualHost('10.0.0.23');
      await h.settle(const Duration(seconds: 2));
      h.controller.renameAmp('10.0.0.21', 'Stage left');
      h.controller.renameAmp('10.0.0.23', 'Stage right');
      final off = h.controller.workOffline();
      await h.settle(const Duration(seconds: 2));
      await off;
      final f = h.controller.fleet!;
      final w = [
        f.setOutputVolume('10.0.0.21', 0, -12),
        f.setOutputMute('10.0.0.21', 1, true),
        f.setOutputVolume('10.0.0.23', 2, -6),
      ];
      await h.settle(const Duration(seconds: 2));
      await Future.wait(w);
      final thr = DeviceParameter.limiter(ParameterKind.rmsThreshold, 3);
      final amp = h.factory.liveNetwork!.amps['10.0.0.21']!;
      thr.writeInto(amp.image, (thr.decode(amp.image) as double) - 10);
      final on = h.controller.connectShow();
      await h.settle(const Duration(seconds: 3));
      await on;
      final right = h.controller.show!.ampOf('10.0.0.23')!.id;
      await h.tap(find.byKey(AppKeys.syncTake(right)));
      await h.settle(const Duration(milliseconds: 400));
    }

    testApp(
      'show sync $tag',
      (h) async {
        await syncScene(h);
        await expectLater(
          find.byType(Directionality).first,
          matchesGoldenFile('goldens/show_sync_$tag.png'),
        );
      },
      settings: settings,
      size: size,
      mode: AppMode.live,
      liveNetwork: discoveryNetwork,
    );

    testApp(
      'show sync result $tag',
      (h) async {
        await syncScene(h);
        await h.hold(find.byKey(AppKeys.syncApply), const Duration(milliseconds: 2200));
        await h.settle(const Duration(seconds: 5));
        await expectLater(
          find.byType(Directionality).first,
          matchesGoldenFile('goldens/show_sync_result_$tag.png'),
        );
      },
      settings: settings,
      size: size,
      mode: AppMode.live,
      liveNetwork: discoveryNetwork,
    );

    testApp(
      'show sync later $tag',
      (h) async {
        await syncScene(h);
        await h.tap(find.byKey(AppKeys.syncLater));
        await h.settle(const Duration(milliseconds: 400));
        await expectLater(
          find.byType(Directionality).first,
          matchesGoldenFile('goldens/show_sync_later_$tag.png'),
        );
      },
      settings: settings,
      size: size,
      mode: AppMode.live,
      liveNetwork: discoveryNetwork,
    );

    testApp(
      'network confirm $tag',
      (h) async {
        // U8: the confirm step of a static change, before / after.
        await h.openAmpPage(DemoFleet.hosts[3]);
        await h.tap(find.byKey(AppKeys.deviceSelect(DemoFleet.hosts[3])));
        await h.settle(const Duration(seconds: 1));
        await h.tap(find.byKey(AppKeys.networkEdit(DemoFleet.hosts[3])));
        await h.tester.enterText(find.byKey(AppKeys.networkIpField), '192.0.2.40');
        await h.settle(const Duration(milliseconds: 200));
        await h.tap(find.byKey(AppKeys.networkNext));
        await h.settle(const Duration(milliseconds: 400));
        await expectLater(
          find.byType(Directionality).first,
          matchesGoldenFile('goldens/network_confirm_$tag.png'),
        );
      },
      settings: settings,
      size: size,
    );

    // U7 part 3: Device › Tools, the amp's own slot list.
    testApp(
      'device slots $tag',
      (h) async {
        h.demo.amp(DemoFleet.hosts[0]).presetNames
          ..[0] = 'Main'
          ..[1] = 'Band'
          ..[4] = 'DJ';
        final stored = h.controller.scenes.store('Show A');
        await h.settle(const Duration(seconds: 3));
        await stored;
        await h.openAmpPage(DemoFleet.hosts[0]);
        await h.tap(find.byKey(AppKeys.deviceSelect(DemoFleet.hosts[0])));
        await h.settle(const Duration(seconds: 1));
        await h.tap(find.byKey(AppKeys.toolsSlots(DemoFleet.hosts[0])));
        await h.settle(const Duration(seconds: 1));
        await expectLater(
          find.byType(Directionality).first,
          matchesGoldenFile('goldens/device_slots_$tag.png'),
        );
      },
      settings: settings,
      size: size,
    );

    // U7 part 3: what an older .sd file holds, before it goes to a newer amp.
    testApp(
      'preset import $tag',
      (h) async {
        final f = h.controller.fleet!.exportPresetFile(DemoFleet.hosts[0], includeFir: false);
        await h.settle(const Duration(seconds: 2));
        final bytes = (await f)!.encode();
        await h.openAmpPage(DemoFleet.hosts[3]);
        await h.tap(find.byKey(AppKeys.deviceSelect(DemoFleet.hosts[3])));
        await h.settle(const Duration(seconds: 1));
        (h.controller.showFiles as MemoryShowFileSource).nextPreset = PickedFile(
          'Stage left - Main.sd',
          bytes,
        );
        await h.tap(find.byKey(AppKeys.toolsImport(DemoFleet.hosts[3])));
        await h.settle(const Duration(milliseconds: 400));
        await expectLater(
          find.byType(Directionality).first,
          matchesGoldenFile('goldens/preset_import_$tag.png'),
        );
      },
      settings: settings,
      size: size,
    );

    // R9: deleting all slot names lists what goes and offers to save the
    // show scenes again (DECISIONS 16).
    testApp(
      'slot clear $tag',
      (h) async {
        final stored = h.controller.scenes.store('Show A');
        await h.settle(const Duration(seconds: 3));
        await stored;
        h.demo.amp(DemoFleet.hosts[0]).presetNames[4] = 'DJ';
        await h.openAmpPage(DemoFleet.hosts[0]);
        await h.tap(find.byKey(AppKeys.deviceSelect(DemoFleet.hosts[0])));
        await h.settle(const Duration(seconds: 1));
        await h.tap(find.byKey(AppKeys.toolsSlots(DemoFleet.hosts[0])));
        await h.settle(const Duration(seconds: 1));
        await h.tap(find.byKey(AppKeys.slotClearAll));
        await h.settle(const Duration(milliseconds: 400));
        await expectLater(
          find.byType(Directionality).first,
          matchesGoldenFile('goldens/slot_clear_$tag.png'),
        );
      },
      settings: settings,
      size: size,
    );

    // R9: a .sd file that raises a limiter: named, red hold (DECISIONS 5).
    testApp(
      'preset import danger $tag',
      (h) async {
        final host = DemoFleet.hosts[0];
        final f = h.controller.fleet!.exportPresetFile(host, includeFir: false);
        await h.settle(const Duration(seconds: 2));
        final file = (await f)!;
        final state = Uint8List.fromList(file.state);
        final rms = DeviceParameter.limiter(ParameterKind.rmsThreshold, 0);
        rms.writeInto(state, (rms.decode(state) as double) + 15);
        await h.openAmpPage(host);
        await h.tap(find.byKey(AppKeys.deviceSelect(host)));
        await h.settle(const Duration(seconds: 1));
        (h.controller.showFiles as MemoryShowFileSource).nextPreset = PickedFile(
          'Laut.sd',
          PresetFile(state: state).encode(),
        );
        await h.tap(find.byKey(AppKeys.toolsImport(host)));
        await h.settle(const Duration(milliseconds: 400));
        await expectLater(
          find.byType(Directionality).first,
          matchesGoldenFile('goldens/preset_import_danger_$tag.png'),
        );
      },
      settings: settings,
      size: size,
    );

    // R9: standby asks with a 2 s hold and names the channels with signal.
    testApp(
      'standby $tag',
      (h) async {
        final host = DemoFleet.hosts[0];
        await h.openAmpPage(host);
        await h.tap(find.byKey(AppKeys.deviceSelect(host)));
        await h.settle(const Duration(seconds: 1));
        await h.tap(find.byKey(AppKeys.deviceStandby(host)));
        await h.settle(const Duration(milliseconds: 400));
        await expectLater(
          find.byType(Directionality).first,
          matchesGoldenFile('goldens/standby_$tag.png'),
        );
      },
      settings: settings,
      size: size,
    );

    // Design v4 R11b (mac_54, ipad_44): two connections found, iPad with
    // the keep-screen-on row.
    testApp(
      'settings $tag',
      (h) async {
        await h.tap(find.byKey(AppKeys.navSettings));
        await expectLater(
          find.byType(Directionality).first,
          matchesGoldenFile('goldens/settings_$tag.png'),
        );
      },
      settings: settings,
      size: size,
      hostSystem: () => FakeHostSystem(
        interfaces: const [
          HostInterface(
            id: 'en0',
            name: 'Ethernet',
            address: '192.168.1.10',
            prefix: 24,
            kind: HostInterfaceKind.ethernet,
          ),
          HostInterface(id: 'en1', address: '10.0.0.23', prefix: 24, kind: HostInterfaceKind.wifi),
        ],
        canKeepScreenOn: TestSizes.isIpad(size),
      ),
    );

    testApp(
      'about $tag',
      (h) async {
        await h.tap(find.byKey(AppKeys.navSettings));
        await h.tap(find.byKey(AppKeys.settingsAbout));
        await expectLater(
          find.byType(Directionality).first,
          matchesGoldenFile('goldens/about_$tag.png'),
        );
      },
      settings: settings,
      size: size,
    );
  }
}

/// Subs (−2 dB, band 8 low shelf) and Tops + Front fill (bands 3 and 8;
/// band 3 is in use on the tops: conflict).
Future<void> _demoGroups(AppHarness h) async {
  final groups = h.controller.groups;
  final a1 = DemoFleet.hosts[0];
  final a2 = DemoFleet.hosts[1];
  GroupChannel out(String host, int ch) => (host: host, io: ChannelIo.output, channel: ch);
  final subs = groups.create('Subs', [out(a1, 0), out(a1, 1)])!;
  final tops = groups.create('Tops', [out(a1, 2), out(a1, 3), out(a2, 0)])!;
  final pending = [
    groups.setVolume(subs.id, -2),
    groups.reserve(subs.id),
    groups.reserve(tops.id, [3, 8]),
  ];
  await h.settle(const Duration(seconds: 1));
  await Future.wait(pending);
  final more = [
    groups.setBand(
      subs.id,
      8,
      const FilterBand(type: 1, enabled: true, gainDb: 3, freqHz: 45, q: 0.7),
    ),
    groups.setBand(
      tops.id,
      3,
      const FilterBand(type: 0, enabled: true, gainDb: -2, freqHz: 2500, q: 1.4),
    ),
  ];
  await h.settle(const Duration(seconds: 1));
  await Future.wait(more);
}

/// Two shows with fixed dates for the start screen.
MemoryShowLibrary _library() {
  final lib = MemoryShowLibrary();
  // MemoryShowLibrary.save completes synchronously.
  lib.save(
    ShowEntry(
      id: 'show-1',
      name: 'Stadtfest 2027',
      modified: DateTime(2026, 12, 9, 21, 40),
      ampCount: 4,
      groupCount: 3,
      sceneCount: 2,
    ),
    ShowFile(name: 'Stadtfest 2027'),
  );
  lib.save(
    ShowEntry(
      id: 'show-2',
      name: 'Club Monitor',
      modified: DateTime(2026, 11, 28, 18, 5),
      ampCount: 2,
    ),
    ShowFile(name: 'Club Monitor'),
  );
  lib.save(
    ShowEntry(
      id: 'show-3',
      name: 'Probe Halle 3',
      modified: DateTime(2026, 11, 2, 10, 15),
      ampCount: 6,
      groupCount: 4,
    ),
    ShowFile(name: 'Probe Halle 3'),
  );
  // The file was moved or deleted outside the app: "Datei fehlt · Suchen …".
  lib.dropFile('show-3');
  return lib;
}

/// Stores [names] as scenes; between them the group levels change, so the
/// earlier scenes differ from now. The last one is the current state.
Future<void> _demoScenes(AppHarness h, List<String> names) async {
  final groups = h.controller.groups;
  for (final (i, name) in names.indexed) {
    if (i > 0 && groups.groups.isNotEmpty) {
      final g = groups.groups[i % groups.groups.length];
      final pending = groups.setVolume(g.id, -2.0 * i);
      await h.settle(const Duration(seconds: 1));
      await pending;
    }
    final stored = h.controller.scenes.store(name);
    await h.settle(const Duration(seconds: 2));
    await stored;
  }
  await h.settle(const Duration(seconds: 1));
}
