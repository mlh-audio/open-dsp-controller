import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app_controller.dart';
import '../../app/fleet.dart';
import '../../core/core.dart';
import '../keys.dart';
import '../l10n_ext.dart';
import '../theme/app_theme.dart';
import '../theme/tokens.dart';
import 'network_setup_dialog.dart';

/// Discovery list (UI spec 3.1): every amp that answered a probe, keyed by
/// MAC, with list status, network online, IP problem flag and last seen;
/// manual IPs below. Refreshes every 4 s while shown. Opening an amp only
/// reads (principle 6). A newer-platform amp that reports an IP problem
/// offers the network setup (U8) right here, since it may not be reachable
/// for opening.
class DiscoveryPanel extends StatelessWidget {
  const DiscoveryPanel({super.key, required this.controller, required this.fleet});

  final AppController controller;
  final Fleet fleet;

  /// An entry not heard for longer than this shows "not seen since".
  static const Duration notSeenAfter = Duration(seconds: 9);

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final entries = fleet.discovered;
    final live = controller.mode == AppMode.live;
    return Card(
      key: AppKeys.discoveryPanel,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(color: t.borderHairline),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(Icons.radar, size: 18, color: t.textSecondary),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.discoveryTitle,
                        style: AppText.cardHeader.copyWith(color: t.textPrimary),
                      ),
                      Text(
                        l10n.discoveryRefreshing,
                        style: AppText.label.copyWith(color: t.textSecondary),
                      ),
                    ],
                  ),
                ),
                TextButton.icon(
                  key: AppKeys.discoveryScan,
                  onPressed: fleet.scan,
                  icon: const Icon(Icons.refresh, size: 18),
                  label: Text(l10n.discoveryScan),
                ),
                IconButton(
                  key: AppKeys.discoveryClose,
                  tooltip: l10n.discoveryClose,
                  onPressed: () => fleet.setDiscoveryOpen(false),
                  icon: const Icon(Icons.close, size: 18),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (entries.isEmpty)
              fleet.discoveryEmpty
                  ? _EmptyHelp(
                      onTryDemo: () => controller.openDemoShow(context.l10n.connectionDemo),
                    )
                  : Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Text(
                        l10n.discoverySearching,
                        style: AppText.body.copyWith(color: t.textSecondary),
                      ),
                    ),
            for (final d in entries) _Entry(controller: controller, fleet: fleet, entry: d),
            if (live) ...[const SizedBox(height: 12), _ManualIpRow(controller: controller)],
          ],
        ),
      ),
    );
  }
}

class _EmptyHelp extends StatelessWidget {
  const _EmptyHelp({required this.onTryDemo});

  /// "Kein Amp zur Hand? Demo ausprobieren" under the checklist.
  final VoidCallback onTryDemo;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    Widget item(IconData icon, String text) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: t.textSecondary),
          const SizedBox(width: 8),
          Expanded(
            child: Text(text, style: AppText.body.copyWith(color: t.textPrimary)),
          ),
        ],
      ),
    );
    return Column(
      key: AppKeys.discoveryEmptyHelp,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l10n.discoveryEmptyTitle, style: AppText.body.copyWith(color: t.deviating)),
        const SizedBox(height: 4),
        item(Icons.lan_outlined, l10n.discoveryEmptySubnet),
        item(Icons.shield_outlined, l10n.discoveryEmptyFirewall),
        item(Icons.cable, l10n.discoveryEmptyCable),
        item(Icons.edit_outlined, l10n.discoveryEmptyManual),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton(
            key: AppKeys.emptyTryDemo,
            style: TextButton.styleFrom(foregroundColor: t.accent),
            onPressed: onTryDemo,
            child: Text(l10n.emptyLiveTryDemo),
          ),
        ),
      ],
    );
  }
}

class _Entry extends StatelessWidget {
  const _Entry({required this.controller, required this.fleet, required this.entry});

  final AppController controller;
  final Fleet fleet;
  final DiscoveredDevice entry;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final info = entry.info!;
    final host = entry.host;
    final opened = fleet.device(host);
    final previous = fleet.previousHostOf(entry);
    final now = fleet.now();
    final last = entry.lastSeen;
    final age = last == null ? null : now - last;
    final String seen;
    if (age == null) {
      seen = '';
    } else if (age > DiscoveryPanel.notSeenAfter) {
      final wall = controller.wallTime(last);
      final locale = Localizations.localeOf(context).toLanguageTag();
      seen = l10n.discoveryNotSeenSince(wall == null ? '' : DateFormat.Hms(locale).format(wall));
    } else {
      seen = l10n.discoveryLastSeen(age.inSeconds);
    }
    final status = info.status;
    final staticIp = info.staticIp;
    final ipProblem = info.ipProblem ?? false;
    final faded = age != null && age > DiscoveryPanel.notSeenAfter;
    final mac = info.mac;
    // Network setup from the list: newer platform (function 4), MAC known,
    // not open in the show (open amps use their device page).
    final canSetUp =
        ipProblem &&
        opened == null &&
        info.hasMac &&
        mac != null &&
        info.identity.generation == PlatformGeneration.v119 &&
        controller.fleet != null;

