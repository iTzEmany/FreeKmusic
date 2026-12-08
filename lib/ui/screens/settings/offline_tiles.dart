import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/app_log.dart';
import '../../../data/settings/settings_store.dart' show AppSettings, OfflineList;
import '../../../l10n/l10n_ext.dart';
import '../../../providers/offline_providers.dart';
import '../../../providers/offline_ui_providers.dart';
import '../../../providers/settings_providers.dart';
import '../../../providers/shuffle_plus_providers.dart' show networkProbeProvider;
import '../../widgets/confirm.dart';
import '../../../core/text/format_utils.dart';
import '../../widgets/show_msg.dart';

const _minMb = 256, _maxMb = 32768, _stepMb = 256;

/// «Offline automatico» (D-790): the switch, the lists, the cap, «Scarica ora» and the «Offline · N GB» row with «Svuota».
class OfflineTiles extends ConsumerStatefulWidget {
  const OfflineTiles({super.key});

  @override
  ConsumerState<OfflineTiles> createState() => _OfflineTilesState();
}

class _OfflineTilesState extends ConsumerState<OfflineTiles> {
  double? _drag;
  bool _busy = false, _starting = false;

  void _update(AppSettings Function(AppSettings) f) => ref.read(settingsProvider.notifier).update(f);

  void _switch(bool on) {
    final first = on && !ref.read(settingsProvider).offlineBatteryNoticeSeen;
    _update((c) => c.copyWith(offlineAuto: on, offlineBatteryNoticeSeen: first ? true : null));
    if (first) showMsg(context, context.l10n.offlineBatteryNotice);
  }

  void _list(OfflineList name, bool on) => _update((c) {
    final l = c.offlineLists.where((e) => e != name).toList();
    return c.copyWith(offlineLists: [...l, if (on) name]);
  });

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
    final l = context.l10n;
    final locale = l.localeName;
    final s = ref.watch(settingsProvider);
    final used = ref.watch(offlineStatsProvider).value?.bytes ?? 0;
    final shown = _drag ?? s.offlineCapMb.toDouble();
    String size(num mb) => formatBytes(mb.round() * 1024 * 1024, locale);
    return Column(
      children: [
        SwitchListTile(
          secondary: const Icon(Icons.offline_pin_outlined),
          title: Text(l.offlineAutoTitle),
          subtitle: Text(l.offlineAutoSub),
          value: s.offlineAuto,
          onChanged: _switch,
        ),
        if (s.offlineAuto) ...[
          for (final (name, label) in [
            (OfflineList.favorites, l.offlineListFavorites),
            (OfflineList.daylist, l.offlineListDaylist),
            (OfflineList.recent, l.offlineListRecent),
          ])
            CheckboxListTile(
              title: Text(label),
              value: s.offlineLists.contains(name),
              onChanged: (v) => _list(name, v ?? false),
            ),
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
              _update((c) => c.copyWith(offlineCapMb: v.round()));
            },
          ),
          ListTile(leading: const Icon(Icons.download_rounded), title: Text(l.offlineDownloadNow), onTap: _now),
        ],
        ListTile(
          leading: const Icon(Icons.folder_zip_outlined),
          title: Text(l.offlineRowTitle(formatBytes(used, locale))),
          trailing: TextButton(onPressed: _busy || used == 0 ? null : _clear, child: Text(l.streamCacheClear)),
        ),
      ],
    );
  }
}
