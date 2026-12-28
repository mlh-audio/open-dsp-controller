import 'package:material_ui/material_ui.dart';

/// Stable widget keys (UI spec section 15). Tests, goldens and
/// integration_test find controls only through these, never through texts,
/// so they work in every language. New controls add their key here.
abstract final class AppKeys {
  // Sidebar (design addendum 3).
  static const navLivePage = ValueKey('nav_live_page');
  static const navOverview = ValueKey('nav_overview');
  static const navScenes = ValueKey('nav_scenes');
  static const navGroups = ValueKey('nav_groups');
  static const navSettings = ValueKey('nav_settings');
  static const sidebarToggle = ValueKey('btn_sidebar');
  static ValueKey<String> sidebarAmp(String host) => ValueKey('sidebar_amp_$host');

  // Show (addendum decision 3, start screen 4.1, renaming 4.2, hint 3).
  static const screenStart = ValueKey('screen_start');
  static const startNewShow = ValueKey('btn_start_new_show');
  static const startDemo = ValueKey('btn_start_demo');
  static const startNoShows = ValueKey('start_no_shows');
  static ValueKey<String> recentShow(String id) => ValueKey('recent_show_$id');
  static ValueKey<String> recentShowDelete(String id) => ValueKey('btn_recent_show_delete_$id');
  static ValueKey<String> recentShowMenu(String id) => ValueKey('btn_recent_show_menu_$id');
  static ValueKey<String> recentShowOpen(String id) => ValueKey('btn_recent_show_open_$id');
  static ValueKey<String> recentShowRename(String id) => ValueKey('btn_recent_show_rename_$id');
  static ValueKey<String> recentShowDuplicate(String id) =>
      ValueKey('btn_recent_show_duplicate_$id');
  static ValueKey<String> recentShowReveal(String id) => ValueKey('btn_recent_show_reveal_$id');
  static ValueKey<String> recentShowFind(String id) => ValueKey('btn_recent_show_find_$id');
  static const startHint = ValueKey('start_hint');
  static const startSettings = ValueKey('btn_start_settings');
  static const startAbout = ValueKey('btn_start_about');
  static const startDropZone = ValueKey('start_drop_zone');
  static const newShowName = ValueKey('field_new_show_name');
  static const newShowGroups = ValueKey('seg_new_show_groups');
  static const newShowGroupsNone = ValueKey('seg_new_show_groups_none');
  static const newShowGroupsTopSub = ValueKey('seg_new_show_groups_top_sub');
  static const newShowGroupsMonitor = ValueKey('seg_new_show_groups_monitor');
  static const newShowCreate = ValueKey('btn_new_show_create');
  static const renameShowField = ValueKey('field_rename_show');
  static const renameShowConfirm = ValueKey('btn_rename_show_confirm');
  static const emptyAddIp = ValueKey('btn_empty_add_ip');
  static const emptyLive = ValueKey('empty_live');
  static const addIpField = ValueKey('field_add_ip');
  static const addIpConfirm = ValueKey('btn_add_ip_confirm');
  static const addIpCheck = ValueKey('btn_add_ip_check');
  static const addIpAnyway = ValueKey('btn_add_ip_anyway');
  static const addIpAnswer = ValueKey('add_ip_answer');
  static const addIpNoAnswer = ValueKey('add_ip_no_answer');
  static const recentShowDeleteConfirm = ValueKey('btn_recent_show_delete_confirm');
  static const showName = ValueKey('show_name');
  static const showNameField = ValueKey('show_name_field');
  static const showSaveState = ValueKey('show_save_state');
  static const menuCloseShow = ValueKey('menu_close_show');
  static ValueKey<String> ampName(String host) => ValueKey('amp_name_$host');
  static ValueKey<String> ampNameField(String host) => ValueKey('amp_name_field_$host');
  static ValueKey<String> ampLocation(String host) => ValueKey('amp_location_$host');
  static ValueKey<String> ampLocationField(String host) => ValueKey('amp_location_field_$host');
  static ValueKey<String> channelNameField(String host, int ch) =>
      ValueKey('channel_name_field_${host}_$ch');
  static const nextStepHint = ValueKey('next_step_hint');
  static const nextStepAction = ValueKey('btn_next_step_action');
  static const nextStepDismiss = ValueKey('btn_next_step_dismiss');

  // Top bar.
  static const topBarTitle = ValueKey('top_bar_title');
  static const inspectorToggle = ValueKey('btn_inspector');
  static const undo = ValueKey('btn_undo');
  static const redo = ValueKey('btn_redo');
  static const undoDangerDialog = ValueKey('dialog_undo_danger');
  static const undoResult = ValueKey('undo_result');
  static const undoConflictCancel = ValueKey('btn_undo_conflict_cancel');
  static const undoConflictOverwrite = ValueKey('btn_undo_conflict_overwrite');

  // Inspector.
  static const inspector = ValueKey('inspector');
  static const inspectorEmpty = ValueKey('inspector_empty');
  static const inspectorDone = ValueKey('inspector_done');
  static const inspectorSlideIn = ValueKey('inspector_slide_in');
  static ValueKey<String> inspectorBlock(String block) => ValueKey('insp_block_$block');
  static ValueKey<String> inspectorTelemetry(String host, int ch) =>
      ValueKey('insp_tel_${host}_$ch');

  static const modeLive = ValueKey('btn_mode_live');
  static const modeDemo = ValueKey('btn_mode_demo');
  static const demoBanner = ValueKey('demo_banner');
  static const uiLock = ValueKey('btn_ui_lock');
  static const uiUnlock = ValueKey('btn_ui_unlock');
  static const uiLockedBanner = ValueKey('ui_locked_banner');
  static const lockedHint = ValueKey('locked_hint');
  static ValueKey<String> lockLevel(String level) => ValueKey('menu_lock_$level');
  static const muteAllBar = ValueKey('mute_all_bar');
  static const muteAllRetry = ValueKey('btn_mute_all_retry');
  static const muteAllDialog = ValueKey('dlg_mute_all');
  static const muteAllDialogHold = ValueKey('btn_mute_all_dialog_hold');
  static const holdPopover = ValueKey('hold_popover');
  static const moreMenu = ValueKey('btn_more');
  static const menuAbout = ValueKey('menu_about');
  static const menuSettings = ValueKey('menu_settings');

