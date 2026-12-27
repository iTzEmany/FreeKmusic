import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/fire_and_log.dart';
import '../../../core/radio/radio_station.dart';
import '../../../data/db/app_database.dart' show SavedRadio;
import '../../../data/repositories/radio_repository.dart';
import '../../../l10n/l10n_ext.dart';
import '../../../providers/nav_providers.dart' show searchHasMusicProvider;
import '../../../providers/radio_providers.dart';
import '../../../providers/radio_song_providers.dart';
import '../../../providers/settings_providers.dart';
import '../../../services/radio/country_names.dart';
import '../../../services/radio/icy_title.dart';
import '../../../services/radio/radio_aired.dart';
import '../../theme/tokens.dart';
import '../../widgets/confirm.dart';
import '../../widgets/panel_shell.dart';
import '../../widgets/radio_now.dart';
import '../../widgets/radio_song.dart';
import '../../widgets/station_disc.dart';
import '../radio/radio_actions.dart';
import '../radio/radio_labels.dart';

/// Today, for the dates of «Appena passati» (faked in tests).
final airedNowProvider = Provider<DateTime Function()>((_) => DateTime.now);

/// «Appena passati»: what the radios aired while listening, newest first.
class AiredPanel extends ConsumerWidget {
  const AiredPanel({super.key, required this.station});

  final RadioStation station;

  Future<void> _clear(BuildContext context, WidgetRef ref) async {
    final l = context.l10n;
    final store = ref.read(radioAiredStoreProvider);
    final ok = await showConfirm(context, title: l.radioAiredClearAsk, confirmLabel: l.radioAiredClear, destructive: true);
    if (ok) fireAndLog(store.clear(), 'clear aired songs');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final songs = ref.watch(radioAiredProvider).value ?? const <AiredSong>[];
    final on = ref.watch(settingsProvider.select((s) => s.recordHistory));
    final onAir = splitIcyTitle(ref.watch(onAirProvider).value, station.name);
    final music = ref.watch(searchHasMusicProvider);
    final today = DateUtils.dateOnly(ref.watch(airedNowProvider)());
    final locale = Localizations.localeOf(context).toString();
    final muted = Theme.of(context).textTheme.bodySmall?.copyWith(color: context.cc.textMuted);
    Widget note(String text) => Padding(
      padding: const EdgeInsets.all(CcDims.gap16),
      child: Text(text, style: muted),
    );
    return PanelPage(
      title: l.panelAired,
      actions: [
        if (songs.isNotEmpty)
          PanelAction(icon: Icons.delete_sweep_rounded, label: l.radioAiredClear, onPressed: () => _clear(context, ref)),
      ],
      body: songs.isEmpty
          ? PanelState.empty(
              icon: Icons.history_rounded,
              title: l.radioAiredNone,
              message: on ? l.radioAiredNote : l.radioAiredOff,
            )
          : ListView.builder(
              itemCount: songs.length + 1,
              itemBuilder: (context, i) {
                if (i == songs.length) return note(on ? l.radioAiredNote : l.radioAiredOff);
                final s = songs[i];
                final IcySong song = (artist: s.artist, title: s.title, doubtful: s.doubtful);
                final now =
                    onAir != null &&
                    s.stationId == station.id &&
                    radioSongKey(onAir) == radioSongKey(song) &&
                    !songs.take(i).any((o) => o.stationId == station.id);
                return _AiredRow(
                  lead: now
                      ? l.radioNow
                      : [
                          DateFormat.Hm(locale).format(s.at),
                          if (DateUtils.dateOnly(s.at) != today) DateFormat.MMMd(locale).format(s.at),
                        ].join('\n'),
                  selected: now,
                  // Another station is named: the times alone would mix them.
                  subtitle: [s.artist, if (s.stationId != station.id) s.stationName].where((e) => e.isNotEmpty).join(', '),
                  song: song,
                  music: music,
                );
              },
            ),
    );
  }
}

class _AiredRow extends ConsumerWidget {
  const _AiredRow({
    required this.lead,
    required this.subtitle,
    required this.song,
    required this.music,
    required this.selected,
  });

