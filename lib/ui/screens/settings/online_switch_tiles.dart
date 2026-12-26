import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../data/settings/settings_store.dart' show AppSettings;
import '../../../l10n/l10n_ext.dart';
import '../../../providers/settings_providers.dart';
import '../../shell/shell_nav.dart';
import '../../theme/tokens.dart';
import 'merged_artists_screen.dart';

/// The data switches of the «Online» page, by their [AppSettings] field.
enum OnlineSwitch { autoEnrich, autoLyrics, autoCuriosities, deezerMeta, acoustId, creditsDetails }

class OnlineSwitchTile extends ConsumerWidget {
  const OnlineSwitchTile(this.kind, {super.key});

  final OnlineSwitch kind;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final (String title, Widget subtitle, bool three, bool Function(AppSettings) value, AppSettings Function(AppSettings, bool) write) =
        switch (kind) {
      OnlineSwitch.autoEnrich => (l.autoEnrich, Text(l.autoEnrichHint), false, (s) => s.autoEnrich,
          (c, v) => c.copyWith(autoEnrich: v)),
      OnlineSwitch.autoLyrics => (l.autoLyrics, Text(l.autoLyricsHint), false, (s) => s.autoLyrics,
          (c, v) => c.copyWith(autoLyrics: v)),
      OnlineSwitch.autoCuriosities => (l.autoCuriosities, Text(l.autoCuriositiesHint), false, (s) => s.autoCuriosities,
          (c, v) => c.copyWith(autoCuriosities: v)),
      OnlineSwitch.deezerMeta => (
          l.deezerMeta,
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l.deezerMetaHint),
              const SizedBox(height: CcDims.gap4),
              Text(l.deezerMetaNote),
            ],
          ),
          true,
          (s) => s.deezerMeta,
          (c, v) => c.copyWith(deezerMeta: v),
        ),
      OnlineSwitch.acoustId => (l.acoustId, Text(l.acoustIdHint), false, (s) => s.acoustId,
          (c, v) => c.copyWith(acoustId: v)),
      OnlineSwitch.creditsDetails => (l.creditsDetails, Text('${l.creditsDetailsHint}\n${l.creditsDetailsNote}'), true,
          (s) => s.creditsDetails, (c, v) => c.copyWith(creditsDetails: v)),
    };
    return SwitchListTile(
      title: Text(title),
      subtitle: subtitle,
      isThreeLine: three,
      value: ref.watch(settingsProvider.select(value)),
      onChanged: (v) => ref.read(settingsProvider.notifier).update((c) => write(c, v)),
    );
  }
}

class MergedArtistsTile extends StatelessWidget {
  const MergedArtistsTile({super.key});

  @override
  Widget build(BuildContext context) => ListTile(
    key: const ValueKey('merged-artists-tile'),
    title: Text(context.l10n.settingsMergedArtists),
    subtitle: Text(context.l10n.settingsMergedArtistsHint),
    trailing: const Icon(Icons.chevron_right),
    onTap: () => ShellNav.open<void>(context, const MergedArtistsScreen()),
  );
}