  static const screenOverview = ValueKey('screen_overview');
  static const screenLivePage = ValueKey('screen_live_page');
  static const screenScenes = ValueKey('screen_scenes');
  static const screenGroups = ValueKey('screen_groups');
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
  static ValueKey<String> standby(String host) => ValueKey('btn_standby_$host');
  static ValueKey<String> retryHost(String host) => ValueKey('btn_retry_$host');
  static ValueKey<String> connecting(String host) => ValueKey('connecting_$host');
  static ValueKey<String> offlineSince(String host) => ValueKey('offline_since_$host');
  static ValueKey<String> deviceInfo(String host) => ValueKey('device_info_$host');
  static const standbyConfirm = ValueKey('btn_standby_confirm');
  static ValueKey<String> ampMenu(String host) => ValueKey('btn_amp_menu_$host');
  static ValueKey<String> ampMenuRename(String host) => ValueKey('amp_menu_rename_$host');
  static ValueKey<String> ampMenuLocation(String host) => ValueKey('amp_menu_location_$host');
  static ValueKey<String> ampMenuIdentify(String host) => ValueKey('amp_menu_identify_$host');
  static ValueKey<String> ampMenuStandby(String host) => ValueKey('amp_menu_standby_$host');
  static const renameAmpField = ValueKey('field_rename_amp');
  static const renameAmpConfirm = ValueKey('btn_rename_amp_confirm');
  static const locationField = ValueKey('field_location');
  static const locationConfirm = ValueKey('btn_location_confirm');
  static const removeHostConfirm = ValueKey('btn_remove_host_confirm');
  static const removeHostDialog = ValueKey('dlg_remove_host');
  static const overviewHeader = ValueKey('overview_header');
  static const overviewFindAmps = ValueKey('btn_overview_find_amps');
  static const overviewAddIp = ValueKey('btn_overview_add_ip');
  static ValueKey<String> clipBox(String host, int ch) => ValueKey('clip_${host}_$ch');
  static ValueKey<String> loadEstimate(String host, int ch) => ValueKey('load_${host}_$ch');
  static const standbyCancel = ValueKey('btn_standby_cancel');
  static const emptySearch = ValueKey('btn_empty_search');

  static ValueKey<String> openChannel(String host, int ch) => ValueKey('btn_open_ch_${host}_$ch');
  static ValueKey<String> openWorkspace(String host) => ValueKey('btn_open_ws_$host');

  // Channel workspace (U3). Channels are named `in<n>` / `out<n>`, n = 1..4.
  static const screenWorkspace = ValueKey('screen_workspace');
  static const workspaceBack = ValueKey('btn_ws_back');
  static const workspaceUnavailable = ValueKey('ws_unavailable');

  /// Block chain (addendum 4.3); ids: source, matrix, hplp, peq,
  /// fir, limiter, output.
  static ValueKey<String> block(String id) => ValueKey('block_$id');
  static ValueKey<String> blockDetail(String id) => ValueKey('block_detail_$id');
  static ValueKey<String> channelSelect(String host, String ch) => ValueKey('ws_sel_${host}_$ch');
  static ValueKey<String> channelName(String host, String ch) => ValueKey('ws_name_${host}_$ch');
  static ValueKey<String> channelVolume(String host, String ch) => ValueKey('ws_vol_${host}_$ch');
  static ValueKey<String> channelMute(String host, String ch) => ValueKey('ws_mute_${host}_$ch');
  static ValueKey<String> channelDelay(String host, String ch) => ValueKey('ws_delay_${host}_$ch');
  static ValueKey<String> channelDelayMetres(String host, String ch) =>
      ValueKey('ws_delay_m_${host}_$ch');
  static ValueKey<String> channelFader(String host, String ch) => ValueKey('ws_fader_${host}_$ch');
  static ValueKey<String> polarity(String host, int ch) => ValueKey('ws_polarity_${host}_$ch');
  static ValueKey<String> source(String host, int ch) => ValueKey('ws_source_${host}_$ch');
  static ValueKey<String> sourceItem(String host, int ch, int code) =>
      ValueKey('ws_source_${host}_${ch}_$code');
  static ValueKey<String> priority(String host, int ch, int step) =>
      ValueKey('ws_prio_${host}_${ch}_$step');
  static ValueKey<String> priorityItem(String host, int ch, int step, int code) =>
      ValueKey('ws_prio_${host}_${ch}_${step}_$code');
  static ValueKey<String> priorityBackup(String host, int input) =>
      ValueKey('priority_backup_${host}_$input');
  static ValueKey<String> priorityThreshold(String host, int ch) =>
      ValueKey('ws_prio_thr_${host}_$ch');
  static ValueKey<String> priorityFlow(String host, int ch) => ValueKey('ws_prio_flow_${host}_$ch');
  static ValueKey<String> routingPanel(String host, int ch) => ValueKey('ws_routing_${host}_$ch');
  static ValueKey<String> analogJack(String host, int ch) => ValueKey('ws_jack_${host}_$ch');
  static ValueKey<String> analogJackItem(String host, int ch, int code) =>
      ValueKey('ws_jack_${host}_${ch}_$code');
  static ValueKey<String> gainMatchLevel(String host, int ch, int source) =>
      ValueKey('ws_gm_level_${host}_${ch}_$source');
  static ValueKey<String> gainMatchDelay(String host, int ch, int source) =>
      ValueKey('ws_gm_delay_${host}_${ch}_$source');
  static const nameField = ValueKey('field_channel_name');
  static const nameSave = ValueKey('btn_name_save');
  static const nameCancel = ValueKey('btn_name_cancel');

