import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/app_log.dart';
import '../../../data/db/app_database.dart';
import '../../../l10n/app_localizations.dart' show AppLocalizations;
import '../../../l10n/l10n_ext.dart';
import '../../../providers/curiosity_provider.dart';
import '../../../providers/database_providers.dart';
import '../../../providers/player_providers.dart';
import '../../../providers/player_streams.dart' show ShadowWait, audioHandlerProvider, currentTrackProvider, positionProvider, queueProvider, shadowWaitProvider;
import '../../../providers/settings_providers.dart';
import '../../../providers/translation_providers.dart';
import '../../../core/text/lrc_parser.dart';
import '../../../services/lyrics/lyrics_translator.dart';
import '../../../services/online/search/query_cleaner.dart';
import '../../theme/tokens.dart';
import '../../widgets/skeleton.dart';
import '../lyrics/lyrics_screen.dart';
import '../../../services/lyrics/lyrics_shown.dart' show lyricsAsShown;
import '../lyrics/lyrics_translate_flow.dart';
import 'proposal_card.dart' show CoverLine;
import 'queue_sheet.dart';
import '../../widgets/track_art.dart';
import '../../widgets/show_msg.dart';

part 'now_playing_curiosity.dart';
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

void _openLyrics(BuildContext context) => Navigator.of(
  context,
  rootNavigator: true,
).push(MaterialPageRoute<void>(builder: (_) => const LyricsScreen()));

/// Five lines around the current one; tap opens the full lyrics.
class LyricsCard extends ConsumerWidget {
  const LyricsCard({super.key, required this.track});

  final Track track;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final cc = context.cc;
    final theme = Theme.of(context).textTheme;
    final shown = lyricsAsShown(track, ref.watch(unsyncedLyricsProvider));
    final synced = shown.lyricsSynced;
    final lines = synced == null ? const <LrcLine>[] : parseLrc(synced);
    Widget body;
    if (lines.isNotEmpty) {
      body = _SyncedLines(lines: lines);
    } else if (shown.lyricsPlain != null) {
      body = Text(
        shown.lyricsPlain!,
        maxLines: 5,
        overflow: TextOverflow.ellipsis,
        strutStyle: _lyricsStrut(theme),
        style: _lyricsStyle(theme),
      );
    } else {
      // Wrap, not Row: long locales at large text put the button under the note.
      body = Wrap(
        spacing: CcDims.gap12,
        runSpacing: CcDims.gap8,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(
            l.noLyrics,
            style: theme.bodyMedium?.copyWith(color: cc.textMuted),
          ),
          OutlinedButton(
            onPressed: () => _openLyrics(context),
            child: Text(l.searchLyrics),
          ),
        ],
      );
    }
    return NpCard(
      title: l.lyrics,
      onTap: () => _openLyrics(context),
      // Fixed 5-line body: the cards below never jump (F-58, D-161).
      child: SizedBox(
        height: _lyricsRowHeight(context) * 5,
        child: Align(alignment: Alignment.topLeft, child: body),
      ),
    );
  }
}

const _lyricsLineHeight = 1.5;

/// One line (strut height) plus 2 dp of air above and below.
double _lyricsRowHeight(BuildContext context) =>
    MediaQuery.textScalerOf(context)
            .scale(_lyricsFontSize(Theme.of(context).textTheme)) *
        _lyricsLineHeight +
    4;

double _lyricsFontSize(TextTheme t) => t.bodyLarge?.fontSize ?? 16;

TextStyle? _lyricsStyle(TextTheme t) =>
    t.bodyLarge?.copyWith(height: _lyricsLineHeight);

// Forced strut: every line is exactly as tall, whatever glyph (note) it holds.
StrutStyle _lyricsStrut(TextTheme t) => StrutStyle(
  fontSize: _lyricsFontSize(t),
  height: _lyricsLineHeight,
  forceStrutHeight: true,
);

class _SyncedLines extends ConsumerWidget {
  const _SyncedLines({required this.lines});

  final List<LrcLine> lines;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cc = context.cc;
    // Only rebuilds when the current line changes, not on every tick.
    final index = ref.watch(
      positionProvider.select(
        (p) => currentLrcIndex(lines, p.value ?? Duration.zero),
      ),
    );
    final center = index < 0 ? 0 : index;
    // Near the end the window moves back instead of getting shorter.
    final from = (center - 2).clamp(0, math.max(0, lines.length - 5)).toInt();
    final to = (from + 5).clamp(0, lines.length);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = from; i < to; i++)
          SizedBox(
            height: _lyricsRowHeight(context),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                lines[i].text.isEmpty ? '♪' : lines[i].text,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                strutStyle: _lyricsStrut(Theme.of(context).textTheme),
                style: _lyricsStyle(Theme.of(context).textTheme)?.copyWith(
                  fontWeight: i == index ? FontWeight.w700 : FontWeight.w500,
                  color: i == index ? cc.text : cc.textMuted,
                ),
              ),
            ),
          ),
      ],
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
    final out = await ref
        .read(curiosityProvider(widget.track.id).notifier)
        .fetch(widget.track);
    if (!mounted) return;
    if (out.limited || out.failed || out.nothing) {
      showMsg(
        context,
        out.limited || out.failed ? l.serviceUnavailable : l.noResults,
      );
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
    return NpCard(
      title: l.fieldCuriosity,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CoverLine(trackId: t.id),
          if (raw != null)
            _CuriosityText(
              heading: l.curiositySong,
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
            _CuriosityText(
              heading: l.curiosityArtist,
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
                : TextButton(onPressed: _fetch, child: Text(l.retry)),
          ),
        ],
      ),
    );
  }
}

/// `it` for `https://it.wikipedia.org/wiki/…`; null when it cannot be told.
String? wikiLangOf(String? url) {
  final host = url == null ? null : Uri.tryParse(url.trim())?.host;
  final m = host == null
      ? null
      : RegExp(r'^([a-z-]+)\.wikipedia\.org$').firstMatch(host);
  return m?.group(1);
}
class UpNextCard extends ConsumerWidget {
  const UpNextCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final cc = context.cc;
    final theme = Theme.of(context).textTheme;
    final queue = ref.watch(queueProvider).value ?? const <Track>[];
    ref.watch(currentTrackProvider.select((t) => t.value?.id));
    final at = ref.read(audioHandlerProvider).currentIndex;
    final next = at < 0 ? const <Track>[] : queue.skip(at + 1).take(3).toList();
    return NpCard(
      title: l.upNext,
      onTap: () => showQueueSheet(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (next.isEmpty)
            Text(
              l.emptyQueue,
              style: theme.bodyMedium?.copyWith(color: cc.textMuted),
            ),
          for (final t in next)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: CcDims.gap4),
              child: Row(
                children: [
                  TrackArt(track: t, size: 40),
                  const SizedBox(width: CcDims.gap12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          t.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.bodyLarge,
                        ),
                        Text(
                          t.artist ?? l.unknownArtist,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.bodyMedium,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: CcDims.gap4),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: () => showQueueSheet(context),
              child: Text(l.openQueue),
            ),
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

/// Height of the «Aggiorna» button row of `CreditsCard` (a 48 dp tap target).
const creditsRefreshHeight = 48.0;
