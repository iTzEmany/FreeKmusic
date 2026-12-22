import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../data/db/app_database.dart' show Track;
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
class CuriosityPanel extends ConsumerStatefulWidget {
  const CuriosityPanel({super.key, required this.track, this.top});

  final Track track;
  final Widget? top;

  @override
  ConsumerState<CuriosityPanel> createState() => _CuriosityPanelState();
}

class _CuriosityPanelState extends ConsumerState<CuriosityPanel> {
  bool _threw = false;

  @override
  void didUpdateWidget(CuriosityPanel old) {
    super.didUpdateWidget(old);
    if (old.track.id != widget.track.id) _threw = false;
  }

  Future<void> _fetch() async {
    final id = widget.track.id;
    setState(() => _threw = false);
    final out = await fetchCuriosity(context, ref, widget.track);
    if (!mounted || id != widget.track.id) return;
    if (out == null) setState(() => _threw = true);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final t = widget.track;
    final muted = Theme.of(context).textTheme.bodyMedium?.copyWith(color: context.cc.textMuted);
    final artist = cleanSearchQuery(t.title, t.artist ?? '').artist;
    final info = ref.watch(artistInfoProvider(artist)).value;
    final search = ref.watch(curiosityProvider(t.id));
    final loading = search.isLoading;
    final outcome = search.value;
    final failed = !loading && (_threw || (outcome != null && (outcome.failed || outcome.limited)));
    final raw = t.curiosities;
    final idx = raw?.lastIndexOf('\n') ?? -1;
    final url = idx > 0 ? raw!.substring(idx + 1) : null;
    final saved = raw != null || info != null;
    final error = PanelState.error(
      title: l.panelServiceDown,
      message: l.curiosityFailedHelp,
      retryLabel: l.retry,
      onRetry: _fetch,
    );
    return PanelPage(
      title: l.fieldCuriosity,
      actions: [
        PanelAction(
          icon: Icons.refresh_rounded,
          label: l.creditsRefresh,
          busy: loading,
          onPressed: _fetch,
        ),
      ],
      body: ListView(
        padding: const EdgeInsets.only(bottom: CcDims.gap16),
        children: [
          if (widget.top != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(CcDims.margin, 0, CcDims.margin, CcDims.gap12),
              child: widget.top,
            ),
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
                onAction: _fetch,
              )
            else
              PanelState.empty(
                icon: Icons.info_outline_rounded,
                title: l.curiosityNone,
                message: l.curiosityNoneHelp,
                actionLabel: l.searchAgain,
                onAction: _fetch,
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