  // EQ editor (U4). Slots 0..9 (0 = HP, 1..8 = PEQ 1..8, 9 = LP).
  static const eqEditor = ValueKey('eq_editor');
  static const eqGraph = ValueKey('eq_graph');
  static const eqPhaseGraph = ValueKey('eq_phase_graph');
  static const eqViewPhase = ValueKey('btn_eq_view_phase');
  static const eqViewGroupDelay = ValueKey('btn_eq_view_gd');
  static const eqView = ValueKey('eq_view');
  static const eqViewResponse = ValueKey('btn_eq_view_response');
  static const eqPathCaption = ValueKey('eq_path_caption');
  static const eqXoPresetLocked = ValueKey('eq_xo_preset_locked');
  static ValueKey<String> eqPassRow(int slot) => ValueKey('eq_pass_row_$slot');
  static const eqBypass = ValueKey('btn_eq_bypass');
  static const eqRange = ValueKey('btn_eq_range');
  static ValueKey<String> eqRangeItem(int db) => ValueKey('eq_range_$db');
  static const eqZoomReset = ValueKey('btn_eq_zoom_reset');
  static const eqCursor = ValueKey('eq_cursor');
  static const eqComputed = ValueKey('eq_computed');
  static const eqHpOffDialog = ValueKey('eq_hp_off_dialog');
  static const eqBypassDialog = ValueKey('eq_bypass_dialog');
  static const eqDangerHold = ValueKey('eq_danger_hold');
  static const eqDangerCancel = ValueKey('eq_danger_cancel');
  static const eqBypassBanner = ValueKey('eq_bypass_banner');
  static const eqBypassReenable = ValueKey('eq_bypass_reenable');
  static const eqMore = ValueKey('eq_more');
  static const eqPeqTable = ValueKey('eq_peq_table');
  static ValueKey<String> eqPassCard(int slot) => ValueKey('eq_pass_card_$slot');
  static ValueKey<String> eqPassFreq(int slot) => ValueKey('eq_pass_freq_$slot');
  static ValueKey<String> eqPassFamily(int slot) => ValueKey('eq_pass_family_$slot');
  static ValueKey<String> eqPassFamilyItem(int slot, String family) =>
      ValueKey('eq_pass_family_${slot}_$family');
  static ValueKey<String> eqPassSlope(int slot) => ValueKey('eq_pass_slope_$slot');
  static ValueKey<String> eqPassSlopeItem(int slot, int db) =>
      ValueKey('eq_pass_slope_${slot}_$db');
  static ValueKey<String> eqRowType(int slot) => ValueKey('eq_row_type_$slot');
  static ValueKey<String> eqRowTypeItem(int slot, int code) =>
      ValueKey('eq_row_type_${slot}_$code');
  static ValueKey<String> eqRowFreq(int slot) => ValueKey('eq_row_freq_$slot');
  static ValueKey<String> eqRowGain(int slot) => ValueKey('eq_row_gain_$slot');
  static ValueKey<String> eqRowQ(int slot) => ValueKey('eq_row_q_$slot');
  static ValueKey<String> eqBand(int slot) => ValueKey('eq_band_$slot');
  static ValueKey<String> eqBandSwitch(int slot) => ValueKey('eq_band_switch_$slot');
  static const eqBandDetail = ValueKey('eq_band_detail');
  static const eqType = ValueKey('eq_type');
  static ValueKey<String> eqTypeItem(int code) => ValueKey('eq_type_$code');
  static const eqFreq = ValueKey('eq_freq');
  static const eqGain = ValueKey('eq_gain');
  static const eqQ = ValueKey('eq_q');
  static const eqDeviation = ValueKey('eq_deviation');
  static const eqRetry = ValueKey('btn_eq_retry');
  static const eqAccept = ValueKey('btn_eq_accept');
  static const eqAb = ValueKey('btn_eq_ab');
  static const eqAbSwitch = ValueKey('btn_eq_ab_switch');
  static const eqAbKeep = ValueKey('btn_eq_ab_keep');
  static const eqAbHint = ValueKey('eq_ab_hint');
  static const eqCopy = ValueKey('btn_eq_copy');
  static const eqPaste = ValueKey('btn_eq_paste');
  static const eqLarge = ValueKey('btn_eq_large');
  static const eqDivider = ValueKey('eq_divider');
  static const eqPhaseOverlay = ValueKey('btn_eq_phase_overlay');
  static const eqPhaseOverlayItem = ValueKey('menu_eq_phase_overlay');
  static const eqAsFir = ValueKey('btn_eq_as_fir');
  static const eqAsFirDialog = ValueKey('eq_as_fir_dialog');
  static const eqAsFirPhase = ValueKey('eq_as_fir_phase');
  static const eqAsFirLinear = ValueKey('eq_as_fir_linear');
  static const eqAsFirLikeEq = ValueKey('eq_as_fir_like_eq');
  static ValueKey<String> eqAsFirBand(int slot) => ValueKey('eq_as_fir_band_$slot');
  static const eqAsFirGraph = ValueKey('eq_as_fir_graph');
  static const eqAsFirDeviation = ValueKey('eq_as_fir_deviation');
  static const eqAsFirBandsOff = ValueKey('eq_as_fir_bands_off');
  static const eqAsFirDelayOthers = ValueKey('eq_as_fir_delay_others');
  static const eqAsFirMute = ValueKey('eq_as_fir_mute');
  static const eqAsFirSave = ValueKey('btn_eq_as_fir_save');
  static const eqAsFirCancel = ValueKey('btn_eq_as_fir_cancel');
  static const eqAsFirHold = ValueKey('btn_eq_as_fir_hold');
  static const eqAsFirConfirm = ValueKey('btn_eq_as_fir_confirm');
  static const eqAsFirResult = ValueKey('eq_as_fir_result');
  static const xoPhase = ValueKey('btn_xo_phase');
  static const xoMore = ValueKey('btn_xo_more');
  static const xoPhaseDialog = ValueKey('xo_phase_dialog');
  static const xoPhaseLatency = ValueKey('xo_phase_latency');
  static const xoPhaseOthers = ValueKey('xo_phase_others');
  static const xoPhaseShort = ValueKey('xo_phase_short');
  static const xoPhaseLong = ValueKey('xo_phase_long');
  static ValueKey<String> xoPhaseWay(String host, int ch) => ValueKey('xo_phase_way_${host}_$ch');
  static ValueKey<String> xoPhaseFilter(String host, int ch, int slot) =>
      ValueKey('xo_phase_filter_${host}_${ch}_$slot');
  static const xoPhaseGraph = ValueKey('xo_phase_graph');
  static const xoPhaseTiming = ValueKey('xo_phase_timing');
  static const xoPhaseMute = ValueKey('xo_phase_mute');
  static const xoPhaseCancel = ValueKey('btn_xo_phase_cancel');
  static const xoPhaseConfirm = ValueKey('btn_xo_phase_confirm');
  static const xoPhaseResult = ValueKey('xo_phase_result');
  static const firSaveFile = ValueKey('btn_fir_save_file');
  static const firSaveResult = ValueKey('fir_save_result');
  static const eqReset = ValueKey('btn_eq_reset');
  static const eqFileOpen = ValueKey('btn_eq_file_open');
  static const eqFileSave = ValueKey('btn_eq_file_save');
  static const eqFileResult = ValueKey('eq_file_result');
  static const eqPasteHpLp = ValueKey('eq_paste_hplp');
  static const eqPasteConfirm = ValueKey('btn_eq_paste_confirm');
  static const eqPasteCancel = ValueKey('btn_eq_paste_cancel');
  // Power class and bridge (tools package).
  static ValueKey<String> classSection(String host) => ValueKey('class_section_$host');
  static ValueKey<String> classRated(String host) => ValueKey('btn_class_rated_$host');
  static const classRatedField = ValueKey('class_rated_field');
  static const classRatedSave = ValueKey('btn_class_rated_save');
  static ValueKey<String> classMismatch(String host) => ValueKey('class_mismatch_$host');
  static ValueKey<String> bridgeState(String host, int pair) => ValueKey('bridge_${host}_$pair');
  static ValueKey<String> limiterClassMax(String host, int ch) =>
      ValueKey('limiter_class_max_${host}_$ch');
  static ValueKey<String> limiterRealEstimate(String host, int ch) =>
      ValueKey('limiter_real_${host}_$ch');
  static ValueKey<String> limiterBridged(String host, int ch) =>
      ValueKey('limiter_bridged_${host}_$ch');
  // Channel copy/paste and EQ compare (tools package).
  static const showVersionsDialog = ValueKey('dialog_show_versions');
  static ValueKey<String> showVersion(String key) => ValueKey('show_version_$key');
  static const showVersionOpen = ValueKey('btn_show_version_open');
  static ValueKey<String> recentShowVersions(String id) => ValueKey('recent_show_versions_$id');
  static const settingsShowsExport = ValueKey('btn_settings_shows_export');
  static const settingsShowsImport = ValueKey('btn_settings_shows_import');
  static const settingsShowsResult = ValueKey('snack_settings_shows');
  static const menuBar = ValueKey('menu_bar');
  static ValueKey<String> menuBarItem(String id) => ValueKey('menu_bar_$id');
  static const restoreMutesDialog = ValueKey('dialog_restore_mutes');
  static const restoreMutesHold = ValueKey('btn_restore_mutes_hold');
  static const channelCopy = ValueKey('btn_channel_copy');
  static const channelPaste = ValueKey('btn_channel_paste');
  static const channelPasteDialog = ValueKey('channel_paste_dialog');
  static ValueKey<String> channelPasteSection(String section) =>
      ValueKey('channel_paste_section_$section');
  static ValueKey<String> channelPasteTarget(String host, String channel) =>
      ValueKey('channel_paste_target_${host}_$channel');
  static const channelPastePreview = ValueKey('channel_paste_preview');
  static const channelPasteConfirm = ValueKey('btn_channel_paste_confirm');
  static const channelPasteCancel = ValueKey('btn_channel_paste_cancel');
  static const eqCompare = ValueKey('btn_eq_compare');
  static const eqCompareNone = ValueKey('eq_compare_none');
  static ValueKey<String> eqCompareItem(String host, String channel) =>
      ValueKey('eq_compare_${host}_$channel');
  static const eqCompareSum = ValueKey('btn_eq_compare_sum');
  static const eqCompareLegend = ValueKey('eq_compare_legend');
  static const eqPresetLocked = ValueKey('eq_preset_locked');
  static const firPresetLocked = ValueKey('fir_preset_locked');
  static ValueKey<String> outputOfflineHint(String host, int ch) =>
      ValueKey('outputOfflineHint-$host-$ch');
  static ValueKey<String> limiterOfflineHint(String host, int ch) =>
      ValueKey('limiterOfflineHint-$host-$ch');
  static ValueKey<String> fieldPrepared(String host, int ch, String field) =>
      ValueKey('fieldPrepared-$host-$ch-$field');
  static ValueKey<String> limiterPresetLocked(String host, int ch) =>
      ValueKey('limiter_preset_locked_${host}_$ch');

