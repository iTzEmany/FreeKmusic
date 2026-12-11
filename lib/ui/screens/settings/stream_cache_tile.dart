import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/l10n_ext.dart';
import '../../../providers/settings_providers.dart';
import '../../../providers/stream_providers.dart';
import '../../../core/text/format_utils.dart';

const _minMb = 256, _maxMb = 8192, _stepMb = 256;

/// Slider for the streaming cache size, and its used space («Svuota» is in Memoria).
class StreamCacheTile extends ConsumerStatefulWidget {
  const StreamCacheTile({super.key});

  @override
  ConsumerState<StreamCacheTile> createState() => _StreamCacheTileState();
}

class _StreamCacheTileState extends ConsumerState<StreamCacheTile> {
  double? _drag;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final locale = l.localeName;
    final mb = ref.watch(settingsProvider.select((s) => s.streamCacheMb));
    final used = ref.watch(streamCacheUsedProvider).value ?? 0;
    final shown = (_drag ?? mb.toDouble());
    return Column(
      children: [
        ListTile(
          leading: const Icon(Icons.cloud_download_outlined),
          title: Text(l.streamCacheTitle),
          subtitle: Text(l.streamCacheUsage(
            formatBytes(used, locale),
            formatBytes(shown.round() * 1024 * 1024, locale),
          )),
        ),
        Slider(
          value: shown,
          min: _minMb.toDouble(),
          max: _maxMb.toDouble(),
          divisions: (_maxMb - _minMb) ~/ _stepMb,
          label: formatBytes(shown.round() * 1024 * 1024, locale),
          semanticFormatterCallback: (v) => formatBytes(v.round() * 1024 * 1024, locale),
          onChanged: (v) => setState(() => _drag = v),
          onChangeEnd: (v) {
            setState(() => _drag = null);
            ref.read(settingsProvider.notifier).update((c) => c.copyWith(streamCacheMb: v.round()));
          },
        ),
      ],
    );
  }
}
