import 'package:codecore/core/audio/queue_id.dart';
import 'package:codecore/core/online/credits.dart';
import 'package:codecore/core/platform.dart' show debugIsDesktopOverride;
import 'package:codecore/data/sync/track_meta.dart';
import 'package:codecore/ui/screens/devices/continue_ui.dart';
import 'package:codecore/ui/screens/lyrics/lyrics_menu.dart';
import 'package:codecore/ui/screens/lyrics/lyrics_panel.dart';
import 'package:codecore/ui/screens/now_playing/credits_panel.dart';
import 'package:codecore/ui/screens/now_playing/curiosity_panel.dart';
import 'package:codecore/ui/screens/now_playing/now_playing_controls.dart';
import 'package:codecore/ui/screens/now_playing/now_playing_screen.dart';
import 'package:codecore/ui/screens/now_playing/np_source.dart';
import 'package:codecore/ui/screens/now_playing/np_source_local.dart';
import 'package:codecore/ui/screens/now_playing/spectrum_bars.dart';
import 'package:codecore/ui/widgets/motion.dart' show HeartIcon;
import 'package:codecore/ui/widgets/karaoke_sheet.dart';
import 'package:codecore/ui/widgets/panel_shell.dart';
import 'package:codecore/ui/widgets/shuffle_button.dart';
import 'package:codecore/ui/widgets/speed_button.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app_harness.dart';

class _Source extends LocalNpSource {
  const _Source(this.caps);

  @override
  final Set<NpCap> caps;
}

const _lrc = '[00:01.00]prima riga\n[00:05.00]seconda riga';

Future<Harness> _player(WidgetTester tester, NpSource source) async {
  tester.view.physicalSize = const Size(400, 900);
  tester.view.devicePixelRatio = 1;
  debugIsDesktopOverride = true;
  addTearDown(() => debugIsDesktopOverride = null);
  addTearDown(tester.view.reset);
  final h = await Harness.create(tester, tracks: 1);
  await tester.runAsync(() async {
    final t = await h.db.select(h.db.tracks).getSingle();
    await h.handler.playQueue([QueueId(t.id)], 0);
  });
  await h.pump(tester, NowPlayingScreen(desktop: false, source: source));
  await tester.pump(const Duration(milliseconds: 100));
  return h;
}

/// The finder of the control each capability owns.
final _controls = <NpCap, Finder Function()>{
  NpCap.speed: () => find.byType(SpeedButton),
  NpCap.heart: () => find.byType(HeartIcon),
  NpCap.shuffleRepeat: () => find.byType(ShuffleModeButton),
  NpCap.sleepTimer: () => find.byType(SleepChip),
  NpCap.resumeHere: () => find.byType(ResumeHereButton),
  NpCap.karaokeMic: () => find.byType(KaraokeButton),
  NpCap.bars: () => find.byType(SpectrumBars),
  // The volume slider has no type of its own: its mute button.
  NpCap.volume: () => find.byTooltip('Muto'),
};