  // Speaker presets (tools package).
  static const presetBar = ValueKey('preset_bar');
  static const presetName = ValueKey('preset_name');
  static const presetState = ValueKey('preset_state');
  static const presetDiff = ValueKey('preset_diff');
  static const presetReapply = ValueKey('preset_reapply');
  static const presetLoad = ValueKey('preset_load');
  static const presetSave = ValueKey('preset_save');
  static const presetLockToggle = ValueKey('preset_lock_toggle');
  static const presetDetach = ValueKey('preset_detach');
  static const presetLibraryDialog = ValueKey('preset_library_dialog');
  static ValueKey<String> presetItem(String id) => ValueKey('preset_item_$id');
  static ValueKey<String> presetDelete(String id) => ValueKey('preset_delete_$id');
  static const presetDeleteConfirm = ValueKey('preset_delete_confirm');
  static const presetMuteFir = ValueKey('preset_mute_fir');
  static const presetApply = ValueKey('preset_apply');
  static const presetSaveDialog = ValueKey('preset_save_dialog');
  static const presetSaveName = ValueKey('preset_save_name');
  static const presetSaveWithPeq = ValueKey('preset_save_with_peq');
  static const presetSaveWithLevel = ValueKey('preset_save_with_level');
  static const presetSaveWithDelay = ValueKey('preset_save_with_delay');
  static const presetSaveWithPolarity = ValueKey('preset_save_with_polarity');
  static const presetLevelRises = ValueKey('preset_level_rises');
  static const presetSaveWithFir = ValueKey('preset_save_with_fir');
  static const presetSaveConfirm = ValueKey('preset_save_confirm');
  static const eqValuesDialog = ValueKey('eq_values_dialog');
  static const eqValuesFreq = ValueKey('eq_values_freq');
  static const eqValuesGain = ValueKey('eq_values_gain');
  static const eqValuesQ = ValueKey('eq_values_q');
  static const eqValuesSave = ValueKey('btn_eq_values_save');

  /// FIR panel (outputs, U4 part 2, spec 5.4).
  static const firPanel = ValueKey('fir_panel');
  static const firMore = ValueKey('btn_fir_more');
  static const firView = ValueKey('fir_view');
  static const firViewResponse = ValueKey('fir_view_response');
  static const firViewPhase = ValueKey('fir_view_phase');
  static const firViewDelay = ValueKey('fir_view_delay');
  static const firOffDialog = ValueKey('fir_off_dialog');
  static const firDialogBoost = ValueKey('fir_dialog_boost');
  static const firBoostHold = ValueKey('btn_fir_boost_hold');
  static const firName = ValueKey('fir_name');
  static const firInfo = ValueKey('fir_info');
  static const firCurve = ValueKey('fir_curve');
  static const firBypass = ValueKey('btn_fir_bypass');
  static const firBypassHint = ValueKey('fir_bypass_hint');
  static const firLoad = ValueKey('btn_fir_load');
  static const firRemove = ValueKey('btn_fir_remove');
  static const firReadBack = ValueKey('btn_fir_read_back');
  static const firRestore = ValueKey('btn_fir_restore');
  static const firProgress = ValueKey('fir_progress');
  static const firResult = ValueKey('fir_result');
  static const firResend = ValueKey('btn_fir_resend');
  static const firFileError = ValueKey('fir_file_error');
  static const firDialog = ValueKey('fir_dialog');
  static const firDialogName = ValueKey('fir_dialog_name');
  static const firDialogMute = ValueKey('fir_dialog_mute');
  static const firDialogValues = ValueKey('fir_dialog_values');
  static const firConfirm = ValueKey('btn_fir_confirm');
  static const firCancel = ValueKey('btn_fir_cancel');
  static const inspectorResponse = ValueKey('insp_response');

  // Matrix 4x4 (spec 15 naming: matrix_<amp>_<in>_<out>, 1-based).
  static const matrixPanel = ValueKey('matrix_panel');
  static ValueKey<String> matrixCell(String host, int input, int output) =>
      ValueKey('matrix_${host}_${input + 1}_${output + 1}');
  static const matrixGain = ValueKey('matrix_gain');
  static const matrixFader = ValueKey('matrix_fader');
  static const matrixRouteSwitch = ValueKey('matrix_route');
  static const matrixDetail = ValueKey('matrix_detail');
  static const matrixDetailTitle = ValueKey('matrix_detail_title');
  static const matrixTotal = ValueKey('matrix_total');
  static const matrixMarked = ValueKey('matrix_marked');
  static const matrixOpenInput = ValueKey('matrix_open_input');
  static const matrixOpenOutput = ValueKey('matrix_open_output');
  static ValueKey<String> matrixSelect(String host) => ValueKey('ws_matrix_$host');

  // Matrix junction block in the chain and its menu (DECISIONS 3d).
  static const matrixMenuOpen = ValueKey('matrix_menu_open');
  static ValueKey<String> matrixMenuChannel(String ch) => ValueKey('matrix_menu_$ch');

  // Channel bar of the amp page (design v4).
  static const chainStrip = ValueKey('chain_strip');
  static ValueKey<String> channelBar(String host, String ch) => ValueKey('ws_bar_${host}_$ch');
  static ValueKey<String> channelBarLive(String host, int ch) =>
      ValueKey('ws_bar_live_${host}_$ch');
  static ValueKey<String> channelBarLimiting(String host, int ch) =>
      ValueKey('ws_bar_limiting_${host}_$ch');
  static ValueKey<String> inputMeter(String host, int ch) => ValueKey('ws_in_meter_${host}_$ch');

  // Dynamics, output and device (U5).
  static ValueKey<String> limiterRmsActive(String host, int ch) =>
      ValueKey('lim_rms_on_${host}_$ch');
  static ValueKey<String> limiterRmsThreshold(String host, int ch) =>
      ValueKey('lim_rms_thr_${host}_$ch');
  static ValueKey<String> limiterRmsAuto(String host, int ch) =>
      ValueKey('lim_rms_auto_${host}_$ch');
  static ValueKey<String> limiterRmsAttack(String host, int ch) =>
      ValueKey('lim_rms_atk_${host}_$ch');
  static ValueKey<String> limiterRmsRelease(String host, int ch) =>
      ValueKey('lim_rms_rel_${host}_$ch');
  static ValueKey<String> limiterAutoNote(String host, int ch) =>
      ValueKey('lim_auto_note_${host}_$ch');
  static ValueKey<String> limiterPeakActive(String host, int ch) =>
      ValueKey('lim_pk_on_${host}_$ch');
  static ValueKey<String> limiterPeakThreshold(String host, int ch) =>
      ValueKey('lim_pk_thr_${host}_$ch');
  static ValueKey<String> limiterPeakHold(String host, int ch) =>
      ValueKey('lim_pk_hold_${host}_$ch');
  static ValueKey<String> limiterPeakDecay(String host, int ch) =>
      ValueKey('lim_pk_decay_${host}_$ch');
  static ValueKey<String> limiterGr(String host, int ch) => ValueKey('lim_gr_${host}_$ch');

