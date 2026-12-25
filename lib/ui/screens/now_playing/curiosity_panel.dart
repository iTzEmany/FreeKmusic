import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../data/db/app_database.dart' show Track;
import '../../../data/sync/track_meta.dart';
import '../../../l10n/l10n_ext.dart';
import '../../../providers/curiosity_provider.dart';
import '../../../providers/database_providers.dart';
import '../../../services/online/search/query_cleaner.dart';
import '../../theme/tokens.dart';
import '../../widgets/panel_shell.dart';
import 'now_playing_curiosity.dart';
import 'proposal_card.dart' show CoverLine;

/// «Curiosità» panel: [top] (the player's proposal), then the saved trivia about
/// the song and the artist, or why there is none. Searches only on a tap.
/// [CuriosityPanel.shared] shows what a Jam item's owner sent: no search.
class CuriosityPanel extends ConsumerWidget {
  const CuriosityPanel({super.key, required this._track, this.top}) : meta = null;

  const CuriosityPanel.shared({super.key, required TrackMeta this.meta, this.top}) : _track = null;

  final Track? _track;

  /// The library row; only a local panel has one.
  Track get track => _track!;

  final TrackMeta? meta;
  final Widget? top;

  Widget _shared(BuildContext context, String? raw) {
    final l = context.l10n;
    // «text\nurl»; it comes from a peer, so only a real address counts as the source.
    final idx = raw?.lastIndexOf('\n') ?? -1;
    final url = idx > 0 && raw!.substring(idx + 1).startsWith('http') ? raw.substring(idx + 1) : null;
    return PanelPage(
      title: l.fieldCuriosity,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(CcDims.margin, 0, CcDims.margin, CcDims.gap16),
        children: [
          ?top,
          if (raw == null || raw.isEmpty)
            PanelState.empty(icon: Icons.info_outline_rounded, title: l.curiosityNoSong)
          else
            CuriosityText(
              key: ValueKey(raw),
              heading: PanelSection(title: l.curiositySong),
              text: url == null ? raw : raw.substring(0, idx),
              url: url,
              lang: wikiLangOf(url),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final meta = this.meta;
    if (meta != null) return _shared(context, meta.curiosities);
    final l = context.l10n;
    final t = track;
    void fetch() => fetchCuriosity(context, ref, t);
    final muted = Theme.of(context).textTheme.bodyMedium?.copyWith(color: context.cc.textMuted);
    final artist = cleanSearchQuery(t.title, t.artist ?? '').artist;
    final info = ref.watch(artistInfoProvider(artist)).value;
    final search = ref.watch(curiosityProvider(t.id));
    final loading = search.isLoading;
    final outcome = search.value;
    final failed = !loading && (search.hasError || (outcome != null && (outcome.failed || outcome.limited)));
    final raw = t.curiosities;
    final idx = raw?.lastIndexOf('\n') ?? -1;
    final url = idx > 0 ? raw!.substring(idx + 1) : null;
    final saved = raw != null || info != null;
    final error = PanelState.error(
      title: l.panelServiceDown,
      message: l.curiosityFailedHelp,
      retryLabel: l.retry,
      onRetry: fetch,
    );
    return PanelPage(
      title: l.fieldCuriosity,
      actions: [
        PanelAction(
          icon: Icons.refresh_rounded,
          label: l.creditsRefresh,
          busy: loading,
          onPressed: fetch,
        ),
      ],
      body: ListView(
        padding: const EdgeInsets.only(bottom: CcDims.gap16),
        children: [
          if (top != null)
            // The proposal brings its own bottom gap, and none when there is no proposal.
            Padding(padding: const EdgeInsets.symmetric(horizontal: CcDims.margin), child: top),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: CcDims.margin),
            child: CoverLine(trackId: t.id),
          ),
          if (failed) error,
          if (!saved && !failed)
            if (loading)
              PanelState.loading(title: l.curiositySearching)
            else if (outcome == null)
              PanelState.empty(
                icon: Icons.lightbulb_outline_rounded,
                title: l.curiosityNever,
                message: l.curiosityNeverHelp,
                actionLabel: l.searchCuriosity,
                actionIcon: Icons.search_rounded,
                onAction: fetch,
              )
            else
              PanelState.empty(
                icon: Icons.info_outline_rounded,
                title: l.curiosityNone,
                message: l.curiosityNoneHelp,
                actionLabel: l.searchAgain,
                actionIcon: Icons.refresh_rounded,
                actionOutlined: true,
                onAction: fetch,
              ),
          if (saved)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: CcDims.margin),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: CcDims.gap16,
                children: [
                  if (raw != null)
                    CuriosityText(
                      key: ValueKey('song-${t.id}'),
                      heading: PanelSection(title: l.curiositySong),
                      text: idx > 0 ? raw.substring(0, idx) : raw,
                      url: url,
                      lang: wikiLangOf(url),
                    )
                  else
                    Text(l.curiosityNoSong, key: const ValueKey('curiosity-no-song'), style: muted),
                  if (info != null)
                    CuriosityText(
                      key: ValueKey('artist-$artist'),
                      heading: PanelSection(title: l.curiosityArtist),
                      text: info.body,
                      url: info.sourceUrl,
                      lang: info.lang,
                    )
                  else
                    Text(
                      artist.isEmpty ? l.unknownArtist : l.curiosityNoArtist,
                      key: const ValueKey('curiosity-no-artist'),
                      style: muted,
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