void main() {
  // The skips are an episode's (episode_player_test): never with shuffle and repeat.
  final songCaps = {...NpCap.values}..remove(NpCap.skip);
  for (final missing in [null, ...songCaps]) {
    testWidgets('player controls follow the capabilities: without ${missing?.name ?? 'none'}', (tester) async {
      final h = await _player(tester, _Source({...songCaps}..remove(missing)));
      for (final MapEntry(key: cap, value: finder) in _controls.entries) {
        expect(finder(), cap == missing ? findsNothing : findsOneWidget, reason: cap.name);
      }
      expect(find.byIcon(Icons.repeat_rounded), missing == NpCap.shuffleRepeat ? findsNothing : findsOneWidget);
      debugIsDesktopOverride = null;
      await h.dispose(tester);
    });
  }

  test('a radio has no shuffle, repeat or karaoke', () {
    expect(
      {...NpCap.values}.difference(const LocalNpSource(radio: true).caps),
      {NpCap.shuffleRepeat, NpCap.karaokeMic, NpCap.skip},
    );
  });

  test('an episode has the skips instead of shuffle, repeat and karaoke', () {
    expect(
      {...NpCap.values}.difference(const LocalNpSource(episode: true).caps),
      {NpCap.shuffleRepeat, NpCap.karaokeMic},
    );
  });

  group('metadata view', () {
    final received = TrackMeta.tryParse({
      'title': 'Di un altro',
      'artist': 'Band',
      'lyricsSynced': _lrc,
      'curiosities': 'Storia del brano\nhttps://it.wikipedia.org/wiki/X',
      'credits': [TrackCredit('Mizuki Aoyama', 'composer', 'deezer').toJson()],
    })!;

    Future<Harness> pump(WidgetTester tester, Widget child) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final h = await Harness.create(tester);
      await h.pump(tester, Scaffold(body: child));
      await tester.pump(const Duration(milliseconds: 500));
      return h;
    }

    double highlight(WidgetTester tester, String line) => tester
        .widget<TweenAnimationBuilder<double>>(
          find.ancestor(of: find.text(line), matching: find.byType(TweenAnimationBuilder<double>)).first,
        )
        .tween
        .end!;

    testWidgets('received synced text follows the given clock; no menu, no search', (tester) async {
      final position = ValueNotifier(Duration.zero);
      addTearDown(position.dispose);
      final seeks = <Duration>[];
      final h = await pump(
        tester,
        LyricsPanel.shared(meta: received, cover: const SizedBox(), position: position, onSeek: seeks.add),
      );
      position.value = const Duration(seconds: 6);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(highlight(tester, 'seconda riga'), 1);
      expect(highlight(tester, 'prima riga'), 0);
      await tester.tap(find.text('prima riga'));
      expect(seeks, [const Duration(seconds: 1)]);
      expect(find.byType(LyricsMenuButton), findsNothing);
      expect(find.byType(KaraokeButton), findsNothing);
      await h.dispose(tester);
    });

    testWidgets('no received text: an empty state with no action', (tester) async {
      final position = ValueNotifier(Duration.zero);
      addTearDown(position.dispose);
      final h = await pump(
        tester,
        LyricsPanel.shared(meta: const TrackMeta(title: 'Vuoto'), cover: const SizedBox(), position: position),
      );
      final state = tester.widget<PanelState>(find.byType(PanelState));
      expect(state.onAction, isNull);
      expect(state.onSecondary, isNull);
      expect(find.byType(PanelAction), findsNothing);
      await h.dispose(tester);
    });

    testWidgets('a song only received shows its BPM, said to be of Deezer', (tester) async {
      final h = await pump(
        tester,
        CreditsPanel.shared(meta: const TrackMeta(title: 'Remoto', details: TrackDetails(bpm: 120))),
      );
      expect(find.text('BPM'), findsOneWidget);
      expect(find.text('120, Deezer'), findsOneWidget);
      await h.dispose(tester);
    });

    testWidgets('received credits and curiosity, without refresh', (tester) async {
      var h = await pump(tester, CreditsPanel.shared(meta: received));
      expect(find.text('Mizuki Aoyama'), findsOneWidget);
      expect(find.byType(PanelAction), findsNothing);
      await h.dispose(tester);
      h = await pump(tester, CuriosityPanel.shared(meta: received));
      expect(find.text('Storia del brano'), findsOneWidget);
      expect(find.byType(PanelAction), findsNothing);
      await h.dispose(tester);
    });

    testWidgets('a library track keeps menu and search', (tester) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final local = await Harness.create(tester, tracks: 1);
      final track = (await tester.runAsync(() => local.db.select(local.db.tracks).getSingle()))!;
      await local.pump(tester, Scaffold(body: LyricsPanel(track: track.copyWith(lyricsPlain: const Value(null)))));
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(LyricsMenuButton), findsOneWidget);
      expect(tester.widget<PanelState>(find.byType(PanelState)).onAction, isNotNull);
      await local.dispose(tester);
    });
  });
}