  // Limiter page (design v4, R8b).
  static ValueKey<String> limiterRmsSlider(String host, int ch) =>
      ValueKey('lim_rms_slider_${host}_$ch');
  static ValueKey<String> limiterPeakSlider(String host, int ch) =>
      ValueKey('lim_pk_slider_${host}_$ch');
  static ValueKey<String> limiterRmsPower(String host, int ch) =>
      ValueKey('lim_rms_power_${host}_$ch');
  static ValueKey<String> limiterResend(String host, int ch, String kind) =>
      ValueKey('btn_lim_resend_${kind}_${host}_$ch');
  static ValueKey<String> outputMeasured(String host, int ch) =>
      ValueKey('out_measured_${host}_$ch');
  static ValueKey<String> outputCondition(String host, int ch) =>
      ValueKey('out_condition_${host}_$ch');
  static const limiterOffDialog = ValueKey('dlg_limiter_off');
  static const limiterRaiseDialog = ValueKey('dlg_limiter_raise');
  static ValueKey<String> limiterCalcPower(String host, int ch) =>
      ValueKey('lim_calc_power_${host}_$ch');
  static ValueKey<String> limiterCalcRating(String rating) => ValueKey('lim_calc_rating_$rating');
  static ValueKey<String> limiterCalcOhms(int ohms) => ValueKey('lim_calc_ohms_$ohms');
  static ValueKey<String> limiterCalcResult(String host, int ch) =>
      ValueKey('lim_calc_result_${host}_$ch');
  static ValueKey<String> limiterCalcApply(String host, int ch) =>
      ValueKey('btn_lim_calc_apply_${host}_$ch');
  static ValueKey<String> limiterCalcAboveMax(String host, int ch) =>
      ValueKey('lim_calc_above_${host}_$ch');
  static ValueKey<String> peakUnverified(String host, int ch) =>
      ValueKey('pk_unverified_${host}_$ch');
  static ValueKey<String> peakWriteAgain(String host, int ch) =>
      ValueKey('btn_pk_again_${host}_$ch');
  static ValueKey<String> peakMeasured(String host, int ch) =>
      ValueKey('btn_pk_measured_${host}_$ch');
  static ValueKey<String> inspectorLimiting(String host, int ch) =>
      ValueKey('insp_limiting_${host}_$ch');
  static ValueKey<String> noiseGate(String host, int ch) => ValueKey('gate_${host}_$ch');
  static ValueKey<String> noiseGateThreshold(String host, int ch) =>
      ValueKey('gate_thr_${host}_$ch');
  static ValueKey<String> noiseGateSlider(String host, int ch) =>
      ValueKey('gate_thr_slider_${host}_$ch');
  static ValueKey<String> noiseGateFixed(String host, int ch) => ValueKey('gate_fixed_${host}_$ch');
  static ValueKey<String> gateSubHint(String host, int ch) => ValueKey('gate_sub_${host}_$ch');
  static ValueKey<String> gateTurnOff(String host, int ch) => ValueKey('btn_gate_off_${host}_$ch');
  static ValueKey<String> outputMode(String host, int ch) => ValueKey('out_mode_${host}_$ch');
  static ValueKey<String> outputModeItem(String host, int ch, int code) =>
      ValueKey('out_mode_${host}_${ch}_$code');
  static ValueKey<String> outputModeResult(String host, int ch) =>
      ValueKey('out_mode_result_${host}_$ch');
  static ValueKey<String> outputLoad(String host, int ch) => ValueKey('out_load_${host}_$ch');
  static const outputModeDialog = ValueKey('out_mode_dialog');
  static const deqPanel = ValueKey('deq_panel');
  static ValueKey<String> deqActive(String host, int ch) => ValueKey('deq_on_${host}_$ch');
  static ValueKey<String> deqWarn(String host, int ch) => ValueKey('deq_warn_${host}_$ch');
  static ValueKey<String> deqTurnOff(String host, int ch) => ValueKey('btn_deq_off_${host}_$ch');
  static ValueKey<String> deqField(String host, int ch, String kind, int band) =>
      ValueKey('deq_${kind}_${host}_${ch}_$band');
  static ValueKey<String> deviceSelect(String host) => ValueKey('ws_sel_${host}_device');
  static ValueKey<String> devicePanel(String host) => ValueKey('device_panel_$host');
  static ValueKey<String> rotaryLock(String host) => ValueKey('rotary_lock_$host');
  static ValueKey<String> deviceStandby(String host) => ValueKey('device_standby_$host');
  static ValueKey<String> identify(String host) => ValueKey('btn_identify_$host');
  static ValueKey<String> identifyState(String host) => ValueKey('identify_state_$host');
  static ValueKey<String> ampCustomerName(String host) => ValueKey('amp_customer_name_$host');
  static const standbyDialog = ValueKey('standby_dialog');
  static const standbyHold = ValueKey('btn_standby_hold');
  static ValueKey<String> deviceSerial(String host) => ValueKey('device_serial_$host');
  static ValueKey<String> deviceRunTime(String host) => ValueKey('device_runtime_$host');
  static ValueKey<String> deviceMac(String host) => ValueKey('device_mac_$host');
  static ValueKey<String> deviceInfoRead(String host) => ValueKey('btn_device_info_read_$host');

  // Mute all (top bar): hold 2 s; unmute restores the previous states.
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
  static ValueKey<String> discoveryCustomerName(String host) => ValueKey('disc_customer_$host');
  static ValueKey<String> discoveryNetwork(String host) => ValueKey('disc_net_$host');
  static ValueKey<String> discoveryIpProblem(String host) => ValueKey('disc_ip_problem_$host');
  static ValueKey<String> discoveryIpChanged(String host) => ValueKey('disc_ip_changed_$host');
  static ValueKey<String> discoveryMac(String host) => ValueKey('disc_mac_$host');
  static ValueKey<String> discoverySetupNetwork(String host) => ValueKey('btn_disc_network_$host');