    Widget badge(Key key, String text, Color color) => Container(
      key: key,
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        border: Border.all(color: color),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(text, style: AppText.label.copyWith(color: color)),
    );

    final statusColor = switch (status) {
      DiscoveryStatus.fault || DiscoveryStatus.temperature => t.error,
      DiscoveryStatus.clip => t.deviating,
      DiscoveryStatus.normal => t.textSecondary,
      _ => t.textSecondary,
    };

    return Opacity(
      key: AppKeys.discoveryEntry(host),
      opacity: faded ? 0.6 : 1,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    opened?.label ?? info.name,
                    style: AppText.body.copyWith(color: t.textPrimary),
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      if (opened == null && info.customerName.isNotEmpty)
                        Text(
                          info.customerName,
                          key: AppKeys.discoveryCustomerName(host),
                          style: AppText.body.copyWith(color: t.textPrimary),
                        ),
                      Text(host, style: AppText.value.copyWith(color: t.textPrimary)),
                      Text(
                        info.macText ?? l10n.discoveryNoMac,
                        key: AppKeys.discoveryMac(host),
                        style: AppText.value.copyWith(color: t.textSecondary),
                      ),
                      if (status != null)
                        badge(
                          AppKeys.discoveryStatus(host),
                          l10n.discoveryStatus(status),
                          statusColor,
                        ),
                      if (staticIp != null)
                        badge(
                          AppKeys.discoveryNetwork(host),
                          staticIp ? l10n.discoveryIpStatic : l10n.discoveryIpDhcp,
                          t.textSecondary,
                        ),
                      if (seen.isNotEmpty)
                        Text(seen, style: AppText.label.copyWith(color: t.textSecondary)),
                    ],
                  ),
                  if (ipProblem)
                    Padding(
                      key: AppKeys.discoveryIpProblem(host),
                      padding: const EdgeInsets.only(top: 4),
                      child: Tooltip(
                        message: l10n.discoveryIpProblemHint,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.warning_amber_rounded, size: 16, color: t.deviating),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                '${l10n.discoveryIpProblem} – ${l10n.discoveryIpProblemHint}',
                                style: AppText.label.copyWith(color: t.deviating),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  if (canSetUp)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: TextButton.icon(
                        key: AppKeys.discoverySetupNetwork(host),
                        style: TextButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                        ),
                        onPressed: () => showNetworkSetupDialog(
                          context,
                          controller: controller,
                          host: host,
                          name: info.name,
                          mac: mac,
                          opened: false,
                        ),
                        icon: const Icon(Icons.lan_outlined, size: 16),
                        label: Text(l10n.discoverySetupNetwork),
                      ),
                    ),
                  if (previous != null)
                    Padding(
                      key: AppKeys.discoveryIpChanged(host),
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        l10n.discoveryIpChanged(previous.host),
                        style: AppText.label.copyWith(color: t.hint),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            if (opened != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  l10n.discoveryOpened,
                  style: AppText.label.copyWith(color: t.textSecondary),
                ),
              )
            else
              OutlinedButton(
                key: AppKeys.discoveryOpen(host),
                onPressed: controller.mode == AppMode.live
                    ? () => controller.openDiscovered(host, replacing: previous?.host)
                    : null,
                child: Text(l10n.discoveryOpen),
              ),
          ],
        ),
      ),
    );
  }
}

class _ManualIpRow extends StatefulWidget {
  const _ManualIpRow({required this.controller});
  final AppController controller;

  @override
  State<_ManualIpRow> createState() => _ManualIpRowState();
}

class _ManualIpRowState extends State<_ManualIpRow> {
  final _text = TextEditingController();
  bool _invalid = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _add() {
    final ok = widget.controller.addManualHost(_text.text);
    setState(() => _invalid = !ok);
    if (ok) _text.clear();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: TextField(
            key: AppKeys.manualIpField,
            controller: _text,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: l10n.manualIpLabel,
              hintText: l10n.manualIpHint,
              errorText: _invalid ? l10n.invalidIp : null,
            ),
            onSubmitted: (_) => _add(),
          ),
        ),
        const SizedBox(width: 8),
        SizedBox(
          height: 44,
          child: FilledButton.icon(
            key: AppKeys.addHost,
            onPressed: _add,
            icon: const Icon(Icons.add),
            label: Text(l10n.addHost),
          ),
        ),
      ],
    );
  }
}
