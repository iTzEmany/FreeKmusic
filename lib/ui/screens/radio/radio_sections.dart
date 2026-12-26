import 'dart:math' show min;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/app_log.dart';
import '../../../data/db/app_database.dart';
import '../../../data/repositories/radio_repository.dart';
import '../../../l10n/l10n_ext.dart';
import '../../../providers/radio_ops.dart';
import '../../../providers/radio_providers.dart';
import '../../../providers/settings_providers.dart';
import '../../../services/radio/country_names.dart';
import '../../../services/radio/radio_catalog.dart';
import '../../../core/radio/radio_station.dart';
import '../../../services/radio/regions.dart';
import '../../theme/tokens.dart';
import '../../widgets/card_shelf.dart';
import '../../widgets/error_state.dart';
import '../../widgets/genre_grid.dart';
import '../../widgets/section_header.dart';
import '../../widgets/show_msg.dart';
import '../../widgets/skeleton.dart';
import 'radio_actions.dart';
import 'radio_labels.dart';
import 'radio_region_sheet.dart';
import 'radio_shelf_card.dart';
import 'radio_station_row.dart';
import 'radio_station_sheet.dart';
import '../../theme/app_theme.dart' show rowExtentOf;

/// The longest list played as a queue: a whole country is thousands of rows.
const kRadioListCap = 200;

/// The most cards of a shelf.
const kRadioShelfCap = 50;

/// Rows of [stations]; a tap plays from there, with [queue] (or the same list)
/// as the queue, at most [kRadioListCap] long.
class StationsSliver extends ConsumerWidget {
  const StationsSliver({
    super.key,
    required this.stations,
    required this.listName,
    this.queue,
  });

  final List<RadioStation> stations;
  final List<RadioStation>? queue;
  final String listName;

  void _play(BuildContext context, WidgetRef ref, RadioStation s) {
    final all = queue ?? stations;
    var i = all.indexOf(s);
    var list = all;
    if (all.length > kRadioListCap) {
      final from = i < kRadioListCap ? 0 : min(i, all.length - kRadioListCap);
      list = all.sublist(from, from + kRadioListCap);
      i -= from;
    }
    playRadioList(context, ref, list, i, listName);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) => SliverFixedExtentList(
    itemExtent: rowExtentOf(context, kRadioRowHeight),
    delegate: SliverChildBuilderDelegate(
      childCount: stations.length,
      (context, i) => RadioStationRow(
        key: ValueKey('${listName}_${stations[i].id}'),
        station: stations[i],
        onTap: () => _play(context, ref, stations[i]),
        onMore: () => RadioStationSheet.show(context, stations[i]),
      ),
    ),
  );
}

/// A one-line message in a sliver.
class RadioMessage extends StatelessWidget {
  const RadioMessage(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => SliverToBoxAdapter(child: _line(context, text));
}

Widget _line(BuildContext context, String text) => Padding(
  padding: const EdgeInsets.symmetric(horizontal: CcDims.margin, vertical: CcDims.gap8),
  child: Align(
    alignment: AlignmentDirectional.centerStart,
    child: Text(
      text,
      style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: context.cc.textMuted),
    ),
  ),
);

/// Loading, error with «Riprova», empty and data of a list of stations.
Widget _stationsOf(
  BuildContext context,
  AsyncValue<List<RadioStation>> value,
  String listName,
  VoidCallback retry,
) {
  final l = context.l10n;
  return value.when(
    loading: () => const SliverToBoxAdapter(child: Skeleton.list(rows: 3)),
    error: (_, _) => SliverToBoxAdapter(
      child: ErrorState(message: l.radioLoadFailed, onRetry: retry),
    ),
    data: (list) => list.isEmpty
        ? RadioMessage(l.radioNoResults)
        : StationsSliver(stations: list, listName: listName),
  );
}