  // Network setup (U8): device page section and dialog.
  static ValueKey<String> networkSection(String host) => ValueKey('network_section_$host');
  static ValueKey<String> networkMode(String host) => ValueKey('network_mode_$host');
  static ValueKey<String> networkIp(String host) => ValueKey('network_ip_$host');
  static ValueKey<String> networkMask(String host) => ValueKey('network_mask_$host');
  static ValueKey<String> networkGateway(String host) => ValueKey('network_gateway_$host');
  static ValueKey<String> networkRead(String host) => ValueKey('btn_network_read_$host');
  static ValueKey<String> networkEdit(String host) => ValueKey('btn_network_edit_$host');
  static ValueKey<String> networkIpProblem(String host) => ValueKey('network_ip_problem_$host');
  static const networkDialog = ValueKey('network_dialog');
  static const networkModeDhcp = ValueKey('btn_network_mode_dhcp');
  static const networkModeStatic = ValueKey('btn_network_mode_static');
  static const networkIpField = ValueKey('field_network_ip');
  static const networkMaskField = ValueKey('field_network_mask');
  static const networkGatewayField = ValueKey('field_network_gateway');
  static const networkSubnetWarning = ValueKey('network_subnet_warning');
  static const networkCancel = ValueKey('btn_network_cancel');
  static const networkNext = ValueKey('btn_network_next');
  static const networkBack = ValueKey('btn_network_back');
  static const networkConfirmSummary = ValueKey('network_confirm_summary');
  static const networkNoWayBack = ValueKey('network_no_way_back');
  static const networkApply = ValueKey('btn_network_apply');
  static const networkProgress = ValueKey('network_progress');
  static const networkResult = ValueKey('network_result');
  static const networkSearchAgain = ValueKey('btn_network_search_again');
  static const networkOpenAmp = ValueKey('btn_network_open_amp');
  static const networkClose = ValueKey('btn_network_close');

  static const eventLogToggle = ValueKey('event_log_toggle');
  static const eventLogPanel = ValueKey('event_log_panel');
  static const eventLogOnlyProblems = ValueKey('event_log_only_problems');
  static const eventLogClear = ValueKey('event_log_clear');
  static const eventLogShowAll = ValueKey('event_log_show_all');
  static const eventLogShowProblems = ValueKey('event_log_show_problems');
  static const eventLogAmpFilter = ValueKey('event_log_amp_filter');
  static const eventLogSheet = ValueKey('event_log_sheet');
  static const eventLogDone = ValueKey('btn_event_log_done');
  static const eventLogLatest = ValueKey('event_log_latest');
  static ValueKey<String> eventLogRow(int i) => ValueKey('event_log_row_$i');

  static const settingsLanguage = ValueKey('settings_language');
  static ValueKey<String> settingsLanguageItem(String name) => ValueKey('settings_language_$name');
  static const settingsTheme = ValueKey('settings_theme');
  static ValueKey<String> settingsThemeItem(String name) => ValueKey('settings_theme_$name');
  static const settingsShowUnconfirmed = ValueKey('settings_show_unconfirmed');
  static const settingsFirMute = ValueKey('settings_fir_mute');
  static const settingsNextStepHints = ValueKey('settings_next_step_hints');
  static const settingsCopyLog = ValueKey('settings_copy_log');
  static const settingsAbout = ValueKey('settings_about');
  static const settingsKeepScreenOn = ValueKey('settings_keep_screen_on');
  static const settingsUnconfirmedDialog = ValueKey('settings_unconfirmed_dialog');
  static const settingsUnconfirmedConfirm = ValueKey('settings_unconfirmed_confirm');
  static const settingsLibrary = ValueKey('settings_library');
  static const settingsPresetExport = ValueKey('settings_preset_export');
  static const settingsPresetImport = ValueKey('settings_preset_import');
  static const settingsPresetImportResult = ValueKey('settings_preset_import_result');
  static const settingsDiagnosticsFile = ValueKey('settings_diagnostics_file');
  static const settingsAmpNetwork = ValueKey('settings_amp_network');
  static ValueKey<String> settingsAmpNetworkItem(String id) => ValueKey('settings_amp_network_$id');

  static const aboutVersion = ValueKey('about_version');
  static const aboutCopyright = ValueKey('about_copyright');
  static const aboutLicences = ValueKey('btn_about_licences');

  // Problems (error catalogue, F1b): top bar counter, list, help page,
  // notices at the spot, diagnostics.
  static const problemCounter = ValueKey('btn_problem_counter');
  static const problemCount = ValueKey('problem_count');
  static const problemList = ValueKey('problem_list');
  static const problemListEmpty = ValueKey('problem_list_empty');
  static const problemFullLog = ValueKey('btn_problem_full_log');
  static ValueKey<String> problemItem(String key) => ValueKey('problem_item_$key');
  static ValueKey<String> problemHelp(String key) => ValueKey('btn_problem_help_$key');
  static ValueKey<String> problemDismiss(String key) => ValueKey('btn_problem_dismiss_$key');
  static ValueKey<String> problemNoticeHelp(String key) => ValueKey('btn_problem_notice_help_$key');
  static ValueKey<String> problemNotice(String host) => ValueKey('problem_notice_$host');
  static const networkProblem = ValueKey('problem_notice_network');
  static const problemHelpSheet = ValueKey('problem_help');
  static const problemHelpClose = ValueKey('btn_problem_help_close');
  static const problemCode = ValueKey('problem_code');
  static const problemCopy = ValueKey('btn_problem_copy');
  static const problemRetry = ValueKey('btn_problem_retry');
  static const problemAccept = ValueKey('btn_problem_accept');
  static const problemSetAgain = ValueKey('btn_problem_set_again');
  static const problemShowMe = ValueKey('btn_problem_show_me');
  static const problemSupport = ValueKey('btn_problem_support');
  static const problemValues = ValueKey('problem_values');
  static const problemResendWarning = ValueKey('problem_resend_warning');
  static ValueKey<String> problemRecent(String key) => ValueKey('problem_recent_$key');
  static ValueKey<String> problemResolved(String key) => ValueKey('problem_resolved_$key');
  static ValueKey<String> problemSeen(String key) => ValueKey('btn_problem_seen_$key');
  static ValueKey<String> problemNoticeRetry(String host) => ValueKey('btn_problem_retry_$host');
  static const networkRetry = ValueKey('btn_network_retry');
  static const diagSave = ValueKey('btn_diag_save');
  static const diagResult = ValueKey('diag_result');
  static const eventLogDiagSave = ValueKey('btn_event_log_diag_save');

