import 'package:codecore/core/audio/queue_id.dart';
// Flutter's accessibility guidelines on the main screens, as they are TODAY
// (38.6). Every failure is listed in an exception map, so the test is green now
// and goes red when a NEW failure appears; phase 40 shrinks the maps.
import 'package:codecore/ui/screens/home/home_screen.dart' show clockProvider;
import 'package:codecore/ui/screens/library/albums_screen.dart';
import 'package:codecore/ui/screens/library/all_tracks_screen.dart';
import 'package:codecore/ui/screens/library/artists_screen.dart';
import 'package:codecore/ui/screens/library/library_screen.dart';
import 'package:codecore/ui/screens/now_playing/now_playing_screen.dart';
import 'package:codecore/ui/screens/podcast/podcast_chart_grid.dart';
import 'package:codecore/ui/screens/podcast/podcasts_screen.dart';
import 'package:codecore/ui/screens/radio/radio_screen.dart';
import 'package:codecore/ui/screens/playlists/playlists_screen.dart';
import 'package:codecore/ui/screens/search/search_screen.dart';
import 'package:codecore/ui/screens/settings/settings_screen.dart';
import 'package:codecore/ui/shell/app_shell.dart';
import 'package:codecore/core/platform.dart' show debugIsDesktopOverride;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:codecore/core/clock.dart';
import 'package:codecore/ui/screens/history/history_screen.dart';
import '../support/history_shot_data.dart';
import '../support/app_harness.dart';
import '../support/podcast_chart_fakes.dart';

/// Failure counts per node: its tooltip or label, else 'unnamed'. A line that
/// cannot be parsed becomes its own key, so it fails loudly.
Map<String, int> _failures(Evaluation e) {
  if (e.passed) return {};
  final lines = e.reason!.split('\n');
  final nodes = lines.where((l) => l.startsWith('SemanticsNode#')).toList();
  final marker = RegExp(
    'expected tap|expected tappable|expected contrast',
    caseSensitive: false,
  );
  final total = lines.where(marker.hasMatch).length;
  expect(
    nodes.length,
    total,
    reason: 'unparsed guideline output:\n${e.reason}',
  );
  final counts = <String, int>{};
  for (final line in nodes) {
    final name =
        RegExp(r'tooltip: "([^"]*)"').firstMatch(line)?.group(1) ??
        RegExp(r'label: "([^"]*)"').firstMatch(line)?.group(1) ??
        (line.contains('Rect.fromLTRB(') ? 'unnamed' : 'unparsed: $line');
    counts[name] = (counts[name] ?? 0) + 1;
  }
  return counts;
}

/// Every failure that exists today, per (screen, guideline). Known defects:
/// phase 40 (D-14 and the tap-target work) removes entries as it fixes them.
const _known = <(String, String), Map<String, int>>{
  // Empty since 222.3: the speed chip (the last one) got its 48 dp hit area.
};

void main() {
  final screens = <String, Widget>{
    'shell (home, mini player, dock)': const AppShell(),
    'now playing': const NowPlayingScreen(),
    'all tracks': const AllTracksScreen(),
    'library': const Scaffold(body: LibraryScreen()),
    'albums': const AlbumsScreen(),
    'artists': const ArtistsScreen(),
    'playlists': const PlaylistsScreen(),
    'settings': const Scaffold(body: SettingsScreen()),
    'search podcasts': const Scaffold(body: PodcastChartView()),
    'library podcasts': const PodcastsScreen(),
    'library radio': const RadioScreen(),
    'history': const HistoryScreen(),
  };
  final guidelines = <String, AccessibilityGuideline>{
    'androidTapTarget': androidTapTargetGuideline,
    'labeledTapTarget': labeledTapTargetGuideline,
    'textContrast': textContrastGuideline,
  };
  // 157.6: on the desktop the floor is 36 px (D-720; the phone keeps 48 dp),
  // reported under the same key so the exception map stays one.
  final desktopGuidelines = <String, AccessibilityGuideline>{
    ...guidelines,
    'androidTapTarget': const MinimumTapTargetGuideline(size: Size(36, 36), link: 'D-720'),
  };
  // 150.5: the desktop shell (home, library) at 1280 px, before the refactor.
  final desktopScreens = <String, Widget>{
    'desktop shell (home, sidebar, player bar)': const AppShell(),
    'desktop library': const Scaffold(body: LibraryScreen()),
    'desktop albums': const AlbumsScreen(),
    'desktop artists': const ArtistsScreen(),
    'desktop playlists': const PlaylistsScreen(),
    'desktop search': const Scaffold(body: SearchScreen()),
    'desktop settings': const Scaffold(body: SettingsScreen()),
    'desktop now playing': const NowPlayingScreen(),
    'desktop search podcasts': const Scaffold(body: PodcastChartView()),
    'desktop history': const HistoryScreen(),
  };
  final all = [
    for (final s in screens.entries) (s.key, s.value, false),
    for (final s in desktopScreens.entries) (s.key, s.value, true),
  ];
  for (final (name, screen, desktop) in all) {
    for (final g in (desktop ? desktopGuidelines : guidelines).entries) {
      testWidgets('$name: ${g.key}', (tester) async {
        // Phone: 48 dp targets; desktop: the dense ones, as the app shows them.
        debugIsDesktopOverride = desktop;
        addTearDown(() => debugIsDesktopOverride = null);
        final sem = tester.ensureSemantics();
        // A tear-down would run after the handle check, so dispose in finally.
        try {
          tester.view.physicalSize = desktop ? const Size(1280, 800) : const Size(400, 800);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.reset);
          final h = await Harness.create(tester, tracks: 3);
          final ids = (await tester.runAsync(
            () => h.db.select(h.db.tracks).get(),
          ))!.map((t) => t.id).toList();
          await tester.runAsync(() => h.handler.playQueue([for (final i in ids) QueueId(i)], 0));
          if (screen is HistoryScreen) {
            nowMsOverride = () => historyShotNow.millisecondsSinceEpoch;
            addTearDown(() => nowMsOverride = null);
            await tester.runAsync(() => seedHistory(h.db, ids));
          }
          await h.pump(
            tester,
            screen,
            extraOverrides: [
              clockProvider.overrideWithValue(() => DateTime(2026, 1, 1, 14)),
              ...podcastChartOverrides(),
            ],
          );
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 100)),
          );
          await tester.pump(const Duration(milliseconds: 500));
          final e = await g.value.evaluate(tester);
          final found = _failures(e);
          expect(
            found,
            _known[(name, g.key)] ?? <String, int>{},
            reason: 'a new failure, or one fixed: update the exception list',
          );
          await h.dispose(tester);
        } finally {
          sem.dispose();
        }
      });
    }
  }
}
