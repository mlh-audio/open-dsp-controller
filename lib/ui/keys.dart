import 'package:material_ui/material_ui.dart';

/// Stable widget keys (UI spec section 15). Tests, goldens and
/// integration_test find controls only through these, never through texts,
/// so they work in every language. New controls add their key here.
abstract final class AppKeys {
  static const navOverview = ValueKey('nav_overview');
  static const navGroups = ValueKey('nav_groups');
  static const navPresets = ValueKey('nav_presets');
  static const navSettings = ValueKey('nav_settings');

  static const fleetSummary = ValueKey('fleet_summary');
  static const modeLive = ValueKey('btn_mode_live');
  static const modeDemo = ValueKey('btn_mode_demo');
  static const demoBanner = ValueKey('demo_banner');
  static const uiLock = ValueKey('btn_ui_lock');
  static const uiUnlock = ValueKey('btn_ui_unlock');
  static const uiLockedBanner = ValueKey('ui_locked_banner');
  static const moreMenu = ValueKey('btn_more');
  static const menuAbout = ValueKey('menu_about');
  static const menuSettings = ValueKey('menu_settings');

  static const screenOverview = ValueKey('screen_overview');
  static const screenGroups = ValueKey('screen_groups');
  static const screenPresets = ValueKey('screen_presets');
  static const screenSettings = ValueKey('screen_settings');
  static const screenAbout = ValueKey('screen_about');

  static const manualIpField = ValueKey('field_manual_ip');
  static const addHost = ValueKey('btn_add_host');
  static const emptyTryDemo = ValueKey('btn_empty_try_demo');
  static const transportError = ValueKey('transport_error');
  static ValueKey<String> removeHost(String host) => ValueKey('btn_remove_host_$host');
  static ValueKey<String> device(String host) => ValueKey('device_$host');
  static ValueKey<String> health(String host) => ValueKey('health_$host');
  static ValueKey<String> channelStatus(String host, int ch) => ValueKey('status_${host}_$ch');
  static ValueKey<String> meter(String host, int ch) => ValueKey('meter_${host}_$ch');
  static ValueKey<String> scenario(String host) => ValueKey('scenario_$host');
  static ValueKey<String> scenarioItem(String host, String id) => ValueKey('scenario_${host}_$id');

  // Fleet overview (U2).
  static ValueKey<String> channelRow(String host, int ch) => ValueKey('row_${host}_$ch');
  static ValueKey<String> volume(String host, int ch) => ValueKey('vol_${host}_$ch');
  static ValueKey<String> mute(String host, int ch) => ValueKey('mute_${host}_$ch');
  static ValueKey<String> gainReduction(String host, int ch) => ValueKey('gr_${host}_$ch');
  static ValueKey<String> outputVoltage(String host, int ch) => ValueKey('vpk_${host}_$ch');
  static ValueKey<String> loadEstimate(String host, int ch) => ValueKey('ohm_${host}_$ch');
  static ValueKey<String> standby(String host) => ValueKey('btn_standby_$host');
  static ValueKey<String> retryHost(String host) => ValueKey('btn_retry_$host');
  static ValueKey<String> connecting(String host) => ValueKey('connecting_$host');
  static ValueKey<String> offlineSince(String host) => ValueKey('offline_since_$host');
  static ValueKey<String> deviceInfo(String host) => ValueKey('device_info_$host');
  static const standbyConfirm = ValueKey('btn_standby_confirm');
  static const standbyCancel = ValueKey('btn_standby_cancel');
  static const emptySearch = ValueKey('btn_empty_search');

  static ValueKey<String> openChannel(String host, int ch) => ValueKey('btn_open_ch_${host}_$ch');
  static ValueKey<String> openWorkspace(String host) => ValueKey('btn_open_ws_$host');

