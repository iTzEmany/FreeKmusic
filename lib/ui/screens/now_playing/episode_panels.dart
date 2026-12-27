import 'package:flutter/gestures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/podcast/episode_details.dart';
import '../../../core/text/format_utils.dart';
import '../../../data/db/app_database.dart';
import '../../../data/repositories/podcast_repository.dart';
import '../../../data/repositories/track_kinds.dart';
import '../../../l10n/l10n_ext.dart';
import '../../../providers/episode_details_providers.dart';
import '../../../providers/player_streams.dart' show positionProvider;
import '../../../providers/podcast_ops.dart';
import '../../../providers/podcast_providers.dart';
import '../../theme/tokens.dart';
import '../../widgets/action_catalog.dart';
import '../../widgets/panel_shell.dart';
import '../../widgets/show_msg.dart';
import '../radio/radio_station_sheet.dart' show openStationSite;
import 'episode_links.dart';
import 'episode_player.dart';

/// «3 dic 2026», or null without a date.
String? _date(BuildContext context, int? ms) => ms == null
    ? null
    : DateFormat.yMMMd(Localizations.localeOf(context).toString()).format(DateTime.fromMillisecondsSinceEpoch(ms));

String? _minutes(BuildContext context, int? ms) =>
    ms == null || ms <= 0 ? null : context.l10n.durationMinutes((ms / 60000).round());

/// «Episodio»: the description with its links and times. [links]: false outside
/// the open player, where the extras are not asked for.
class EpisodeInfoPanel extends ConsumerWidget {
  const EpisodeInfoPanel({super.key, required this.track, this.links = true, this.header = true});

  final Track track;
  final bool links;

  /// False inside a panel that already draws its own header (the computer's side panel).
  final bool header;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final e = ref.watch(episodeOfTrackProvider(track.id)).value;
    final details = e != null && links ? ref.watch(episodeDetailsProvider(e.id)).value : null;
    final theme = Theme.of(context).textTheme;
    final muted = theme.bodySmall?.copyWith(color: context.cc.textMuted);
    final text = e?.description?.trim() ?? '';
    final page = e?.link?.trim();
    final web = page != null && isHttpAddress(page);
    final length = e?.durationMs ?? track.durationMs;
    final facts = [?_date(context, e?.publishedAt), ?_minutes(context, length)];
    final webButton = !web
        ? null
        : FilledButton.tonalIcon(
            onPressed: () => openStationSite(context, page),
            icon: const Icon(Icons.public_rounded, size: 20),
            label: Text(l.episodeWebPage),
          );
    return PanelPage(
      title: header ? l.panelEpisode : null,
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(CcDims.margin, 0, CcDims.margin, CcDims.margin),
        child: SizedBox(
          width: double.infinity,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: CcDims.gap12,
            children: text.isEmpty
                ? [
                    Text(l.episodeNoDescription, style: theme.titleMedium),
                    Text(l.episodeNoDescriptionHint, style: theme.bodyMedium?.copyWith(color: context.cc.textMuted)),
                    ?webButton,
                    const SizedBox(height: CcDims.gap8),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(track.artist ?? '', style: theme.titleSmall),
                        Text(
                          [
                            ...facts,
                            isRemoteEpisodePath(track.path) ? l.episodeStreaming : l.podcastStateDownloaded,
                          ].join(', '),
                          style: muted,
                        ),
                      ],
                    ),
                  ]
                : [
                    Text(track.title, style: theme.titleSmall),
                    Text([?track.artist, ...facts].join(', '), style: muted),
                    EpisodeDescription(
                      parts: episodeTextParts(
                        text,
                        details?.links ?? const [],
                        duration: length > 0 ? Duration(milliseconds: length) : null,
                      ),
                    ),
                  ],
          ),
        ),
      ),
    );
  }
}

/// The description: links open, times seek (with «Annulla»). Always plain text.
class EpisodeDescription extends ConsumerStatefulWidget {
  const EpisodeDescription({super.key, required this.parts});

  final List<EpisodeTextPart> parts;

  @override
  ConsumerState<EpisodeDescription> createState() => _EpisodeDescriptionState();
}

class _EpisodeDescriptionState extends ConsumerState<EpisodeDescription> {
  final _taps = <TapGestureRecognizer>[];

  void _drop() {
    for (final t in _taps) {
      t.dispose();
    }
    _taps.clear();
  }

  @override
  void dispose() {
    _drop();
    super.dispose();
  }

  TapGestureRecognizer _on(VoidCallback run) {
    final t = TapGestureRecognizer()..onTap = run;
    _taps.add(t);
    return t;
  }

  @override
  Widget build(BuildContext context) {
    _drop();
    final cc = context.cc;
    final link = TextStyle(color: cc.accentText, fontWeight: FontWeight.w700, decoration: TextDecoration.underline);
    final time = TextStyle(color: cc.text, fontWeight: FontWeight.w800, backgroundColor: cc.surface2);
    return Text.rich(
      TextSpan(
        children: [
          for (final p in widget.parts)
            if (p.url case final url?)
              TextSpan(text: p.text, style: link, recognizer: _on(() => openStationSite(context, url)))
            else if (p.time case final at?)
              TextSpan(text: p.text, style: time, recognizer: _on(() => episodeJump(context, ref, at, undo: true)))
            else
              TextSpan(text: p.text),
        ],
      ),
      style: Theme.of(context).textTheme.bodyMedium?.copyWith(height: 1.55),
    );
  }
}

/// «Capitoli»: a tap goes there.
class ChaptersPanel extends ConsumerWidget {
  const ChaptersPanel({super.key, required this.track});

