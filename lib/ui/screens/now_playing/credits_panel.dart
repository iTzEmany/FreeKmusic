import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/app_log.dart';
import '../../../core/online/credits.dart';
import '../../../data/db/app_database.dart' show Track;
import '../../../data/sync/track_meta.dart';
import '../../../l10n/l10n_ext.dart';
import '../../../providers/credits_providers.dart';
import '../../../providers/genre_list_providers.dart';
import '../../../providers/settings_providers.dart';
import '../../theme/tokens.dart';
import '../../widgets/credits_section.dart';
import '../../widgets/panel_shell.dart';
import '../../widgets/skeleton.dart';

/// «Crediti» panel of the playing track: details and people, with loading,
/// empty and failed states. A failed refresh keeps the saved rows.
/// [CreditsPanel.shared] shows what a Jam item's owner sent: no refresh.
class CreditsPanel extends ConsumerWidget {
  const CreditsPanel({super.key, required this._track}) : meta = null;

  const CreditsPanel.shared({super.key, required TrackMeta this.meta}) : _track = null;

  final Track? _track;

  /// The library row; only a local panel has one.
  Track get track => _track!;

  final TrackMeta? meta;

  Widget _people(List<TrackCredit> credits, TrackDetails? details, {Key? key, bool deezerBpm = false}) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: CcDims.margin),
    child: CreditsSection(credits, details, key: key, panel: true, deezerBpm: deezerBpm),
  );

  Widget _shared(BuildContext context, TrackMeta meta) {
    final l = context.l10n;
    final people = CreditsSection.peopleCount(meta.credits);
    return PanelPage(
      title: l.enrichPartCredits,
      subtitle: people > 0 ? l.creditsPeopleCount(people) : null,
      body: ListView(
        padding: const EdgeInsets.only(bottom: CcDims.gap16),
        children: [
          if (CreditsSection.hasContent(meta.credits, meta.details, deezerBpm: true))
            _people(meta.credits, meta.details, deezerBpm: true)
          else
            PanelState.empty(icon: Icons.groups_rounded, title: l.creditsEmpty),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final meta = this.meta;
    if (meta != null) return _shared(context, meta);
    final l = context.l10n;
    final id = track.id;
    final refresh = ref.watch(creditsRefreshProvider(id));
    final busy = refresh == CreditsRefresh.busy;
    void retry() => ref.read(creditsRefreshProvider(id).notifier).refresh();
    final canRefresh = ref.watch(settingsProvider.select((s) => s.creditsDetails));
    ref.listen(trackCreditsProvider(id), (_, next) {
      if (next.hasError && !next.isLoading) {
        AppLog.w('could not read the credits', next.error!, next.stackTrace);
      }
    });
    final async = ref.watch(trackCreditsProvider(id));
    final data = async.value;
    final has = data != null && CreditsSection.hasContent(data.credits, data.details);
    final people = data == null ? 0 : CreditsSection.peopleCount(data.credits);
    final readFailed = data == null && async.hasError;
    final loading = !readFailed && !has && (busy || data == null);
    final genre = ref.watch(genreNamesByTrackProvider.select((all) => all.value?[id]));
    return PanelPage(
      title: l.enrichPartCredits,
      subtitle: people > 0 ? l.creditsPeopleCount(people) : null,
      actions: [
        if (canRefresh)
          PanelAction(
            icon: Icons.refresh_rounded,
            label: l.creditsRefresh,
            busy: busy,
            onPressed: retry,
          ),
      ],
      body: ListView(
        padding: const EdgeInsets.only(bottom: CcDims.gap16),
        children: [
          if (readFailed || refresh == CreditsRefresh.failed)
            PanelState.error(
              title: l.creditsRefreshFailed,
              message: has ? l.creditsKeptHelp : null,
              retryLabel: l.retry,
              onRetry: readFailed ? () => ref.invalidate(trackCreditsProvider(id)) : retry,
            )
          else if (loading) ...[
            PanelState.loading(title: l.creditsLoading),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: CcDims.margin),
              child: Skeleton.card(lines: 4, roles: true, onCard: false),
            ),
          ] else if (!has)
            PanelState.empty(icon: Icons.groups_rounded, title: l.creditsEmpty),
          if (genre != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: CcDims.margin, vertical: CcDims.gap8),
              child: Text('${l.fieldGenre}: ${genre.join(', ')}'),
            ),
          if (has) _people(data.credits, data.details, key: ValueKey(id)),
        ],
      ),
    );
  }
}