  // Groups (U6, spec 6, addendum 6).
  static ValueKey<String> sidebarGroup(String id) => ValueKey('sidebar_group_$id');
  static const sidebarNewGroup = ValueKey('btn_sidebar_new_group');
  static const groupsEmpty = ValueKey('groups_empty');
  static ValueKey<String> groupListItem(String id) => ValueKey('group_list_$id');
  static const groupsSelectOnOverview = ValueKey('btn_groups_select_on_overview');
  static const groupsNewEmpty = ValueKey('btn_groups_new_empty');
  static ValueKey<String> groupSuggestion(String name) => ValueKey('btn_group_suggestion_$name');
  static const groupNameField = ValueKey('field_group_name');
  static const groupNameCancel = ValueKey('btn_group_name_cancel');
  static const groupNameConfirm = ValueKey('btn_group_name_confirm');
  static const groupMoveCancel = ValueKey('btn_group_move_cancel');
  static const groupMoveConfirm = ValueKey('btn_group_move_confirm');
  static const groupMenu = ValueKey('btn_group_menu');
  static const groupMenuRename = ValueKey('menu_group_rename');
  static const groupMenuAdd = ValueKey('menu_group_add_channels');
  static const groupDelete = ValueKey('btn_group_delete');
  static const groupDeleteCancel = ValueKey('btn_group_delete_cancel');
  static const groupDeleteConfirm = ValueKey('btn_group_delete_confirm');
  static ValueKey<String> groupOffset(String id) => ValueKey('group_offset_$id');
  static ValueKey<String> groupMute(String id) => ValueKey('btn_group_mute_$id');
  static ValueKey<String> groupFader(String id) => ValueKey('group_fader_$id');
  static ValueKey<String> groupMinus(String id) => ValueKey('btn_group_minus_$id');
  static ValueKey<String> groupPlus(String id) => ValueKey('btn_group_plus_$id');
  static ValueKey<String> groupClamped(String id) => ValueKey('group_clamped_$id');
  static ValueKey<String> groupRetryAll(String id) => ValueKey('btn_group_retry_all_$id');
  static ValueKey<String> groupMember(String id, String m) => ValueKey('group_member_${id}_$m');
  static ValueKey<String> groupMemberState(String id, String m) =>
      ValueKey('group_member_state_${id}_$m');
  static ValueKey<String> groupMemberRetry(String id, String m) =>
      ValueKey('btn_group_member_retry_${id}_$m');
  static ValueKey<String> groupMemberMeter(String id, String m) =>
      ValueKey('group_member_meter_${id}_$m');
  static ValueKey<String> groupMemberMenu(String id, String m) =>
      ValueKey('btn_group_member_menu_${id}_$m');
  static ValueKey<String> groupMemberOpen(String id, String m) =>
      ValueKey('menu_group_member_open_${id}_$m');
  static ValueKey<String> groupMemberLeaveOut(String id, String m) =>
      ValueKey('menu_group_member_leave_out_${id}_$m');
  static ValueKey<String> groupMemberRemove(String id, String m) =>
      ValueKey('btn_group_member_remove_${id}_$m');
  static ValueKey<String> groupAddChannels(String id) => ValueKey('btn_group_add_channels_$id');
  static ValueKey<String> groupEq(String id) => ValueKey('group_eq_$id');
  static ValueKey<String> groupEqReserve(String id) => ValueKey('btn_group_eq_reserve_$id');
  static ValueKey<String> groupEqChoose(String id) => ValueKey('btn_group_eq_choose_$id');
  static ValueKey<String> groupBand(String id, int slot) => ValueKey('group_band_${id}_$slot');
  static ValueKey<String> groupBandOn(String id, int slot) => ValueKey('group_band_on_${id}_$slot');
  static ValueKey<String> groupBandType(String id, int slot) =>
      ValueKey('group_band_type_${id}_$slot');
  static ValueKey<String> groupBandTypeItem(String id, int slot, int code) =>
      ValueKey('group_band_type_${id}_${slot}_$code');
  static ValueKey<String> groupBandFreq(String id, int slot) =>
      ValueKey('group_band_freq_${id}_$slot');
  static ValueKey<String> groupBandGain(String id, int slot) =>
      ValueKey('group_band_gain_${id}_$slot');
  static ValueKey<String> groupBandQ(String id, int slot) => ValueKey('group_band_q_${id}_$slot');
  static ValueKey<String> groupConflict(String id, String c) => ValueKey('group_conflict_${id}_$c');
  static ValueKey<String> groupConflictTakeOver(String id, String c) =>
      ValueKey('btn_group_conflict_take_${id}_$c');
  static ValueKey<String> groupConflictLeaveOut(String id, String c) =>
      ValueKey('btn_group_conflict_leave_${id}_$c');
  static const groupTakeOverCancel = ValueKey('btn_group_take_over_cancel');
  static const groupTakeOverConfirm = ValueKey('btn_group_take_over_confirm');
  static ValueKey<String> groupTakeBackIn(String id, String m) =>
      ValueKey('btn_group_take_back_${id}_$m');
  static ValueKey<String> groupSlotOption(int slot) => ValueKey('group_slot_option_$slot');
  static const groupSlotCancel = ValueKey('btn_group_slot_cancel');
  static const groupSlotConfirm = ValueKey('btn_group_slot_confirm');
  static const groupInspector = ValueKey('group_inspector');
  static const groupInspectorOpen = ValueKey('btn_group_inspector_open');
  static const inspectorGroup = ValueKey('insp_group');

  // Overview selection (addendum 4.2).
  static const overviewSelect = ValueKey('btn_overview_select');
  static ValueKey<String> rowSelect(String host, int ch) => ValueKey('row_select_${host}_$ch');
  static ValueKey<String> rowGroup(String host, int ch) => ValueKey('row_group_${host}_$ch');
  static const selectionBar = ValueKey('selection_bar');
  static const selectionGroup = ValueKey('btn_selection_group');
  static const selectionAddToGroup = ValueKey('btn_selection_add_to_group');
  static const selectionCancel = ValueKey('btn_selection_cancel');
  static ValueKey<String> addToGroupItem(String id) => ValueKey('menu_add_to_group_$id');

  // Live page (U6 part 2).
  static const liveStatus = ValueKey('live_status');
  static const liveSceneActive = ValueKey('live_scene_active');
  static const liveSceneSwitch = ValueKey('btn_live_scene_switch');
  static const liveSwitchDialog = ValueKey('live_switch_dialog');
  static const liveSwitchCancel = ValueKey('btn_live_switch_cancel');
  static const liveSwitchHold = ValueKey('btn_live_switch_hold');
  static ValueKey<String> liveSwitchScene(String id) => ValueKey('live_switch_scene_$id');
  static ValueKey<String> liveGr(String id) => ValueKey('live_gr_$id');
  static ValueKey<String> liveMemberMute(String amp, int ch) =>
      ValueKey('btn_live_member_mute_${amp}_$ch');
  static const liveUngrouped = ValueKey('live_ungrouped');
  static const liveCreateGroup = ValueKey('btn_live_create_group');
  static const liveEmpty = ValueKey('live_empty');
  static const liveSelectChannels = ValueKey('btn_live_select_channels');
  static const livePrevPage = ValueKey('btn_live_prev_page');
  static const liveNextPage = ValueKey('btn_live_next_page');
  static const livePageIndicator = ValueKey('live_page_indicator');
  static ValueKey<String> liveColumn(String id) => ValueKey('live_column_$id');
  static ValueKey<String> liveColumnHeader(String id) => ValueKey('live_column_header_$id');
  static ValueKey<String> liveAddChannels(String id) => ValueKey('btn_live_add_channels_$id');
  static ValueKey<String> liveMeter(String id) => ValueKey('live_meter_$id');
  static ValueKey<String> liveFader(String id) => ValueKey('live_fader_$id');
  static ValueKey<String> liveValue(String id) => ValueKey('field_live_value_$id');
  static ValueKey<String> liveState(String id) => ValueKey('live_state_$id');
  static ValueKey<String> liveMinus(String id) => ValueKey('btn_live_minus_$id');
  static ValueKey<String> livePlus(String id) => ValueKey('btn_live_plus_$id');
  static ValueKey<String> liveMute(String id) => ValueKey('btn_live_mute_$id');

  // Show templates (start screen).

  // Group bands in the channel EQ.
  static const eqGroupBanner = ValueKey('eq_group_banner');
  static const eqGroupOpen = ValueKey('btn_eq_group_open');
  static const eqGroupDetach = ValueKey('btn_eq_group_detach');
  static const eqGroupAsk = ValueKey('dlg_eq_group_ask');
  static const eqGroupAskGroup = ValueKey('btn_eq_group_ask_group');
  static const eqGroupAskDetach = ValueKey('btn_eq_group_ask_detach');
  static ValueKey<String> eqGroupTag(int slot) => ValueKey('eq_group_tag_$slot');