  final Track track;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final chapters = watchChapters(ref, track.id);
    // The chapter playing and the minutes left in it: not every position tick.
    final (at, left) = ref.watch(
      positionProvider.select((p) {
        final now = p.value ?? Duration.zero;
        final i = chapterIndexAt(chapters, now);
        final end = i + 1 < chapters.length ? chapters[i + 1].start : Duration(milliseconds: track.durationMs);
        return (i, i < 0 || end <= now ? 0 : ((end - now).inSeconds / 60).round());
      }),
    );
    return PanelPage(
      title: l.panelChapters,
      body: ListView.builder(
        itemCount: chapters.length,
        itemBuilder: (context, i) => _Row(
          selected: i == at,
          lead: Text(
            formatDuration(chapters[i].start.inMilliseconds),
            style: Theme.of(context).textTheme.labelMedium,
          ),
          title: chapterName(context, chapters, i),
          subtitle: i != at || left <= 0 ? null : l.chapterPlaying(l.durationMinutes(left)),
          onTap: () => episodeJump(context, ref, chapters[i].start),
          trailing: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: CcDims.gap12),
              child: Icon(i == at ? Icons.equalizer_rounded : Icons.play_arrow_rounded),
            ),
          ],
        ),
      ),
    );
  }
}

/// «Altri episodi» of the podcast: the next one first, then the older ones,
/// then the other newer ones.
List<EpisodeRow> otherEpisodes(List<EpisodeRow> rows, int currentId) {
  final at = rows.indexWhere((r) => r.episode.id == currentId);
  if (at < 0) return rows;
  // [rows] is newest first: the next one sits just above.
  return [
    if (at > 0) rows[at - 1],
    ...rows.skip(at + 1),
    for (var i = at - 2; i >= 0; i--) rows[i],
  ];
}

class OtherEpisodesPanel extends ConsumerWidget {
  const OtherEpisodesPanel({super.key, required this.track});

  final Track track;

  Future<void> _play(BuildContext context, WidgetRef ref, int episodeId) async {
    final ok = await ref.read(podcastOpsProvider).playStreamed(episodeId);
    if (!ok && context.mounted) showMsg(context, context.l10n.podcastStreamUnavailable);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final current = ref.watch(episodeOfTrackProvider(track.id)).value;
    if (current == null) {
      return PanelPage(
        title: l.panelOtherEpisodes,
        body: PanelState.empty(icon: Icons.podcasts_rounded, title: l.podcastNoEpisodes),
      );
    }
    final podcast = ref.watch(podcastProvider(current.podcastId)).value;
    final all = ref.watch(podcastEpisodesProvider(current.podcastId)).value ?? const <EpisodeRow>[];
    final rows = otherEpisodes(all, current.id);
    final next = all.indexWhere((r) => r.episode.id == current.id) > 0 ? rows.first.episode.id : null;
    return PanelPage(
      title: l.panelOtherEpisodes,
      // Lazy: a podcast may have hundreds.
      body: ListView.builder(
        itemCount: rows.length + 1,
        itemBuilder: (context, i) {
          if (i == rows.length) {
            return ListTile(
              leading: const Icon(Icons.chevron_right_rounded),
              title: Text(l.goToPodcast),
              textColor: context.cc.accentText,
              iconColor: context.cc.accentText,
              onTap: () => ref.read(episodeLinksProvider).openPodcast(context, ref, current.podcastId),
            );
          }
          final r = rows[i];
          final e = r.episode;
          final resume = r.track?.resumePositionMs;
          return _Row(
            title: e.title,
            subtitle: [
              if (e.id == next) l.episodeNext,
              ?_date(context, e.publishedAt),
              if (e.id != next) ?_minutes(context, e.durationMs),
              if (e.played)
                l.podcastStateHeard
              else if (resume != null && r.track!.durationMs > resume)
                l.podcastStateRemaining(etaLabel(l, Duration(milliseconds: r.track!.durationMs - resume))),
            ].join(', '),
            onTap: () => _play(context, ref, e.id),
            trailing: [
              IconButton(
                tooltip: l.play,
                icon: const Icon(Icons.play_arrow_rounded),
                onPressed: () => _play(context, ref, e.id),
              ),
              if (podcast != null)
                Builder(
                  builder: (button) => IconButton(
                    tooltip: l.moreActions,
                    icon: Icon(CatalogAction.more.icon),
                    onPressed: () => ref.read(episodeLinksProvider).actions(button, ref, r, podcast),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({
    required this.title,
    required this.onTap,
    required this.trailing,
    this.lead,
    this.subtitle,
    this.selected = false,
  });

  final Widget? lead;
  final String title;
  final String? subtitle;
  final bool selected;
  final VoidCallback onTap;
  final List<Widget> trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    return Semantics(
      selected: selected,
      child: Material(
        color: selected ? context.cc.surface2 : Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 64),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(CcDims.gap16, CcDims.gap8, CcDims.gap4, CcDims.gap8),
              child: Row(
                children: [
                  if (lead != null)
                    ConstrainedBox(
                      constraints: const BoxConstraints(minWidth: CcDims.gap48),
                      child: Padding(padding: const EdgeInsets.only(right: CcDims.gap8), child: lead),
                    ),
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title, maxLines: 2, overflow: TextOverflow.ellipsis, style: theme.titleSmall),
                        if (subtitle != null && subtitle!.isNotEmpty)
                          Text(subtitle!, style: theme.bodySmall?.copyWith(color: context.cc.textMuted)),
                      ],
                    ),
                  ),
                  ...trailing,
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
