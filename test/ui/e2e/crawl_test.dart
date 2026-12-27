// Taps every control of every page in both window kinds, see crawler.dart.
@Tags(['pages'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:open_dsp_controller/app/settings.dart';
import 'package:open_dsp_controller/ui/keys.dart';

import '../support/app_fonts.dart';
import '../support/app_harness.dart';
import 'channel_pages.dart';
import 'crawler.dart';
import 'show_pages.dart';
import 'stage.dart';

const newer = '192.0.2.14';

/// Leaves the show or the demo, or deletes the group under test.
final _leaves = RegExp(
  '^(btn_mode|btn_group_delete_confirm|menu_(close_show|connect|work_offline|open_show_file))',
);

/// On every page the same: tapped once, from the overview.
final _frame = RegExp(
  '^(nav_|sidebar_|btn_(more|discovery|ui_lock|problem_counter|sidebar)|event_log|ws_sel|block_)',
);

void main() {
  // Layout errors count only with the real text widths.
  setUpAll(loadAppFonts);

  for (final (window, size) in [('Mac', TestSizes.desktop), ('iPad', TestSizes.ipad)]) {
    void crawl(String name, Future<void> Function(Stage s, Crawler c) body) => testApp(
      'tap everything: $name, $window',
      (h) async {
        final s = Stage.demo(h);
        final c = Crawler(s, skip: [_leaves, if (name != 'overview') _frame]);
        await body(s, c);
        // ignore: avoid_print
        print('CRAWL $name $window ${c.tapped.length} taps, ${c.tapped.toSet().length} controls');
        expect(c.failures, isEmpty);
      },
      size: size,
      settings: const AppSettings(language: AppLanguage.english, showUnconfirmedFunctions: true),
    );

    crawl('overview', (s, c) => c.page('overview', () => s.tap(AppKeys.navOverview)));
    crawl('groups, live, scenes', (s, c) async {
      final id = await makeGroup(s, 'Front', [('192.0.2.11', 0), (newer, 1)]);
      await c.page('group', () => s.tap(AppKeys.sidebarGroup(id)));
      await c.page('groups', () => s.tap(AppKeys.navGroups));
      await c.page('live', () => s.tap(AppKeys.navLivePage));
      await c.page('scenes', () => s.tap(AppKeys.navScenes));
    });
    crawl('settings', (s, c) => c.page('settings', () => s.tap(AppKeys.navSettings)));
    crawl('amp page', (s, c) => c.page('amp', () => s.openDevicePage(newer)));
    crawl('matrix', (s, c) async {
      await s.openChannel(newer, output(0), 'noisegate');
      await c.page('matrix', () async {
        if (find.byKey(AppKeys.matrixSelect(newer)).evaluate().isEmpty) {
          await s.openChannel(newer, output(0), 'noisegate');
        }
        await s.tap(AppKeys.matrixSelect(newer));
      });
    });
    for (final block in ['source', 'hplp', 'peq']) {
      crawl('input $block', (s, c) => c.page(block, () => s.openChannel(newer, input(1), block)));
    }
    for (final block in ['noisegate', 'hplp', 'peq', 'dynamiceq', 'fir', 'limiter', 'output']) {
      crawl('output $block', (s, c) => c.page(block, () => s.openChannel(newer, output(2), block)));
    }
  }
}
