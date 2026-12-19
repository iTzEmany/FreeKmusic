import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/clock.dart';
import '../../../core/constants.dart';
import '../../../l10n/l10n_ext.dart';
import '../../../providers/history_providers.dart';
import '../../../providers/library_providers.dart';
import '../../../providers/player_providers.dart';
import '../../../providers/player_streams.dart' show PlayContext;
import '../../shell/shell_nav.dart';
import '../../theme/tokens.dart';
import '../../widgets/cover_image.dart';
import '../../widgets/section_header.dart';
import '../library/album_detail_screen.dart';
import '../releases/top_artists_card.dart';
import 'highlights_month.dart';
import 'highlights_top.dart';
import 'home_row.dart';

/// Highlights at the bottom of the Home: the month, most played, artists, a
/// year ago and albums to rediscover. Each shows only when it has something to say.
class HomeBottomRows extends ConsumerWidget {
  const HomeBottomRows({super.key, this.wide = false});

  /// Desktop: month and ranking side by side, the rest in columns below.
  final bool wide;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final rediscover = ref.watch(rediscoverAlbumsProvider);
    final redo = [
      if (rediscover.isNotEmpty) ...[
        HomeBlock(
          header: SectionHeader(l.homeRediscover),
          children: [
            for (final a in rediscover)
              HomeRow(
                cover: CoverImage(coverKey: a.coverKey, size: kHomeCover),
                title: a.title ?? l.unknownAlbum,
                subtitle: a.variousArtists
                    ? l.variousArtists
                    : (a.artist ?? l.unknownArtist),
                onTap: () =>
                    ShellNav.open<void>(context, AlbumDetailScreen(album: a)),
              ),
          ],
        ),
      ],
    ];
    final rest = [
      const _YearAgoBlock(),
      ...redo,
      if (kEnableYoutube) const TopArtistsCard(),
    ];
    const lead = [HighlightsMonth(), HighlightsTop(), HighlightsArtists()];
    if (!wide) return Column(children: [...lead, ...rest]);
    // Desktop: the month and the ranking side by side (7 + 5), the rest below;
    // both are hidden together under ten listens in the month.
    final hasMonth = monthStats(ref) != null;
    return Column(
      children: [
        if (hasMonth)
          const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 7,
                child: Column(children: [HighlightsMonth(), HighlightsArtists()]),
              ),
              SizedBox(width: CcDims.gap32),
              Expanded(flex: 5, child: HighlightsTop()),
            ],
          ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final (i, c) in [
              [const _YearAgoBlock()],
              redo,
              [if (kEnableYoutube) const TopArtistsCard()],
            ].indexed) ...[
              if (i > 0) const SizedBox(width: CcDims.gap32),
              Expanded(child: Column(children: c)),
            ],
          ],
        ),
      ],
    );
  }
}

/// «1 anno fa», «2 anni fa»…: what was played around today in past years.
/// Shows only when there is a group; the header action plays it in order.
class _YearAgoBlock extends ConsumerStatefulWidget {
  const _YearAgoBlock();

  @override
  ConsumerState<_YearAgoBlock> createState() => _YearAgoBlockState();
}

class _YearAgoBlockState extends ConsumerState<_YearAgoBlock> {
  Timer? _midnight;

  @override
  void initState() {
    super.initState();
    _arm();
  }

  /// Rebuilds at the next local midnight so the day (the provider key) renews on a Home left open.
  void _arm() {
    final today = yearAgoToday();
    _midnight = Timer(DateTime(today.year, today.month, today.day + 1).difference(DateTime.fromMillisecondsSinceEpoch(nowMs())), () {
      if (!mounted) return;
      setState(() {});
      _arm();
    });
  }

  @override
  void dispose() {
    _midnight?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final groups = ref.watch(yearAgoProvider(yearAgoToday())).value;
    if (groups == null || groups.isEmpty) return const SizedBox.shrink();
    final ctrl = ref.read(playerControllerProvider);
    return Column(
      children: [
        for (final g in groups)
          HomeBlock(
            header: SectionHeader(
              l.homeYearsAgo(g.yearsAgo),
              actionLabel: l.play,
              actionSemantics: l.homeYearsAgoPlay(g.yearsAgo),
              onAction: () => ctrl.playFromList(
                g.tracks,
                0,
                context: const PlayContext(PlayContextKind.library),
              ),
            ),
            children: [
              for (var i = 0; i < math.min(3, g.tracks.length); i++)
                HomeRow(
                  cover: CoverImage(
                    coverKey: g.tracks[i].coverKey,
                    size: kHomeCover,
                  ),
                  title: g.tracks[i].title,
                  subtitle: g.tracks[i].artist ?? l.unknownArtist,
                  onTap: () => ctrl.playFromList(
                    g.tracks,
                    i,
                    context: const PlayContext(PlayContextKind.library),
                  ),
                ),
            ],
          ),
      ],
    );
  }
}
