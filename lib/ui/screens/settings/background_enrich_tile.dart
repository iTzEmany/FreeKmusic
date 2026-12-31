import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:material_ui/material_ui.dart';

import '../../../l10n/l10n_ext.dart';
import '../../../providers/enrich_completer_providers.dart';
import '../../../providers/online_providers.dart' show autoParts;
import '../../../providers/settings_providers.dart';

/// «Continua in background» (D-1556), with the last run away from the app.
class BackgroundEnrichTile extends ConsumerWidget {
  const BackgroundEnrichTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final (on, any) = ref.watch(settingsProvider.select((s) => (s.backgroundEnrich, autoParts(s).isNotEmpty)));
    final last = ref.watch(backgroundRunProvider);
    return SwitchListTile(
      title: Text(l.backgroundEnrich),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l.backgroundEnrichHint),
          Text(
            last == null
                ? l.backgroundEnrichNever
                : l.backgroundEnrichLast(DateFormat.yMMMd(l.localeName).add_Hm().format(last.at), last.songs),
          ),
        ],
      ),
      isThreeLine: true,
      value: on,
      onChanged: any ? (v) => ref.read(settingsProvider.notifier).update((c) => c.copyWith(backgroundEnrich: v)) : null,
    );
  }
}
