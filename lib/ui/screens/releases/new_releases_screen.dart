import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../data/db/app_database.dart' show FollowedArtist;
import '../../../data/repositories/release_repository.dart';
import '../../../providers/ui_providers.dart' show listenReload;
import '../../../l10n/app_localizations.dart';
import '../../../l10n/l10n_ext.dart';
import '../../../providers/clock_provider.dart';
import '../../../providers/releases_providers.dart';
import '../../../providers/settings_providers.dart';
import '../../../services/releases/release_checker.dart' show CheckStop;
import '../../shell/shell_nav.dart';
import '../../theme/tokens.dart';
import '../../widgets/async_body.dart';
import '../../widgets/empty_state.dart';
import 'followed_artists_screen.dart';
import 'release_tiles.dart';
import '../../widgets/show_msg.dart';
import '../../widgets/cc_app_bar.dart';
import '../../widgets/page_frame.dart';
import '../../widgets/section_header.dart';

/// «Nuove uscite»: the last 90 days, filtered by artist. The newest new one
/// large, the other new ones as a grid, the opened ones as rows.
class NewReleasesScreen extends ConsumerStatefulWidget {
  const NewReleasesScreen({super.key});

  @override
  ConsumerState<NewReleasesScreen> createState() => _NewReleasesScreenState();
}

class _NewReleasesScreenState extends ConsumerState<NewReleasesScreen> {
  String? _artistId;

  String _time(DateTime t) =>
      MaterialLocalizations.of(context)
          .formatTimeOfDay(TimeOfDay.fromDateTime(t));

  /// «YouTube chiede una pausa…» while the pause asked by YouTube lasts.
  String? _pause(AppLocalizations l) {
    final ms = ref.read(settingsStoreProvider).releasesRetryAt;
    if (ms == null) return null;
    final at = DateTime.fromMillisecondsSinceEpoch(ms);
    return at.isAfter(ref.read(clockProvider)()) ? l.releasesPaused(_time(at)) : null;
  }

  Future<void> _checkNow() async {
    final l = context.l10n;
    final controller = ref.read(releaseCheckControllerProvider);
    if (controller.running.value) return;
    final manual = ref.read(manualReleaseCheckProvider.notifier)..set(true);
    final out = await controller.checkNow();
    manual.set(false);
    if (!mounted) return;
    final text = out == null
        ? (_pause(l) ?? l.releasesCantCheck)
        : switch (out.stoppedBy) {
            CheckStop.rateLimited => _pause(l) ?? l.releasesCantCheck,
            CheckStop.changed => l.releasesChanged,
            _ =>
              out.fresh.isEmpty
                  ? l.releasesCheckNone
                  : l.releasesCheckFound(out.fresh.length),
          };
    showMsg(context, text);
  }

  Widget _checkButton(bool running) {
    final l = context.l10n;
    return IconButton(
      key: const ValueKey('check-now'),
      tooltip: running ? l.releasesChecking : l.releasesCheckNow,
      onPressed: running ? null : _checkNow,
      icon: running
          ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
          : const Icon(Icons.refresh_rounded),
    );
  }

  Widget _line(Key key, String text, Color color) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: CcDims.margin, vertical: CcDims.gap8),
    child: Align(
      alignment: Alignment.centerLeft,
      child: Text(text, key: key, style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: color)),
    ),
  );

  Widget _lastCheck() {
    final l = context.l10n;
    final last = ref.read(settingsStoreProvider).releasesLastRunAt;
    return _line(
      const ValueKey('last-check'),
      last == null
          ? l.releasesNeverChecked
          : l.releasesLastCheck(
              DateFormat.yMd(Localizations.localeOf(context).toLanguageTag())
                  .add_Hm()
                  .format(DateTime.fromMillisecondsSinceEpoch(last)),
            ),
      context.cc.textMuted,
    );
  }

  @override
  Widget build(BuildContext context) {
    listenReload(context, ref, _checkNow); // F5
    final l = context.l10n;
    final releases = ref.watch(recentReleasesProvider(90));
    final photos = {
      for (final a in ref.watch(followedArtistsProvider).value ?? const <FollowedArtist>[])
        a.ytmId: a.thumbUrl,
    };
    final controller = ref.watch(releaseCheckControllerProvider);
    return ValueListenableBuilder<bool>(
      valueListenable: controller.running,
      builder: (context, running, _) {
        final pause = _pause(l);
        return Scaffold(
          appBar: CcAppBar(
            contentWidth: CcDims.listWidth,
            title: l.newReleasesTitle,
            actions: [
              IconButton(
                key: const ValueKey('followed-artists-link'),
                tooltip: l.releasesFollowedLibrary,
                onPressed: () => ShellNav.open<void>(context, const FollowedArtistsScreen()),
                icon: const Icon(Icons.people_outline_rounded),
              ),
              _checkButton(running),
            ],
          ),
          body: PageFrame.list(
            child: CustomScrollView(
              slivers: [
                if (pause != null)
                  SliverToBoxAdapter(
                    child: _line(const ValueKey('check-pause'), pause, context.cc.error),
                  ),
                ...sliverStates(
                  value: releases,
                  onRetry: () => ref.invalidate(recentReleasesProvider(90)),
                  isEmpty: (all) => all.isEmpty,
                  // Fills the page, so the line of the last check sits at the bottom.
                  empty: () => Column(
                    children: [
                      Expanded(
                        child: EmptyState(icon: Icons.album_outlined, message: l.releasesEmpty),
                      ),
                      _lastCheck(),
                    ],
                  ),
                  data: (all) => [..._releases(all, photos), SliverToBoxAdapter(child: _lastCheck())],
                ),
                SliverToBoxAdapter(child: SizedBox(height: context.dockInset)),
              ],
            ),
          ),
        );
      },
    );
  }

  /// Filter, the large one, the other new ones and the opened ones (lazy).
  List<Widget> _releases(List<RecentRelease> all, Map<String, String?> photos) {
    final l = context.l10n;
    final artists = <String, String>{
      for (final r in all) r.release.artistId: r.artistName,
    };
    // The chosen artist's releases may have just expired: back to all.
    final selected = artists.containsKey(_artistId) ? _artistId : null;
    final shown = [
      for (final r in all)
        if (selected == null || r.release.artistId == selected) r,
    ];
    // Newest first already (year, then when found).
    final fresh = [for (final r in shown) if (r.release.isNew) r];
    final seen = [for (final r in shown) if (!r.release.isNew) r];
    final rest = fresh.skip(1).toList();
    return [
      if (artists.length > 1)
        SliverToBoxAdapter(
          child: ArtistFilterRow(
            artists: artists,
            photos: photos,
            selected: selected,
            onSelected: (id) => setState(() => _artistId = id),
          ),
        ),
      if (fresh.isNotEmpty)
        SliverToBoxAdapter(
          child: ReleaseHero(
            key: ValueKey('release-hero-${fresh.first.release.browseId}'),
            release: fresh.first,
          ),
        ),
      if (rest.isNotEmpty) ...[
        SliverToBoxAdapter(child: SectionHeader(l.releasesToListen, count: '${rest.length}')),
        ReleaseGrid(releases: rest),
      ],
      if (seen.isNotEmpty) ...[
        SliverToBoxAdapter(child: SectionHeader(l.releasesSeen, count: '${seen.length}')),
        SliverList.builder(
          itemCount: seen.length,
          itemBuilder: (_, i) => ReleaseRow(release: seen[i]),
        ),
      ],
    ];
  }
}