/// «Le mie radio»: reorderable; hidden when nothing is saved.
class MineSection extends ConsumerWidget {
  const MineSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final saved = ref.watch(savedRadiosProvider).value ?? const <SavedRadio>[];
    if (saved.isEmpty) {
      return const SliverToBoxAdapter(child: SizedBox.shrink());
    }
    final stations = [for (final r in saved) r.toStation()];
    return SliverMainAxisGroup(
      slivers: [
        SliverToBoxAdapter(child: SectionHeader(l.radioMine)),
        SliverReorderableList(
          itemCount: saved.length,
          itemExtent: rowExtentOf(context, kRadioRowHeight),
          onReorderItem: (from, to) async {
            final ids = [for (final r in saved) r.stationId];
            ids.insert(to, ids.removeAt(from));
            try {
              await ref.read(radioOpsProvider).reorder(ids);
            } catch (e, st) {
              // The list reads the DB stream, so the old order stays on screen.
              AppLog.w('reordering saved radios failed', e, st);
              if (context.mounted) showMsg(context, l.radioReorderFailed);
            }
          },
          itemBuilder: (context, i) => Material(
            key: ValueKey('mine_${saved[i].stationId}'),
            color: Colors.transparent,
            child: RadioStationRow(
              station: stations[i],
              unreachable: saved[i].unreachable,
              onTap: () =>
                  playRadioList(context, ref, stations, i, l.radioMine),
              onMore: () => RadioStationSheet.show(context, stations[i]),
              dragHandle: ReorderableDragStartListener(
                index: i,
                child: Tooltip(
                  message: l.radioReorder,
                  child: Padding(
                    padding: const EdgeInsets.all(CcDims.gap8),
                    child: Icon(
                      Icons.drag_handle_rounded,
                      color: context.cc.textFaint,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// One shelf of stations with its own loading, error and «old copy» line.
class _StationShelf extends ConsumerWidget {
  const _StationShelf({
    required this.title,
    required this.subtitle,
    required this.actionSemantics,
    required this.onChange,
    required this.value,
    required this.listName,
    required this.onRetry,
  });

  final String title, subtitle, actionSemantics, listName;
  final AsyncValue<RadioList?> value;
  final VoidCallback onChange, onRetry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    Widget under(Widget body) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          title,
          subtitle: subtitle,
          actionLabel: l.radioChange,
          actionSemantics: actionSemantics,
          onAction: onChange,
        ),
        body,
      ],
    );
    return SliverToBoxAdapter(
      child: value.when(
        loading: () => under(const Skeleton.shelf()),
        error: (_, _) => under(ErrorState(message: l.radioLoadFailed, onRetry: onRetry)),
        data: (data) {
          final all = data?.stations ?? const <RadioStation>[];
          if (all.isEmpty) return under(_line(context, l.radioNoResults));
          final list = all.length > kRadioShelfCap ? all.sublist(0, kRadioShelfCap) : all;
          final at = data!.fetchedAt;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              CardShelf(
                title: title,
                subtitle: subtitle,
                actionLabel: l.radioChange,
                actionSemantics: actionSemantics,
                onAction: onChange,
                itemCount: list.length,
                itemBuilder: (context, i) => radioShelfCard(context, ref, list, i, listName),
              ),
              if (data.stale)
                _line(
                  context,
                  l.radioOfflineList(
                    at == null ? '' : DateFormat.yMMMd(Localizations.localeOf(context).toString()).format(at),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

/// «Vicino a me»: the region the user chose by hand, or the row that asks for it.
class NearYouSection extends ConsumerWidget {
  const NearYouSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final country = ref.watch(radioCountryProvider);
    final regionId = ref.watch(settingsProvider.select((s) => s.radioRegion));
    final region = regionById(country, regionId);
    if (region == null) {
      return SliverToBoxAdapter(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SectionHeader(l.radioNearYou),
            Padding(
              padding: const EdgeInsets.fromLTRB(CcDims.margin, 0, CcDims.margin, CcDims.gap8),
              child: Card(
                margin: EdgeInsets.zero,
                clipBehavior: Clip.antiAlias,
                child: ListTile(
                  key: const ValueKey('radio-pick-region'),
                  leading: Icon(Icons.place_outlined, color: context.cc.accent),
                  title: Text(l.radioChooseRegion),
                  subtitle: Text(l.radioRegionWhy),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => RadioRegionSheet.show(context),
                ),
              ),
            ),
          ],
        ),
      );
    }
    return _StationShelf(
      title: l.radioNearYou,
      subtitle: region.label,
      actionSemantics: l.radioChangeRegion,
      onChange: () => RadioRegionSheet.show(context),
      value: ref.watch(nearYouProvider),
      listName: '${l.radioNearYou}, ${region.label}',
      onRetry: () => ref.invalidate(nearYouProvider),
    );
  }
}

/// The 24 genres as tiles; [selected] is highlighted.
class GenresSection extends StatelessWidget {
  const GenresSection({
    super.key,
    this.selected,
    required this.onSelect,
  });

  final String? selected;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return SliverMainAxisGroup(
      slivers: [
        SliverToBoxAdapter(child: SectionHeader(l.radioGenres)),
        GenreGrid(
          columns: 2,
          wideColumns: 6,
          minColumns: 1,
          selected: selected,
          onSelect: onSelect,
          items: [
            for (final tag in kRadioGenreTags)
              GenreItem(tag, radioGenreLabel(l, tag)),
          ],
        ),
      ],
    );
  }
}

/// «Le più ascoltate» of the whole country, named under the title.
class TopSection extends ConsumerWidget {
  const TopSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final code = ref.watch(radioCountryProvider);
    return _StationShelf(
      title: l.radioTopListened,
      subtitle: countryNameIn(code, Localizations.localeOf(context).languageCode, code),
      actionSemantics: l.searchChangeCountry,
      onChange: () => RadioRegionSheet.show(context, country: true),
      value: ref.watch(radioCountryStationsProvider),
      listName: l.radioTopListened,
      onRetry: () => ref.invalidate(radioCountryStationsProvider),
    );
  }
}

/// Results of a name search.
class SearchResultsSection extends ConsumerWidget {
  const SearchResultsSection({super.key, required this.query});

  final String query;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    return SliverMainAxisGroup(
      slivers: [
        SliverToBoxAdapter(child: SectionHeader(l.radioResults)),
        _stationsOf(
          context,
          ref.watch(radioSearchProvider(query)),
          l.radioResults,
          () => ref.invalidate(radioSearchProvider(query)),
        ),
      ],
    );
  }
}

/// Under the radio search field: name results from two characters, or the
/// sections ([mine] puts «Le mie radio» first).
List<Widget> radioDiscoverSlivers({
  required String query,
  required ValueChanged<String> onGenre,
  bool mine = false,
}) {
  if (query.length >= 2) return [SearchResultsSection(query: query)];
  return [
    if (mine) const MineSection(),
    const NearYouSection(),
    const TopSection(),
    GenresSection(onSelect: onGenre),
  ];
}

/// The «only my country» filter, shown with results and with a genre.
class RadioOnlyCountryChip extends ConsumerWidget {
  const RadioOnlyCountryChip({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final onlyCountry = ref.watch(
      settingsProvider.select((s) => s.radioOnlyCountry),
    );
    final code = ref.watch(radioCountryProvider);
    final countryName = countryNameIn(
      code,
      Localizations.localeOf(context).languageCode,
      ref
              .watch(radioCountriesProvider)
              .value
              ?.where((c) => c.code == code)
              .map((c) => c.name)
              .firstOrNull ??
          code,
    );
    return Padding(
      padding: const EdgeInsets.only(top: CcDims.gap8),
      child: FilterChip(
        key: const ValueKey('radio-only-country'),
        label: Text(l.radioOnlyCountry(countryName)),
        selected: onlyCountry,
        onSelected: (v) => ref
            .read(settingsProvider.notifier)
            .update((s) => s.copyWith(radioOnlyCountry: v)),
      ),
    );
  }
}
