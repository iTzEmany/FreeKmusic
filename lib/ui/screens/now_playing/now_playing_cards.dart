import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/app_log.dart';
import '../../../data/db/app_database.dart';
import '../../../l10n/app_localizations.dart' show AppLocalizations;
import '../../../l10n/l10n_ext.dart';
import '../../../providers/curiosity_provider.dart';
import '../../../providers/database_providers.dart';
import '../../../providers/player_providers.dart';
import '../../../providers/player_streams.dart' show ShadowWait, shadowWaitProvider;
import '../../../services/online/search/query_cleaner.dart';
import '../../theme/tokens.dart';
import '../../widgets/panel_shell.dart';
import '../../widgets/skeleton.dart';
import 'panel_ids.dart';
import 'now_playing_curiosity.dart';
import 'proposal_card.dart' show CoverLine;
import '../../widgets/show_msg.dart';

export 'now_playing_curiosity.dart' show wikiLangOf;

part 'stream_cards_wait.dart';

/// The titled rounded card of the player (the Jam reuses it for its text cards).
class NpCard extends StatelessWidget {
  const NpCard({
    super.key,
    required this.title,
    required this.child,
    this.onTap,
  });

  final String title;
  final Widget child;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final cc = context.cc;
    return Material(
      color: cc.surface1,
      borderRadius: BorderRadius.circular(CcDims.rCard),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(CcDims.gap16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: CcDims.gap12),
              child,
            ],
          ),
        ),
      ),
    );
  }
}

/// Wikipedia trivia about the song and about the artist, fetched only on an
/// explicit tap. The song's lives on the track, the artist's is shared by all
/// the tracks of that artist.
class InfoCard extends ConsumerStatefulWidget {
  const InfoCard({super.key, required this.track});

  final Track track;

  @override
  ConsumerState<InfoCard> createState() => _InfoCardState();
}

class _InfoCardState extends ConsumerState<InfoCard> {
  Future<void> _fetch() async {
    final l = context.l10n;
    final out = await fetchCuriosity(context, ref, widget.track);
    if (!mounted) return;
    final down = out == null || out.limited || out.failed;
    if (down || out.nothing) {
      showMsg(context, down ? l.serviceUnavailable : l.noResults);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cc = context.cc;
    final t = widget.track;
    final cleaned = cleanSearchQuery(t.title, t.artist ?? '');
    final artistInfo = ref.watch(artistInfoProvider(cleaned.artist)).value;
    final raw = t.curiosities;
    final search = ref.watch(curiosityProvider(t.id));
    final loading = search.isLoading;
    final outcome = search.value;
    final searched = outcome != null;
    final spinner = const SizedBox(
      width: 20,
      height: 20,
      child: CircularProgressIndicator(strokeWidth: 2),
    );
    if (raw == null && artistInfo == null && !searched) {
      return NpCard(
        title: l.fieldCuriosity,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CoverLine(trackId: t.id),
            loading
                ? spinner
                : OutlinedButton(
                    style: curiosityButtonStyle,
                    onPressed: _fetch,
                    child: Text(l.searchCuriosity),
                  ),
          ],
        ),
      );
    }
    final muted = Theme.of(context).textTheme.bodyMedium
        ?.copyWith(color: cc.textMuted);
    final idx = raw?.lastIndexOf('\n') ?? -1;
    Widget heading(String text) => Text(
      text,
      style: Theme.of(context).textTheme.labelLarge?.copyWith(color: cc.accentSoft),
    );
    return NpCard(
      title: l.fieldCuriosity,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CoverLine(trackId: t.id),
          if (raw != null)
            CuriosityText(
              heading: heading(l.curiositySong),
              text: idx > 0 ? raw.substring(0, idx) : raw,
              url: idx > 0 ? raw.substring(idx + 1) : null,
              lang: wikiLangOf(idx > 0 ? raw.substring(idx + 1) : null),
            )
          else
            Text(
              (outcome?.songLimited ?? false)
                  ? l.serviceUnavailable
                  : l.curiosityNoSong,
              key: const ValueKey('curiosity-no-song'),
              style: muted,
            ),
          const SizedBox(height: CcDims.gap16),
          if (artistInfo != null)
            CuriosityText(
              heading: heading(l.curiosityArtist),
              text: artistInfo.body,
              url: artistInfo.sourceUrl,
              lang: artistInfo.lang,
            )
          else
            Text(
              cleaned.artist.isEmpty
                  ? l.unknownArtist
                  : (outcome?.artistLimited ?? false)
                  ? l.serviceUnavailable
                  : l.curiosityNoArtist,
              key: const ValueKey('curiosity-no-artist'),
              style: muted,
            ),
          const SizedBox(height: CcDims.gap4),
          Align(
            alignment: Alignment.centerLeft,
            child: loading
                ? Padding(
                    padding: const EdgeInsets.all(CcDims.gap8),
                    child: spinner,
                  )
                : TextButton(style: curiosityButtonStyle, onPressed: _fetch, child: Text(l.retry)),
          ),
        ],
      ),
    );
  }
}

/// Height of one line of [style] at the user's text scale.
double _lineOf(BuildContext context, TextStyle? style) {
  final p = TextPainter(
    text: TextSpan(text: 'A', style: style),
    textDirection: TextDirection.ltr,
    textScaler: MediaQuery.textScalerOf(context),
  )..layout();
  final h = p.height;
  p.dispose();
  return h;
}
