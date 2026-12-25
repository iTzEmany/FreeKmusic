import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/app_log.dart';
import '../../../data/settings/settings_store.dart' show AppSettings, OfflineList;
import '../../../l10n/l10n_ext.dart';
import 'registry/setting_key.dart';
import '../../../providers/offline_providers.dart';
import '../../../providers/offline_ui_providers.dart';
import '../../../providers/settings_providers.dart';
import '../../../providers/shuffle_plus_providers.dart' show networkProbeProvider;
import '../../widgets/confirm.dart';
import '../../../core/text/format_utils.dart';
import '../../widgets/show_msg.dart';

const _minMb = 256, _maxMb = 32768, _stepMb = 256;

/// «Offline automatico» (D-790): the switch, the lists, the cap, «Scarica ora» and the «Offline · N GB» row with «Svuota».
class OfflineTiles extends StatelessWidget {
  const OfflineTiles({super.key});

  @override
  Widget build(BuildContext context) => Column(
    children: [
      setting('L7', const OfflineAutoTile()),
      setting('L8', const OfflineListsTile()),
      setting('L9', const OfflineCapTile()),
      setting('L10', const OfflineNowTile()),
      setting('L11', const OfflineUsageTile()),
    ],
  );
}

void _update(WidgetRef ref, AppSettings Function(AppSettings) f) => ref.read(settingsProvider.notifier).update(f);

class OfflineAutoTile extends ConsumerWidget {
  const OfflineAutoTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    return SwitchListTile(
      secondary: const Icon(Icons.offline_pin_outlined),
      title: Text(l.offlineAutoTitle),
      subtitle: Text(l.offlineAutoSub),
      value: ref.watch(settingsProvider).offlineAuto,
      onChanged: (on) {
        final first = on && !ref.read(settingsProvider).offlineBatteryNoticeSeen;
        _update(ref, (c) => c.copyWith(offlineAuto: on, offlineBatteryNoticeSeen: first ? true : null));
        if (first) showMsg(context, l.offlineBatteryNotice);
      },
    );
  }
}

/// Which lists stay offline; only with the automatic offline on.
class OfflineListsTile extends ConsumerWidget {
  const OfflineListsTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final s = ref.watch(settingsProvider.select((c) => (on: c.offlineAuto, lists: c.offlineLists)));
    if (!s.on) return const SizedBox.shrink();
    return Column(
      children: [
        for (final (name, label) in [
          (OfflineList.favorites, l.offlineListFavorites),
          (OfflineList.daylist, l.offlineListDaylist),
          (OfflineList.recent, l.offlineListRecent),
        ])
          CheckboxListTile(
            title: Text(label),
            value: s.lists.contains(name),
            onChanged: (v) => _update(ref, (c) {
              final rest = c.offlineLists.where((e) => e != name).toList();
              return c.copyWith(offlineLists: [...rest, if (v ?? false) name]);
            }),
          ),
      ],
    );
  }
}

/// The space cap; only with the automatic offline on.
class OfflineCapTile extends ConsumerStatefulWidget {
  const OfflineCapTile({super.key});

  @override
  ConsumerState<OfflineCapTile> createState() => _OfflineCapTileState();
}

class _OfflineCapTileState extends ConsumerState<OfflineCapTile> {
  double? _drag;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final locale = l.localeName;
    final s = ref.watch(settingsProvider.select((c) => (on: c.offlineAuto, cap: c.offlineCapMb)));
    if (!s.on) return const SizedBox.shrink();
    final used = ref.watch(offlineStatsProvider).value?.bytes ?? 0;
    final shown = _drag ?? s.cap.toDouble();
    String size(num mb) => formatBytes(mb.round() * 1024 * 1024, locale);
    return Column(
      children: [
        ListTile(
          title: Text(l.offlineCapTitle),
          subtitle: Text(l.streamCacheUsage(formatBytes(used, locale), size(shown))),
        ),
        Slider(
          value: shown.clamp(_minMb, _maxMb).toDouble(),
          min: _minMb.toDouble(),
          max: _maxMb.toDouble(),
          divisions: (_maxMb - _minMb) ~/ _stepMb,
          label: size(shown),
          semanticFormatterCallback: (v) => '${l.offlineCapTitle}: ${size(v)}',
          onChanged: (v) => setState(() => _drag = v),
          onChangeEnd: (v) {
            setState(() => _drag = null);
            _update(ref, (c) => c.copyWith(offlineCapMb: v.round()));
          },
        ),
      ],
    );
  }
}

/// «Scarica ora»; only with the automatic offline on.
class OfflineNowTile extends ConsumerStatefulWidget {
  const OfflineNowTile({super.key});

  @override
  ConsumerState<OfflineNowTile> createState() => _OfflineNowTileState();
}

class _OfflineNowTileState extends ConsumerState<OfflineNowTile> {
  bool _starting = false;

  Future<void> _now() async {
    final l = context.l10n;
    if (_starting) return;
    _starting = true;
    try {
      final net = await ref.read(networkProbeProvider).current();
      if (!mounted) return;
      if (!net.online) return showMsg(context, l.offlineNoNetwork);
      if (net.metered && !await showConfirm(context, title: l.offlineMeteredAsk, confirmLabel: l.offlineDownloadNow)) {
        return;
      }
      await ref.read(offlineDownloadNowProvider)();
    } finally {
      _starting = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!ref.watch(settingsProvider.select((s) => s.offlineAuto))) return const SizedBox.shrink();
    return ListTile(leading: const Icon(Icons.download_rounded), title: Text(context.l10n.offlineDownloadNow), onTap: _now);
  }
}

class OfflineUsageTile extends ConsumerStatefulWidget {
  const OfflineUsageTile({super.key});

  @override
  ConsumerState<OfflineUsageTile> createState() => _OfflineUsageTileState();
}

class _OfflineUsageTileState extends ConsumerState<OfflineUsageTile> {
  bool _busy = false;

  Future<void> _clear() async {
    final l = context.l10n;
    if (!await showConfirm(context, title: l.offlineClearAsk, confirmLabel: l.streamCacheClear, destructive: true)) {
      return;
    }
    setState(() => _busy = true);
    try {
      await ref.read(offlineRunnerProvider).halt(); // a download in flight would land after the clear
      await ref.read(offlineStoreProvider).clear();
      if (mounted) showMsg(context, l.offlineCleared);
    } catch (e, st) {
      AppLog.e('offline: clear failed', e, st);
      if (mounted) showMsg(context, l.offlineClearFailed);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final used = ref.watch(offlineStatsProvider).value?.bytes ?? 0;
    return ListTile(
      leading: const Icon(Icons.folder_zip_outlined),
      title: Text(l.offlineRowTitle(formatBytes(used, l.localeName))),
      trailing: TextButton(onPressed: _busy || used == 0 ? null : _clear, child: Text(l.streamCacheClear)),
    );
  }
}