  // Channel workspace (U3). Channels are named `in<n>` / `out<n>`, n = 1..4.
  static const screenWorkspace = ValueKey('screen_workspace');
  static const workspaceBack = ValueKey('btn_ws_back');
  static const workspaceUnavailable = ValueKey('ws_unavailable');
  static const tabRouting = ValueKey('tab_routing');
  static const tabMatrix = ValueKey('tab_matrix');
  static const tabFilters = ValueKey('tab_filters');
  static const tabDynamics = ValueKey('tab_dynamics');
  static const importHint = ValueKey('ws_import_hint');
  static const readOnlyHint = ValueKey('ws_read_only_hint');
  static ValueKey<String> channelSelect(String host, String ch) => ValueKey('ws_sel_${host}_$ch');
  static ValueKey<String> channelName(String host, String ch) => ValueKey('ws_name_${host}_$ch');
  static ValueKey<String> channelVolume(String host, String ch) => ValueKey('ws_vol_${host}_$ch');
  static ValueKey<String> channelMute(String host, String ch) => ValueKey('ws_mute_${host}_$ch');
  static ValueKey<String> channelDelay(String host, String ch) => ValueKey('ws_delay_${host}_$ch');
  static ValueKey<String> polarity(String host, int ch) => ValueKey('ws_polarity_${host}_$ch');
  static ValueKey<String> source(String host, int ch) => ValueKey('ws_source_${host}_$ch');
  static ValueKey<String> sourceItem(String host, int ch, int code) =>
      ValueKey('ws_source_${host}_${ch}_$code');
  static ValueKey<String> priority(String host, int ch, int step) =>
      ValueKey('ws_prio_${host}_${ch}_$step');
  static ValueKey<String> priorityItem(String host, int ch, int step, int code) =>
      ValueKey('ws_prio_${host}_${ch}_${step}_$code');
  static ValueKey<String> priorityThreshold(String host, int ch) =>
      ValueKey('ws_prio_thr_${host}_$ch');
  static ValueKey<String> priorityFlow(String host, int ch) => ValueKey('ws_prio_flow_${host}_$ch');
  static ValueKey<String> gainMatchLevel(String host, int ch, int source) =>
      ValueKey('ws_gm_level_${host}_${ch}_$source');
  static ValueKey<String> gainMatchDelay(String host, int ch, int source) =>
      ValueKey('ws_gm_delay_${host}_${ch}_$source');
  static const nameField = ValueKey('field_channel_name');
  static const nameSave = ValueKey('btn_name_save');
  static const nameCancel = ValueKey('btn_name_cancel');

  // Matrix 4x4 (spec 15 naming: matrix_<amp>_<in>_<out>, 1-based).
  static const matrixPanel = ValueKey('matrix_panel');
  static ValueKey<String> matrixCell(String host, int input, int output) =>
      ValueKey('matrix_${host}_${input + 1}_${output + 1}');
  static const matrixGain = ValueKey('matrix_gain');
  static const matrixMute = ValueKey('matrix_mute');
  static const matrixStepDown = ValueKey('matrix_step_down');
  static const matrixStepUp = ValueKey('matrix_step_up');
  static const matrixClose = ValueKey('matrix_close');

  // Mute all (top bar).
  static const muteAll = ValueKey('btn_mute_all');
  static const unmuteAll = ValueKey('btn_unmute_all');
  static const muteAllResult = ValueKey('mute_all_result');

  // Discovery list.
  static const discoveryToggle = ValueKey('btn_discovery');
  static const discoveryPanel = ValueKey('discovery_panel');
  static const discoveryScan = ValueKey('btn_discovery_scan');
  static const discoveryClose = ValueKey('btn_discovery_close');
  static const discoveryEmptyHelp = ValueKey('discovery_empty_help');
  static ValueKey<String> discoveryEntry(String host) => ValueKey('disc_$host');
  static ValueKey<String> discoveryOpen(String host) => ValueKey('btn_disc_open_$host');
  static ValueKey<String> discoveryStatus(String host) => ValueKey('disc_status_$host');
  static ValueKey<String> discoveryNetwork(String host) => ValueKey('disc_net_$host');
  static ValueKey<String> discoveryIpProblem(String host) => ValueKey('disc_ip_problem_$host');
  static ValueKey<String> discoveryIpChanged(String host) => ValueKey('disc_ip_changed_$host');
  static ValueKey<String> discoveryMac(String host) => ValueKey('disc_mac_$host');

  static const eventLogToggle = ValueKey('event_log_toggle');
  static const eventLogPanel = ValueKey('event_log_panel');
  static const eventLogOnlyProblems = ValueKey('event_log_only_problems');
  static const eventLogClear = ValueKey('event_log_clear');

  static const settingsLanguage = ValueKey('settings_language');
  static ValueKey<String> settingsLanguageItem(String name) => ValueKey('settings_language_$name');
  static const settingsTheme = ValueKey('settings_theme');
  static ValueKey<String> settingsThemeItem(String name) => ValueKey('settings_theme_$name');
  static const settingsShowUnconfirmed = ValueKey('settings_show_unconfirmed');
  static const settingsOutputLevel = ValueKey('settings_output_level');
  static const settingsFirMute = ValueKey('settings_fir_mute');
  static const settingsLegacyConversion = ValueKey('settings_legacy_conversion');
  static const settingsKeepAwake = ValueKey('settings_keep_awake');
  static const settingsCopyLog = ValueKey('settings_copy_log');
  static const settingsAbout = ValueKey('settings_about');

  static const aboutVersion = ValueKey('about_version');
  static const aboutCopyright = ValueKey('about_copyright');
  static const aboutLicences = ValueKey('btn_about_licences');
}
