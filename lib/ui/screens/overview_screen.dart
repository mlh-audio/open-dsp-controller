import 'package:material_ui/material_ui.dart';

import '../../app/app_controller.dart';
import '../../app/fleet.dart';
import '../../core/core.dart';
import '../../demo/demo_fleet.dart';
import '../keys.dart';
import '../l10n_ext.dart';
import '../theme/app_theme.dart';
import '../theme/tokens.dart';
import '../widgets/level_meter.dart';
import '../widgets/state_badges.dart';

/// Start screen. U1 shows the amps with state and per-channel status; the
/// full fleet overview (quick controls, discovery list) is U2.
class OverviewScreen extends StatelessWidget {
  const OverviewScreen({super.key, required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final fleet = controller.fleet;
    final devices = fleet?.devices ?? const <FleetDevice>[];
    final live = controller.mode == AppMode.live;
    return ListView(
      key: AppKeys.screenOverview,
      padding: const EdgeInsets.all(16),
      children: [
        if (controller.transportError != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(
              l10n.transportFailed(controller.transportError!),
              key: AppKeys.transportError,
              style: AppText.body.copyWith(color: t.error),
            ),
          ),
        if (live) ...[_ManualIpRow(controller: controller), const SizedBox(height: 16)],
        if (devices.isEmpty && live) _EmptyLive(controller: controller),
        LayoutBuilder(
          builder: (context, c) {
            final columns = (c.maxWidth / 360).floor().clamp(1, 4);
            final width = (c.maxWidth - (columns - 1) * 12) / columns;
            return Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                for (final d in devices)
                  SizedBox(
                    width: width,
                    child: _DeviceCard(
                      device: d,
                      demo: controller.demoFleet,
                      onRemove: live ? () => controller.removeManualHost(d.host) : null,
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _EmptyLive extends StatelessWidget {
  const _EmptyLive({required this.controller});
  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: Column(
        children: [
          Icon(Icons.speaker_group_outlined, size: 40, color: t.textSecondary),
          const SizedBox(height: 12),
          Text(l10n.emptyLiveTitle, style: AppText.cardHeader.copyWith(color: t.textPrimary)),
          const SizedBox(height: 4),
          Text(
            l10n.emptyLiveBody,
            textAlign: TextAlign.center,
            style: AppText.body.copyWith(color: t.textSecondary),
          ),
          const SizedBox(height: 12),
          OutlinedButton(
            key: AppKeys.emptyTryDemo,
            onPressed: () => controller.setMode(AppMode.demo),
            child: Text(l10n.emptyLiveTryDemo),
          ),
        ],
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

class _DeviceCard extends StatelessWidget {
  const _DeviceCard({required this.device, this.demo, this.onRemove});

  final FleetDevice device;
  final DemoFleet? demo;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final health = device.health;
    final telemetry = device.telemetry;
    final state = device.state;
    final stale = state == null || state.telemetry != TelemetryFreshness.fresh;
    final dimmed = health == FleetHealth.offline || health == FleetHealth.noAnswer;
    final border = switch (health) {
      FleetHealth.error => t.error,
      _ => t.borderHairline,
    };
    return Opacity(
      key: AppKeys.device(device.host),
      opacity: dimmed ? 0.6 : 1,
      child: Card(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: BorderSide(color: border, width: health == FleetHealth.error ? 2 : 1),
        ),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          device.displayName,
                          style: AppText.cardHeader.copyWith(color: t.textPrimary),
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          '${device.host} · ${l10n.platform(device.generation)}',
                          style: AppText.label.copyWith(color: t.textSecondary),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  HealthBadge(health, key: AppKeys.health(device.host)),
                  if (onRemove != null)
                    IconButton(
                      key: AppKeys.removeHost(device.host),
                      tooltip: l10n.removeHost(device.host),
                      onPressed: onRemove,
                      icon: const Icon(Icons.close, size: 18),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              for (var ch = 0; ch < 4; ch++)
                _ChannelRow(
                  host: device.host,
                  channel: ch,
                  telemetry: telemetry?.channels.length == 4 ? telemetry!.channels[ch] : null,
                  stale: stale,
                ),
              if (demo != null && device.generation != null) ...[
                const SizedBox(height: 8),
                _ScenarioPicker(demo: demo!, device: device),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _ChannelRow extends StatelessWidget {
  const _ChannelRow({
    required this.host,
    required this.channel,
    required this.telemetry,
    required this.stale,
  });

  final String host;
  final int channel;
  final ChannelTelemetry? telemetry;
  final bool stale;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final l10n = context.l10n;
    final name = l10n.channelOut(channel + 1);
    final tel = telemetry;
    return SizedBox(
      height: 28,
      child: Row(
        children: [
          SizedBox(
            width: 52,
            child: Text(name, style: AppText.label.copyWith(color: t.textSecondary)),
          ),
          Expanded(
            child: LevelMeter(
              key: AppKeys.meter(host, channel),
              level: tel?.signalLevel,
              stale: stale,
              clip: tel?.status.condition == ChannelCondition.clip,
              semanticsLabel: l10n.meterSemantics(name),
            ),
          ),
          const SizedBox(width: 12),
          SizedBox(
            width: 150,
            child: tel == null
                ? Text('–', style: AppText.label.copyWith(color: t.textSecondary))
                : ChannelStatusChip(tel.status, key: AppKeys.channelStatus(host, channel)),
          ),
        ],
      ),
    );
  }
}

class _ScenarioPicker extends StatelessWidget {
  const _ScenarioPicker({required this.demo, required this.device});

  final DemoFleet demo;
  final FleetDevice device;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final generation = device.generation!;
    final current = demo.scenario(device.host);
    return DropdownButtonFormField<DemoScenario>(
      key: AppKeys.scenario(device.host),
      initialValue: current,
      isExpanded: true,
      style: AppText.body.copyWith(color: AppTokens.of(context).textPrimary),
      decoration: InputDecoration(labelText: l10n.demoScenario),
      items: [
        for (final s in DemoScenario.available(generation))
          DropdownMenuItem(
            key: AppKeys.scenarioItem(device.host, s.id),
            value: s,
            child: Text(l10n.scenario(s, generation), overflow: TextOverflow.ellipsis),
          ),
      ],
      onChanged: (s) {
        if (s != null) demo.setScenario(device.host, s);
      },
    );
  }
}