  // Show scenes (U7).
  static const scenesStore = ValueKey('btn_scenes_store');
  static const scenesEmpty = ValueKey('scenes_empty');
  static const scenesBusy = ValueKey('scenes_busy');
  static const sceneNameField = ValueKey('field_scene_name');
  static const sceneStoreDialog = ValueKey('dlg_scene_store');
  static const sceneStoreConfirm = ValueKey('btn_scene_store_confirm');
  static const sceneStoreCancel = ValueKey('btn_scene_store_cancel');
  static const sceneOverwrites = ValueKey('scene_overwrites');
  static const sceneUpdateConfirm = ValueKey('btn_scene_update_confirm');
  static const sceneDeleteConfirm = ValueKey('btn_scene_delete_confirm');
  static const sceneRecallSheet = ValueKey('dlg_scene_recall');
  static const sceneRecallHold = ValueKey('btn_scene_recall_hold');
  static const sceneRecallCancel = ValueKey('btn_scene_recall_cancel');
  static const sceneSignalNote = ValueKey('scene_signal_note');
  static const sceneRecallDanger = ValueKey('scene_recall_danger');
  static const sceneRecallSkippedNote = ValueKey('scene_recall_skipped');
  static const scenesFreeSlots = ValueKey('scenes_free_slots');
  static const sceneOutcome = ValueKey('scene_outcome');
  static const sceneOutcomeDismiss = ValueKey('btn_scene_outcome_dismiss');
  static const sceneRewritePeaks = ValueKey('btn_scene_rewrite_peaks');
  static const sceneRestorePrevious = ValueKey('btn_scene_restore_previous');
  static ValueKey<String> sceneItem(String id) => ValueKey('scene_item_$id');
  static ValueKey<String> sceneRecall(String id) => ValueKey('btn_scene_recall_$id');
  static ValueKey<String> sceneMenu(String id) => ValueKey('btn_scene_menu_$id');
  static ValueKey<String> sceneUpdate(String id) => ValueKey('btn_scene_update_$id');
  static ValueKey<String> sceneDiff(String id) => ValueKey('scene_diff_$id');
  static ValueKey<String> sceneRename(String id) => ValueKey('menu_scene_rename_$id');
  static ValueKey<String> sceneDelete(String id) => ValueKey('menu_scene_delete_$id');
  static ValueKey<String> sceneStatus(String id) => ValueKey('scene_status_$id');
  static ValueKey<String> sceneRecallAmp(String ampId) => ValueKey('scene_recall_amp_$ampId');
  static ValueKey<String> sceneOutcomeAmp(String ampId) => ValueKey('scene_outcome_amp_$ampId');

  // Show files and offline mode (U7 part 2).
  static const menuWorkOffline = ValueKey('menu_work_offline');
  static const menuConnect = ValueKey('menu_connect');
  static const menuSaveShowFile = ValueKey('menu_save_show_file');
  static const menuOpenShowFile = ValueKey('menu_open_show_file');
  static const startOpenShowFile = ValueKey('btn_start_open_show_file');
  static const offlineBanner = ValueKey('offline_banner');
  static const offlineBadge = ValueKey('offline_badge');
  static const statusBarSummary = ValueKey('status_bar_summary');
  static ValueKey<String> confirmationLine(String host) => ValueKey('confirmation_line_$host');
  static const offlineConnect = ValueKey('btn_offline_connect');
  static const syncBanner = ValueKey('sync_banner');
  static const syncReview = ValueKey('btn_sync_review');
  static const syncDialog = ValueKey('dlg_sync');
  static const syncClose = ValueKey('btn_sync_close');
  static const syncAllDone = ValueKey('sync_all_done');
  static const syncLater = ValueKey('btn_sync_later');
  static const offlineAddHint = ValueKey('offline_add_hint');
  static const syncApply = ValueKey('btn_sync_apply');
  static const syncHoldNote = ValueKey('sync_hold_note');
  static const syncAssignDialog = ValueKey('dlg_sync_assign');
  static ValueKey<String> syncChoice(String ampId) => ValueKey('sync_choice_$ampId');
  static ValueKey<String> syncShowAll(String ampId) => ValueKey('btn_sync_all_$ampId');
  static ValueKey<String> syncAssign(String ampId) => ValueKey('btn_sync_assign_$ampId');
  static ValueKey<String> syncAssignTo(String host) => ValueKey('btn_sync_assign_to_$host');
  static const showFileMessage = ValueKey('show_file_message');
  static ValueKey<String> syncRow(String ampId) => ValueKey('sync_row_$ampId');
  static ValueKey<String> syncSend(String ampId) => ValueKey('btn_sync_send_$ampId');
  static ValueKey<String> syncTake(String ampId) => ValueKey('btn_sync_take_$ampId');
  static ValueKey<String> syncResult(String ampId) => ValueKey('sync_result_$ampId');

  // -- Device › Tools (U7 part 3) --
  static ValueKey<String> toolsSection(String host) => ValueKey('tools_section_$host');
  static ValueKey<String> toolsSlots(String host) => ValueKey('tools_slots_$host');
  static ValueKey<String> toolsExport(String host) => ValueKey('tools_export_$host');
  static ValueKey<String> toolsImport(String host) => ValueKey('tools_import_$host');
  static ValueKey<String> toolsSlotSummary(String host) => ValueKey('tools_slot_summary_$host');
  static ValueKey<String> toolsBusy(String host) => ValueKey('tools_busy_$host');
  static const toolsMessage = ValueKey('tools_message');
  static const slotsDialog = ValueKey('slots_dialog');
  static const slotsClose = ValueKey('slots_close');
  static const slotResult = ValueKey('slot_result');
  static ValueKey<String> slotRow(int slot) => ValueKey('slot_row_$slot');
  static ValueKey<String> slotRecall(int slot) => ValueKey('slot_recall_$slot');
  static ValueKey<String> slotSave(int slot) => ValueKey('slot_save_$slot');
  static const slotRecallDialog = ValueKey('slot_recall_dialog');
  static const slotRecallConfirm = ValueKey('slot_recall_confirm');
  static const slotSaveDialog = ValueKey('slot_save_dialog');
  static const slotNameField = ValueKey('slot_name_field');
  static const slotSaveConfirm = ValueKey('slot_save_confirm');
  static const slotClearAll = ValueKey('slot_clear_all');
  static const slotClearDialog = ValueKey('slot_clear_dialog');
  static const slotClearConfirm = ValueKey('slot_clear_confirm');
  static const slotClearResave = ValueKey('slot_clear_resave');
  static const slotOverwriteDialog = ValueKey('slot_overwrite_dialog');
  static const slotOverwriteConfirm = ValueKey('slot_overwrite_confirm');
  static const slotRestore = ValueKey('slot_restore');
  static ValueKey<String> slotShowTag(int slot) => ValueKey('slot_show_tag_$slot');
  static const exportDialog = ValueKey('export_dialog');
  static const exportConfirm = ValueKey('export_confirm');
  static const importDialog = ValueKey('import_dialog');
  static const importRefused = ValueKey('import_refused');
  static const importAdapt = ValueKey('import_adapt');
  static const importLiteral = ValueKey('import_literal');
  static const importCount = ValueKey('import_count');
  static ValueKey<String> importDanger(int i) => ValueKey('import_danger_$i');
  static const importClassDiffers = ValueKey('import_class_differs');
  static const importConfirm = ValueKey('import_confirm');
  static const importCancel = ValueKey('import_cancel');
  static const importClose = ValueKey('import_close');
  static const importResult = ValueKey('import_result');
}
