import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/l10n_ext.dart';
import '../../../providers/library_providers.dart' show artistsProvider;
import '../../../providers/online_collection_providers.dart';
import '../../../providers/search_top_artists_provider.dart';
import '../../../providers/settings_providers.dart';
import '../../../services/online/catalog/artist_link_resolver.dart' show ArtistName;
import '../../../services/online/catalog/chart_genres.dart';
import '../../shell/shell_nav.dart';
import '../../theme/tokens.dart';
import '../../widgets/artist_avatar.dart';
import '../../widgets/artist_link_open.dart';
import '../../widgets/card_shelf.dart';
import '../../widgets/section_header.dart';
import '../online/online_playlist_screen.dart';
import '../settings/chart_country_tile.dart' show showChartCountrySheet;
import 'chart_genre_labels.dart';

/// «I tuoi artisti più ascoltati» (F-1726): hidden with fewer than three.
class SearchTopArtists extends ConsumerWidget {
  const SearchTopArtists({super.key});

  static const _min = 3;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final artists = ref.watch(searchTopArtistsProvider).value ?? const [];
    if (artists.length < _min) return const SizedBox.shrink();
    final l = context.l10n;
    final covers = {for (final a in ref.watch(artistsProvider).value ?? const []) a.key: a.coverKey};
    return CardShelf(
      title: l.searchTopArtistsTitle,
      itemCount: artists.length,
      itemBuilder: (context, i) {
        final a = artists[i];
        return ShelfCard(
          key: ValueKey('search-artist-${a.key}'),
          cover: ExcludeSemantics(
            child: ArtistAvatar(
              name: a.name,
              size: CcDims.shelfCard,
              coverKey: covers[a.key],
              artistKey: a.key,
              downloadedPhoto: true,
            ),
          ),
          title: a.name,
          subtitle: l.statsPlays(a.plays),
          onTap: () => openArtistLink(context, ref, ArtistName(a.name)),
        );
      },
    );
  }
}

/// «Top 100» of the chosen country (F-1867): a header with the country choice
/// and one tile that opens the chart.
class SearchTop100 extends ConsumerWidget {
  const SearchTop100({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final country = chartCountry(ref.watch(settingsProvider.select((s) => s.chartCountry)), top100Chart);
    const radius = BorderRadius.all(Radius.circular(CcDims.rCard));
    return Column(
      children: [
        SectionHeader(
          chartTitleOf(l, Localizations.localeOf(context).languageCode, top100Chart, country),
          actionLabel: l.searchChangeCountry,
          onAction: () => showChartCountrySheet(context, ref),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(CcDims.margin, 0, CcDims.margin, CcDims.gap8),
          child: Material(
            color: context.cc.surface2,
            borderRadius: radius,
            child: ListTile(
              key: const ValueKey('search-top100'),
              shape: const RoundedRectangleBorder(borderRadius: radius),
              leading: const Icon(Icons.bar_chart_rounded),
              title: Text(l.searchTop100Open),
              subtitle: Text(l.tracksCount(top100Chart.limit)),
              onTap: () => ShellNav.open<void>(context, const OnlinePlaylistScreen(OnlineCollectionRef.chart(top100Chart))),
            ),
          ),
        ),
      ],
    );
  }
}