  final String lead, subtitle;
  final IcySong song;
  final bool music, selected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context).textTheme;
    final scale = MediaQuery.textScalerOf(context).scale(1);
    return Material(
      color: selected ? context.cc.surface2 : Colors.transparent,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 64),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(CcDims.gap16, CcDims.gap8, CcDims.gap4, CcDims.gap8),
          child: Row(
            children: [
              SizedBox(width: CcDims.gap48 * scale, child: Text(lead, style: theme.labelMedium)),
              const SizedBox(width: CcDims.gap8),
              Expanded(
                child: MergeSemantics(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(song.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: theme.titleSmall),
                      if (subtitle.isNotEmpty)
                        Text(subtitle, style: theme.bodySmall?.copyWith(color: context.cc.textMuted)),
                    ],
                  ),
                ),
              ),
              if (music) ...[
                IconButton(
                  tooltip: context.l10n.radioSearchSong,
                  icon: const Icon(Icons.search_rounded),
                  onPressed: () => searchOnAir(context, ref, radioSongQuery(song)),
                ),
                RadioSongMark(song: song),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// «Le mie radio»: another station with one tap, without leaving the player.
class MyRadiosPanel extends ConsumerWidget {
  const MyRadiosPanel({super.key, required this.station});

  final RadioStation station;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final saved = ref.watch(savedRadiosProvider).value ?? const <SavedRadio>[];
    final stations = [for (final r in saved) r.toStation()];
    final scale = MediaQuery.textScalerOf(context).scale(1);
    return PanelPage(
      title: l.radioMine,
      body: stations.isEmpty
          ? PanelState.empty(icon: Icons.radio_rounded, title: l.radioMine, message: l.radioSavedEmptyHelp)
          : GridView.builder(
              padding: const EdgeInsets.all(CcDims.gap16),
              gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 130,
                mainAxisExtent: 84 + 64 * scale,
                mainAxisSpacing: CcDims.gap8,
                crossAxisSpacing: CcDims.gap8,
              ),
              itemCount: stations.length,
              itemBuilder: (context, i) {
                final s = stations[i];
                return _StationTile(
                  station: s,
                  current: s.id == station.id,
                  onTap: () => playRadioList(context, ref, stations, i, l.radioMine),
                );
              },
            ),
    );
  }
}

class _StationTile extends StatelessWidget {
  const _StationTile({required this.station, required this.current, required this.onTap});

  final RadioStation station;
  final bool current;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cc = context.cc;
    final theme = Theme.of(context).textTheme;
    return MergeSemantics(
      child: Semantics(
        button: true,
        selected: current,
        child: InkWell(
          onTap: current ? null : onTap,
          borderRadius: BorderRadius.circular(CcDims.rSheet),
          child: Column(
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: current ? cc.accent : Colors.transparent, width: 2),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(CcDims.gap4),
                  child: ExcludeSemantics(child: StationDisc(station: station, size: 72)),
                ),
              ),
              const SizedBox(height: CcDims.gap4),
              Flexible(
                child: Text(
                  station.name,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.labelMedium?.copyWith(color: cc.text),
                ),
              ),
              if (current)
                Text(context.l10n.radioListening, maxLines: 1, style: theme.labelSmall?.copyWith(color: cc.accentText)),
            ],
          ),
        ),
      ),
    );
  }
}

/// The genre «Radio simili» asks for: one of the app's list, else the first the station declares.
String? similarTag(RadioStation s) => s.tags.where(kRadioGenreTags.contains).firstOrNull ?? s.tags.firstOrNull;

/// «Radio simili»: the only request is made when this panel is first shown.
class SimilarRadiosPanel extends ConsumerWidget {
  const SimilarRadiosPanel({super.key, required this.station});

  final RadioStation station;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final title = l.radioSimilarTitle;
    Widget page(Widget body) => PanelPage(title: title, body: body);
    final empty = PanelState.empty(icon: Icons.radio_rounded, title: l.radioSimilarNone);
    final tag = similarTag(station);
    if (tag == null) return page(empty);
    final query = (tag: tag, country: station.countryCode, self: station.id);
    final found = ref.watch(similarRadiosProvider(query));
    final list = found.value;
    if (list == null) {
      return page(
        found.hasError
            ? PanelState.error(
                title: l.radioSearchFailed,
                retryLabel: l.retry,
                onRetry: () => ref.invalidate(similarRadiosProvider(query)),
              )
            : PanelState.loading(title: title),
      );
    }
    if (list.isEmpty) return page(empty);
    final lang = Localizations.localeOf(context).languageCode;
    String place(String code) => code.isEmpty ? '' : countryNameIn(code, lang, code);
    return page(
      ListView.builder(
        itemCount: list.length + 1,
        itemBuilder: (context, i) {
          if (i == 0) {
            if (station.countryCode.isEmpty) return const SizedBox.shrink();
            return Padding(
              padding: const EdgeInsets.fromLTRB(CcDims.gap16, 0, CcDims.gap16, CcDims.gap8),
              child: Text(
                l.radioSimilarWhy(radioGenreLabel(l, tag), place(station.countryCode)),
                style: Theme.of(context).textTheme.bodySmall?.copyWith(color: context.cc.textMuted),
              ),
            );
          }
          final s = list[i - 1];
          void play() => playRadioList(context, ref, list, i - 1, title);
          return ListTile(
            contentPadding: const EdgeInsets.only(left: CcDims.gap16, right: CcDims.gap4),
            leading: ExcludeSemantics(child: StationDisc(station: s, size: CcDims.gap48)),
            title: Text(s.name, maxLines: 2, overflow: TextOverflow.ellipsis),
            subtitle: Text(
              [
                if (similarTag(s) case final t?) radioGenreLabel(l, t),
                s.state.isNotEmpty ? s.state : place(s.countryCode),
              ].where((e) => e.isNotEmpty).join(', '),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            onTap: play,
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                RadioHeartButton(station: s),
                IconButton(tooltip: l.play, icon: const Icon(Icons.play_arrow_rounded), onPressed: play),
              ],
            ),
          );
        },
      ),
    );
  }
}
