import '../../widgets/cc_sheet.dart';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/l10n_ext.dart';
import '../../../providers/jam_providers.dart';
import '../../../providers/settings_providers.dart';
import '../../../providers/share_hub.dart';
import '../../../providers/speaker_providers.dart';
import '../../../core/fire_and_log.dart';
import '../../../core/platform.dart';
import '../../../services/jam/jam_models.dart';
import '../../theme/tokens.dart';
import 'jam_command.dart' show sendJamCommand;

/// «Uscite e sincronia»: which devices play, the offset, the latency and the
/// shared volume.
class JamOutputsSheet extends ConsumerWidget {
  const JamOutputsSheet({super.key});

  static Future<void> show(BuildContext context) => showCcSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (_) => const JamOutputsSheet(),
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final theme = Theme.of(context).textTheme;
    final s = ref.watch(jamProvider);
    final jam = s.jam;
    final speaker = isAndroid; // Bluetooth outputs come from the native side
    if (jam == null && !speaker) return const SizedBox.shrink();
    final ownId = ref.read(shareHubProvider.notifier).deviceId ?? '';
    final others = [
      for (final p in jam?.participants ?? const <JamParticipant>[])
        if (p.id != ownId) p,
    ];
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          CcDims.margin,
          0,
          CcDims.margin,
          CcDims.margin,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (jam != null) ..._jamParts(context, ref, jam, s, ownId, others),
            if (speaker) ...[
              if (jam != null) const SizedBox(height: CcDims.gap16),
              Semantics(header: true, child: Text(l.speakerJamSection, style: theme.titleMedium)),
              const SpeakerOutputTiles(),
            ],
          ],
        ),
      ),
    );
  }

  List<Widget> _jamParts(
    BuildContext context,
    WidgetRef ref,
    JamState jam,
    JamUiState s,
    String ownId,
    List<JamParticipant> others,
  ) {
    final l = context.l10n;
    final cc = context.cc;
    final theme = Theme.of(context).textTheme;
    final ctrl = ref.read(jamProvider.notifier);
    String nameOf(String id) => id == ownId
        ? l.jamOutputHere
        : others.where((p) => p.id == id).map((p) => p.name).firstOrNull ?? '';
    final playing = [for (final id in jam.outputs) nameOf(id)].where((n) => n.isNotEmpty).join(', ');
    Widget heading(String text) => Semantics(header: true, child: Text(text, style: theme.titleMedium));
    final latency = ref.watch(settingsProvider.select((s) => s.jamLatencyMs));
    return [
      heading(l.jamOutput),
      const SizedBox(height: CcDims.gap8),
      if (playing.isNotEmpty) ...[
        Semantics(liveRegion: true, child: Text(l.jamPlayingOn(playing), style: theme.bodyLarge)),
        const SizedBox(height: CcDims.gap8),
      ],
      Wrap(
        spacing: CcDims.gap8,
        runSpacing: CcDims.gap4,
        children: [
          ChoiceChip(
            label: Text(l.jamOutputHere),
            selected: jam.outputs.contains(ownId),
            onSelected: (_) => ctrl.toggleOutput(ownId),
          ),
          for (final p in others)
            ChoiceChip(
              label: Text(p.name, maxLines: 1, overflow: TextOverflow.ellipsis),
              selected: jam.outputs.contains(p.id),
              onSelected: (_) => ctrl.toggleOutput(p.id),
            ),
        ],
      ),
      if (jam.synced) ...[
        const SizedBox(height: CcDims.gap8),
        Text(
          s.syncErrorMs == null ? l.jamSyncing : l.jamSynced(s.syncErrorMs!.abs()),
          style: theme.bodyMedium?.copyWith(color: cc.textMuted),
        ),
      ],
      const SizedBox(height: CcDims.gap16),
      heading(l.jamVolume),
      Row(
        children: [
          const Icon(Icons.volume_down_rounded),
          Expanded(
            child: MergeSemantics(child: Semantics(
              label: playing.isEmpty ? l.jamVolume : l.jamVolumeOf(playing),
              child: Slider(
                value: jam.volume.clamp(0.0, 1.0),
                semanticFormatterCallback: (v) => '${(v * 100).round()}%',
                // Ticks are sent silently; the error of a drag is shown once, at its end.
                onChanged: (v) => fireAndLog(ctrl.send(JamCommand.volume(v)), 'jam volume'),
                onChangeEnd: (v) => sendJamCommand(context, ctrl, JamCommand.volume(v)),
              ),
            )),
          ),
          const Icon(Icons.volume_up_rounded),
        ],
      ),
      if (jam.synced) ...[
        const SizedBox(height: CcDims.gap8),
        heading(l.jamDelayTitle),
        Row(
          children: [
            IconButton(
              tooltip: l.jamDelayLess,
              icon: const Icon(Icons.remove),
              onPressed: () => ctrl.setLatencyMs(ref.read(settingsProvider).jamLatencyMs - 50),
            ),
            Expanded(child: Text(l.jamDelayMs(latency), textAlign: TextAlign.center)),
            IconButton(
              tooltip: l.jamDelayMore,
              icon: const Icon(Icons.add),
              onPressed: () => ctrl.setLatencyMs(ref.read(settingsProvider).jamLatencyMs + 50),
            ),
          ],
        ),
        Text(l.jamDelayHelp, style: theme.bodySmall?.copyWith(color: cc.textMuted)),
      ],
    ];
  }
}

/// The Bluetooth speaker as an output type: the switch, the devices marked so far (tap to change
/// the answer) and, when the permission was refused, the row to ask again.
class SpeakerOutputTiles extends ConsumerWidget {
  const SpeakerOutputTiles({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(speakerChangesProvider);
    final l = context.l10n;
    final m = ref.watch(speakerMonitorProvider);
    return Column(
      children: [
        SwitchListTile(
          title: Text(l.speakerJamSection),
          subtitle: Text(l.speakerJamHint),
          value: m.enabled,
          onChanged: m.setEnabled,
        ),
        if (!m.permission && m.permissionAsked)
          ListTile(
            leading: const Icon(Icons.bluetooth_disabled_rounded),
            title: Text(l.speakerPermDenied),
            subtitle: Text(l.speakerPermRetry),
            onTap: m.askPermission,
          ),
        if (m.answers.isEmpty)
          ListTile(dense: true, title: Text(l.speakerNoDevices))
        else
          for (final e in m.answers.entries)
            Semantics(
              label: l.speakerChange(e.value.name),
              container: true,
              child: SwitchListTile(
                secondary: const Icon(Icons.speaker_rounded),
                title: Text(
                  e.value.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                subtitle: Text(
                  e.value.isSpeaker ? l.speakerIsSpeaker : l.speakerNotSpeaker,
                ),
                value: e.value.isSpeaker,
                onChanged: (v) => m.answer(e.key, v),
              ),
            ),
      ],
    );
  }
}
