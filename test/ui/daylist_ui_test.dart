import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/providers/daylist_providers.dart';
import 'package:codecore/providers/daylist_save_provider.dart';
import 'package:codecore/providers/shuffle_plus_providers.dart' show ShuffleMode;
import 'package:codecore/providers/list_shuffle_providers.dart' show listShuffleProvider;
import 'package:flutter_riverpod/flutter_riverpod.dart' show AsyncData, ProviderScope;
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:codecore/providers/suggestion_actions.dart';
import 'package:codecore/services/daylist/daylist_builder.dart';
import 'package:codecore/core/daylist/daylist_slots.dart';
import 'package:codecore/core/daylist/mood_table.dart';
import 'package:codecore/core/online/yt_types.dart' show YtResult;
import 'package:codecore/services/shuffle_plus/suggestion_pool.dart'
    show SuggestionCandidate;
import 'package:codecore/services/online/catalog/ytm_radio_parser.dart' show RadioKind;
import 'package:codecore/ui/screens/daylist/daylist_labels.dart'
    show genreDisplay;
import 'package:codecore/ui/screens/daylist/daylist_card.dart';
import 'package:codecore/ui/screens/daylist/daylist_screen.dart';
import 'package:codecore/ui/screens/online/online_song_row.dart' show OnlineSongRow;
import 'package:codecore/ui/screens/playlists/playlist_detail_screen.dart' show PlaylistDetailScreen;
import 'package:codecore/ui/screens/settings/settings_screen.dart';
import 'package:codecore/ui/widgets/track_row.dart' show LiveTrackRow, SwipeToQueue;
import 'package:drift/drift.dart' show Value;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:flutter_test/flutter_test.dart';

import 'dart:async';

import 'package:codecore/core/platform.dart' show debugIsDesktopOverride;
import 'package:codecore/ui/widgets/empty_state.dart';
import 'package:codecore/ui/widgets/shuffle_button.dart' show ShufflePill;
import 'package:codecore/ui/widgets/error_state.dart';
import 'package:codecore/ui/widgets/skeleton.dart';

import '../support/app_harness.dart';
import '../support/wait_until.dart';

/// A daylist state that never touches the database.
class _FakeDaylist extends DaylistNotifier {
  _FakeDaylist(this.value);
  final DaylistState? value;
  @override
  Future<DaylistState?> build() async => value;
}

class _Pending extends DaylistNotifier {
  _Pending(this.value);
  final Future<DaylistState?> value;
  @override
  Future<DaylistState?> build() => value;
}

class _Failing extends DaylistNotifier {
  _Failing(this.onBuild, {this.then});
  final void Function() onBuild;

  /// Non null: this build waits for it instead of failing.
  final Future<DaylistState?>? Function()? then;
  @override
  Future<DaylistState?> build() async {
    onBuild();
    final later = then?.call();
    if (later != null) return later;
    // An Exception, not an Error: Riverpod retries those by itself.
    throw Exception('no daylist');
  }
}

/// The first build works (or fails), the next one is [then].
class _Rebuilt extends DaylistNotifier {
  _Rebuilt(this.first, this.then);
  final Future<DaylistState?> Function() first, then;
  var _built = false;
  @override
  Future<DaylistState?> build() {
    final build = _built ? then : first;
    _built = true;
    return build();
  }
}

class _FakeActions implements DaylistActions {
  final calls = <int?>[];
  var regenerated = 0;
  @override
  Future<void> play({int? startIndex}) async => calls.add(startIndex);
  @override
  Future<void> regenerate() async => regenerated++;
}

class _FailingSave implements DaylistSave {
  @override
  Future<Playlist?> save(DaylistState d, String name) async => null;
}

class _FakeSuggest implements SuggestionActions {
  final disliked = <(String, bool)>[];
  @override
  Future<DislikeUndo> dislikeResult(
    YtResult r, {
    required bool artist,
    int? queueId,
  }) async {
    disliked.add((r.id, artist));
    return DislikeUndo();
  }

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

DaylistState _state(List<Track> tracks, {bool tooFew = false, int slot = 5}) =>
    DaylistState(
      result: DaylistResult(
        slotIndex: slot,
        items: [for (final t in tracks) DaylistItem.own(t)],
        genres: const ['lo-fi', 'jazz', 'soul'],
        tooFew: tooFew,
      ),
      slot: DaylistConfig.defaults().slots[slot],
      slotIndex: slot,
      nextChange: DateTime(2026, 11, 9, 0),
    );

/// Own, suggested, own, own: the row N of the list is the queue entry N-1.
DaylistState _mixed(List<Track> rows) {
  final d = _state(rows);
  return DaylistState(
    result: DaylistResult(
      slotIndex: 5,
      items: [
        DaylistItem.own(rows[0]),
        DaylistItem.suggested(const SuggestionCandidate(_online, 's', RadioKind.song)),
        DaylistItem.own(rows[1]),
        DaylistItem.own(rows[2]),
      ],
      genres: d.result.genres,
      tooFew: false,
    ),
    slot: d.slot,
    slotIndex: 5,
    nextChange: d.nextChange,
  );
}

const _online = YtResult(
  id: 'v1',
  title: 'Online',
  channel: 'Ch',
  artists: ['Band'],
  duration: Duration(seconds: 90),
);

void main() {
  late Harness h;
  late _FakeActions actions;
  late _FakeSuggest suggest;

  Future<void> pump(
    WidgetTester tester,
    Widget child,
    DaylistState? Function(List<Track>) state, {
    List<Override> extra = const [],
    DaylistNotifier Function(List<Track> rows)? notifier,
  }) async {
    tester.view.physicalSize = const Size(600, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    h = await Harness.create(tester, tracks: 3);
    final rows = (await tester.runAsync(() => h.db.select(h.db.tracks).get()))!;
    actions = _FakeActions();
    suggest = _FakeSuggest();
    await h.pump(
      tester,
      child,
      extraOverrides: [
        daylistProvider.overrideWith(() => notifier?.call(rows) ?? _FakeDaylist(state(rows))),
        daylistActionsProvider.overrideWithValue(actions),
        suggestionActionsProvider.overrideWithValue(suggest),
        daylistClockProvider.overrideWithValue(() => DateTime(2026, 12, 15, 16)),
        ...extra,
      ],
    );
    await tester.pump();
  }

  testWidgets('card: shown with the change hour, hidden when off or too few', (
    tester,
  ) async {
    await pump(tester, const Scaffold(body: DaylistCard()), _state);
    expect(find.text('3 brani'), findsOneWidget);
    expect(find.text('cambia alle 05:00'), findsOneWidget);
    expect(
      find.textContaining('Tarda sera, Lo-Fi, Jazz, Soul'),
      findsOneWidget,
    );
    await tester.tap(find.byTooltip('Riproduci la daylist'));
    expect(actions.calls, [null]);
    await h.dispose(tester);

    await pump(tester, const Scaffold(body: DaylistCard()), (_) => null);
    expect(find.byType(InkWell), findsNothing);
    await h.dispose(tester);

    await pump(
      tester,
      const Scaffold(body: DaylistCard()),
      (_) => _state(const [], tooFew: true),
    );
    expect(find.byType(InkWell), findsNothing);
    await h.dispose(tester);
  });

  testWidgets(
    'card: a tap anywhere opens the daylist, the play button only plays',
    (tester) async {
      await pump(tester, const Scaffold(body: DaylistCard()), _state);
      await tester.tap(find.byTooltip('Riproduci la daylist'));
      await tester.pump();
      expect(actions.calls, [null]);
      expect(find.byType(DaylistScreen), findsNothing);
      expect(
        tester.widget<InkWell>(find.byKey(const ValueKey('daylist-card'))).canRequestFocus,
        isTrue,
      );
      final card = tester.getRect(find.byKey(const ValueKey('daylist-card')));
      await tester.tapAt(Offset(card.right - 90, card.center.dy));
      await tester.pumpAndSettle();
      expect(find.byType(DaylistScreen), findsOneWidget);
      await h.dispose(tester);
    },
  );

  testWidgets(
    'screen: title and Play call the actions; Casuale only toggles the daylist mode, starts nothing (D-534)',
    (tester) async {
      await pump(tester, const DaylistScreen(), _state);
      expect(find.text('Tarda sera, Lo-Fi, Jazz, Soul'), findsOneWidget);
      expect(find.textContaining('Solo 3 brani'), findsOneWidget);
      expect(find.text('Daylist'), findsOneWidget);
      expect(find.text('3 brani, 10 min'), findsOneWidget);
      await tester.tap(find.byTooltip('Riproduci'));
      final c = ProviderScope.containerOf(
        tester.element(find.byType(DaylistScreen)),
      );
      await tester.runAsync(() async {
        await tester.tap(find.byType(ShufflePill));
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await tester.pump(const Duration(milliseconds: 100));
      expect(actions.calls, [null]);
      expect(c.read(listShuffleProvider(daylistListKey)), ShuffleMode.shuffle);
      expect(
        h.handler.shuffleEnabled,
        isFalse,
        reason: 'the playing queue is untouched',
      );
      expect(h.handler.isPlaying, isFalse);
      expect(find.text('Si aggiorna alle 05:00 con «Mattina presto»'), findsOneWidget);
      await h.dispose(tester);
    },
  );

  testWidgets(
    'screen: a suggested row has a clean label and a menu with Non mi piace',
    (tester) async {
      const yt = YtResult(
        id: 'v1',
        title: 'Online',
        channel: 'Ch',
        artists: ['Band'],
        duration: Duration(seconds: 90),
      );
      final handle = tester.ensureSemantics();
      await pump(tester, const DaylistScreen(), (rows) {
        final d = _state(rows);
        return DaylistState(
          result: DaylistResult(
            slotIndex: 5,
            items: [
              DaylistItem.suggested(
                const SuggestionCandidate(yt, 's', RadioKind.song),
              ),
              ...d.result.items,
            ],
            genres: d.result.genres,
            tooFew: false,
          ),
          slot: d.slot,
          slotIndex: 5,
          nextChange: d.nextChange,
        );
      });
      expect(
        find.bySemanticsLabel(RegExp(r'^Online\nCh, 1:30\nSuggerito$')),
        findsOneWidget,
      );
      await tester.tap(find.descendant(of: find.byType(OnlineSongRow), matching: find.byTooltip('Altre azioni')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('dislike-artist')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('dislike-track')));
      await tester.pumpAndSettle();
      expect(suggest.disliked, [('v1', false)]);
      handle.dispose();
      await h.dispose(tester);
    },
  );

  test('genreDisplay uses the readable names inside longer keys', () {
    expect(genreDisplay('r and b soul'), 'R&B soul');
    expect(genreDisplay('lo fi beats'), 'Lo-Fi beats');
    expect(genreDisplay('hip hop soul'), 'Hip hop soul');
    expect(genreDisplay('r and b'), 'R&B');
    expect(genreDisplay('jazz'), 'Jazz');
  });

  group('settings', () {
    Future<void> open(WidgetTester tester) async {
      await pump(
        tester,
        const Scaffold(body: SettingsScreen(initial: SettingsPage.daylist)),
        (_) => null,
      );
      await tester.pumpAndSettle();
    }

    testWidgets('the slot row label says when it has too few songs', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pump(
        tester,
        const Scaffold(body: SettingsScreen(initial: SettingsPage.daylist)),
        (_) => _state(const [], tooFew: true),
      );
      await tester.pumpAndSettle();
      expect(
        find.bySemanticsLabel(RegExp(r'Tarda sera.*Meno di 15 brani')),
        findsOneWidget,
      );
      handle.dispose();
      await h.dispose(tester);
    });

    testWidgets(
      'switch turns a slot off; the start hour keeps the neighbours',
      (tester) async {
        await open(tester);
        expect(find.text('Tarda sera'), findsOneWidget);
        await tester.tap(find.byKey(const ValueKey('daylist-switch-1')));
        await tester.pumpAndSettle();
        expect(h.store.readDaylistConfig().slots[1].enabled, isFalse);

        // Slot 5 (22:00) sits between 19:00 and 00:00: 23:00 is fine, then 00:00 is not.
        await tester.tap(find.byKey(const ValueKey('daylist-slot-5')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('daylist-later')));
        await tester.pumpAndSettle();
        expect(h.store.readDaylistConfig().slots[5].startHour, 23);
        expect(
          tester
              .widget<IconButton>(find.byKey(const ValueKey('daylist-later')))
              .onPressed,
          isNull,
        );
        await h.dispose(tester);
      },
    );

    testWidgets('reset asks first and restores the defaults', (tester) async {
      await open(tester);
      await tester.tap(find.byKey(const ValueKey('daylist-switch-1')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('settings-more-avd')));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Ripristina i valori di serie'),
        200,
      );
      await tester.tap(find.text('Ripristina i valori di serie'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Annulla'));
      await tester.pumpAndSettle();
      expect(h.store.readDaylistConfig().slots[1].enabled, isFalse);

      await tester.tap(find.text('Ripristina i valori di serie'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ripristina'));
      await tester.pumpAndSettle();
      expect(h.store.readDaylistConfig().slots[1].enabled, isTrue);
      await h.dispose(tester);
    });

    testWidgets('mood table: search filters and a mood chip is saved', (
      tester,
    ) async {
      await open(tester);
      await tester.tap(find.byKey(const ValueKey('settings-more-avd')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Genere e umore'));
      await tester.pumpAndSettle();
      expect(find.text('17 di 17 generi'), findsOneWidget);
      await tester.enterText(
        find.byKey(const ValueKey('daylist-genre-search')),
        'jaz',
      );
      await tester.pumpAndSettle();
      expect(find.text('1 di 17 generi'), findsOneWidget);
      await tester.tap(
        find.byKey(const ValueKey('daylist-genre-jazz-energetic')),
      );
      await tester.pumpAndSettle();
      expect(h.store.readMoodTable().moodsOf('jazz'), contains(Mood.energetic));
      await h.dispose(tester);
    });

    testWidgets('mood table: a chip is a button TalkBack reads and toggles', (tester) async {
      final handle = tester.ensureSemantics();
      await open(tester);
      await tester.tap(find.byKey(const ValueKey('settings-more-avd')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Genere e umore'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const ValueKey('daylist-genre-search')), 'jaz');
      await tester.pumpAndSettle();
      final chip = find.semantics.byLabel('Jazz, Energico');
      expect(chip, findsOne);
      expect(chip.evaluate().single, isSemantics(isButton: true, isSelected: false, hasTapAction: true));
      tester.semantics.tap(chip);
      await tester.pumpAndSettle();
      expect(chip.evaluate().single, isSemantics(isSelected: true));
      expect(h.store.readMoodTable().moodsOf('jazz'), contains(Mood.energetic));
      handle.dispose();
      await h.dispose(tester);
    });

    testWidgets('mood table: a style inherits its genre until it has its own moods', (tester) async {
      await open(tester);
      await tester.tap(find.byKey(const ValueKey('settings-more-avd')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Genere e umore'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const ValueKey('daylist-genre-search')), 'cool jazz');
      await tester.pumpAndSettle();
      expect(find.text('Ereditati da Jazz'), findsOneWidget);
      expect(find.byKey(const ValueKey('daylist-genre-jazz.swing-calm')), findsNothing);
      await tester.tap(find.byKey(const ValueKey('daylist-genre-jazz.cool-calm')));
      await tester.pumpAndSettle();
      expect(find.text('Ereditati da Jazz'), findsNothing);
      expect(h.store.readMoodTable().moodsOf('cool jazz'), contains(Mood.calm));
      expect(h.store.readMoodTable().moodsOf('jazz'), isNot(contains(Mood.calm)));
      await tester.tap(find.byKey(const ValueKey('daylist-genre-jazz.cool-restore')));
      await tester.pumpAndSettle();
      expect(find.text('Ereditati da Jazz'), findsOneWidget);
      expect(h.store.readMoodTable().knows('cool jazz'), isFalse);
      await h.dispose(tester);
    });

    testWidgets('slot editor: the picker opens a big genre on its styles; an old saved choice keeps a name', (tester) async {
      await open(tester);
      await tester.tap(find.byKey(const ValueKey('daylist-slot-5')));
      await tester.pumpAndSettle();
      // Saved before the update: «lo-fi» reads as the style, «soul» as written.
      expect(find.byKey(const ValueKey('daylist-prefer-lo-fi')), findsOneWidget);
      expect(find.text('Lo-fi'), findsOneWidget);
      expect(find.text('Soul'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('daylist-add-prefer')));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text('Rock'), 200, scrollable: find.byType(Scrollable).first);
      await tester.tap(find.text('Rock'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text('Grunge'), 100, scrollable: find.byType(Scrollable).first);
      await tester.tap(find.text('Grunge'));
      await tester.pumpAndSettle();
      expect(h.store.readDaylistConfig().slots[5].prefer, {'lo-fi', 'jazz', 'soul', 'grunge'});
      await h.dispose(tester);
    });
  });

  for (final (name, size) in const [('phone', Size(400, 1600)), ('desktop', Size(1280, 1000))]) {
    testWidgets('a tap on row N plays index N-1 of the mixed list ($name)', (tester) async {
      await pump(tester, const DaylistScreen(), _mixed);
      tester.view.physicalSize = size;
      await tester.pumpAndSettle();
      for (final title in ['Song 0', 'Online', 'Song 1', 'Song 2']) {
        await tester.tap(find.text(title));
        await tester.pump(const Duration(milliseconds: 500));
      }
      expect(actions.calls, [0, 1, 2, 3]);
      await h.dispose(tester);
    });
  }

  testWidgets('a bulk action works on the picked rows only (desktop)', (tester) async {
    await pump(tester, const DaylistScreen(), _mixed);
    tester.view.physicalSize = const Size(1280, 1000);
    await tester.pumpAndSettle();
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.tap(find.text('Song 0'));
    await tester.tap(find.text('Song 2'));
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pumpAndSettle();
    expect(find.text('2 selezionati'), findsOneWidget);
    expect(actions.calls, isEmpty);
    await tester.tap(find.byTooltip('Aggiungi ai preferiti'));
    var favorites = <String>[];
    for (var i = 0; i < 50 && favorites.length < 2; i++) {
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 10));
        favorites = [for (final t in await h.db.select(h.db.tracks).get()) if (t.isFavorite) t.title];
      });
      await tester.pump();
    }
    expect(favorites, unorderedEquals(['Song 0', 'Song 2']));
    await tester.pump(const Duration(seconds: 10));
    await h.dispose(tester);
  });

  testWidgets('phone: a long press picks own songs, suggested rows are inert meanwhile', (tester) async {
    await pump(tester, const DaylistScreen(), _mixed);
    tester.view.physicalSize = const Size(400, 1600);
    await tester.pumpAndSettle();
    await tester.longPress(find.text('Song 0'));
    await tester.pumpAndSettle();
    expect(find.text('1 selezionato'), findsOneWidget);
    await tester.tap(find.text('Song 2'));
    await tester.pumpAndSettle();
    expect(find.text('2 selezionati'), findsOneWidget);
    await tester.tap(find.text('Online'), warnIfMissed: false);
    await tester.longPress(find.text('Online'), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(actions.calls, isEmpty);
    expect(find.byKey(const ValueKey('dislike-track')), findsNothing);
    expect(find.descendant(of: find.byType(OnlineSongRow), matching: find.byTooltip('Altre azioni')), findsNothing);
    await h.dispose(tester);
  });

  testWidgets('50 songs: the last rows are not built at opening', (tester) async {
    await pump(tester, const DaylistScreen(), (rows) => _state([
      for (var i = 0; i < 50; i++) rows[0].copyWith(id: 100 + i, title: 'Lazy $i'),
    ]));
    tester.view.physicalSize = const Size(400, 800);
    await tester.pumpAndSettle();
    expect(find.text('Lazy 0'), findsOneWidget);
    expect(find.text('Lazy 49', skipOffstage: false), findsNothing);
    await h.dispose(tester);
  });

  for (final entry in const ['Rigenera', 'Salva come playlist']) {
    testWidgets('⋮ «$entry» still works when the slot turns off under the sheet', (tester) async {
      await pump(tester, const DaylistScreen(), _state);
      await tester.tap(find.byKey(const ValueKey('daylist-more')));
      await tester.pumpAndSettle();
      final c = ProviderScope.containerOf(tester.element(find.byType(DaylistScreen)));
      c.read(daylistProvider.notifier).state = const AsyncData(null);
      await tester.pumpAndSettle();
      await tester.tap(find.text(entry));
      await tester.pumpAndSettle();
      if (entry == 'Rigenera') {
        expect(actions.regenerated, 1);
      } else {
        expect(find.byType(TextField), findsOneWidget);
        await tester.tap(find.text('Annulla'));
        await tester.pumpAndSettle();
      }
      await h.dispose(tester);
    });
  }

  testWidgets('total length: trimmed own songs and suggested ones', (tester) async {
    await pump(tester, const DaylistScreen(), (rows) => _mixed([rows[0].copyWith(trimEndMs: const Value(65000)), rows[1], rows[2]]));
    // 1:05 + 3:05 + 3:05 + 1:30.
    expect(find.text('4 brani, 9 min'), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('the bar says «Daylist» before any scroll', (tester) async {
    final handle = tester.ensureSemantics();
    await pump(tester, const DaylistScreen(), _state);
    await tester.pumpAndSettle();
    // A title that waits for the scroll has no semantics node yet.
    expect(find.bySemanticsLabel('Daylist'), findsOneWidget);
    handle.dispose();
    await h.dispose(tester);
  });

  testWidgets('desktop: a suggested row has its number in the list', (tester) async {
    await pump(tester, const DaylistScreen(), _mixed);
    tester.view.physicalSize = const Size(1280, 1000);
    await tester.pumpAndSettle();
    expect(find.descendant(of: find.byType(OnlineSongRow), matching: find.text('2')), findsOneWidget);
    await h.dispose(tester);
  });

  group('states', () {
    testWidgets('no visible songs left: «Pochi brani», no page', (tester) async {
      await pump(tester, const DaylistScreen(), (_) => _state(const []));
      expect(find.text('Pochi brani per «Tarda sera»'), findsOneWidget);
      expect(find.byTooltip('Riproduci'), findsNothing);
      await h.dispose(tester);
    });

    testWidgets('a failed reload keeps the page', (tester) async {
      await pump(
        tester,
        const DaylistScreen(),
        (_) => null,
        notifier: (rows) => _Rebuilt(() async => _state(rows), () async => throw StateError('reload')),
      );
      final c = ProviderScope.containerOf(tester.element(find.byType(DaylistScreen)));
      c.invalidate(daylistProvider);
      await tester.pump();
      await tester.pump();
      expect(find.text('Song 0'), findsOneWidget);
      expect(find.byType(ErrorState), findsNothing);
      await h.dispose(tester);
    });

    testWidgets('«Riprova» shows the skeleton; the automatic retries do not', (tester) async {
      final asked = Completer<DaylistState?>();
      var builds = 0;
      await pump(
        tester,
        const DaylistScreen(),
        (_) => null,
        notifier: (_) => _Failing(() => builds++, then: () => builds > 2 ? asked.future : null),
      );
      await tester.pump();
      expect(find.byType(ErrorState), findsOneWidget);
      // The first automatic retry (200 ms) fails too: still the error.
      await tester.pump(const Duration(milliseconds: 250));
      expect(builds, 2);
      expect(find.byType(ErrorState), findsOneWidget);
      expect(find.byType(Skeleton), findsNothing);
      await tester.tap(find.text('Riprova'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(Skeleton), findsOneWidget);
      expect(find.byType(ErrorState), findsNothing);
      asked.complete(null);
      await tester.pumpAndSettle();
      expect(find.byType(Skeleton), findsNothing);
      await h.dispose(tester);
    });

    Future<void> open(WidgetTester tester, DaylistNotifier Function() notifier) => pump(
      tester,
      const DaylistScreen(),
      (_) => null,
      notifier: (_) => notifier(),
    );

    testWidgets('loading: skeleton, not the empty page', (tester) async {
      final handle = tester.ensureSemantics();
      final gate = Completer<DaylistState?>();
      await open(tester, () => _Pending(gate.future));
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(Skeleton), findsOneWidget);
      expect(find.bySemanticsLabel('Caricamento…'), findsOneWidget);
      expect(find.byType(EmptyState), findsNothing);
      expect(find.byTooltip('Impostazioni daylist'), findsOneWidget);
      handle.dispose();
      gate.complete(null);
      await h.dispose(tester);
    });

    testWidgets('error: «Riprova» builds again, settings stay at hand', (tester) async {
      var builds = 0;
      await open(tester, () => _Failing(() => builds++));
      await tester.pump();
      expect(find.byType(ErrorState), findsOneWidget);
      expect(find.byType(EmptyState), findsNothing);
      expect(find.widgetWithText(OutlinedButton, 'Impostazioni daylist'), findsOneWidget);
      final before = builds;
      await tester.tap(find.text('Riprova'));
      await tester.pump();
      expect(builds, greaterThan(before));
      await h.dispose(tester);
    });

    testWidgets('slot off: says which one and opens the settings', (tester) async {
      await open(tester, () => _FakeDaylist(null));
      await tester.pump();
      // The clock is at 16:00.
      expect(find.text('La fascia «Tardo pomeriggio» è spenta'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Impostazioni daylist'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('daylist-switch-0')), findsOneWidget);
      await h.dispose(tester);
    });

    testWidgets('too few songs: says why, no ⋮', (tester) async {
      await pump(tester, const DaylistScreen(), (_) => _state(const [], tooFew: true));
      expect(find.text('Pochi brani per «Tarda sera»'), findsOneWidget);
      expect(find.textContaining('meno di 15'), findsOneWidget);
      expect(find.byKey(const ValueKey('daylist-more')), findsNothing);
      await h.dispose(tester);
    });
  });

  testWidgets('phone rows: the length after the artist, the ⋮ of both kinds in one column', (tester) async {
    await pump(tester, const DaylistScreen(), _mixed);
    tester.view.physicalSize = const Size(360, 1600);
    await tester.pumpAndSettle();
    expect(find.text(', 3:05'), findsNWidgets(3));
    Finder more(Type row) => find.descendant(of: find.byType(row), matching: find.byTooltip('Altre azioni'));
    expect(tester.getCenter(more(OnlineSongRow)).dx, tester.getCenter(more(LiveTrackRow).first).dx);
    tester.view.physicalSize = const Size(1280, 1000);
    await tester.pumpAndSettle();
    expect(find.text(', 3:05'), findsNothing);
    expect(tester.getCenter(more(OnlineSongRow)).dx, tester.getCenter(more(LiveTrackRow).first).dx);
    await h.dispose(tester);
  });

  testWidgets('menu «Rigenera» calls regenerate once', (tester) async {
    await pump(tester, const DaylistScreen(), _state);
    await tester.tap(find.byKey(const ValueKey('daylist-more')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rigenera'));
    await tester.pumpAndSettle();
    expect(actions.regenerated, 1);
    await h.dispose(tester);
  });

  group('save as playlist', () {
    Future<void> openDialog(WidgetTester tester) async {
      await tester.tap(find.byKey(const ValueKey('daylist-more')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Salva come playlist'));
      await tester.pumpAndSettle();
    }

    testWidgets('menu, prefilled name and note, then a message that opens the playlist', (tester) async {
      await pump(tester, const DaylistScreen(), _state);
      await openDialog(tester);
      expect(find.widgetWithText(TextField, 'Tarda sera, 15 dic'), findsOneWidget);
      expect(find.textContaining('una copia che non cambia più'), findsOneWidget);
      await tester.tap(find.text('Salva'));
      await pumpUntil(tester, () => find.text('Playlist «Tarda sera, 15 dic» creata').evaluate().isNotEmpty);
      expect(find.text('Playlist «Tarda sera, 15 dic» creata'), findsOneWidget);
      final saved = (await tester.runAsync(() => h.db.select(h.db.playlists).get()))!;
      expect(saved.map((p) => p.name), ['Tarda sera, 15 dic']);
      await tester.pump(const Duration(seconds: 1));
      await tester.tap(find.text('Apri'));
      await tester.pumpAndSettle();
      expect(find.byType(PlaylistDetailScreen), findsOneWidget);
      await h.dispose(tester);
    });

    testWidgets('cancel creates nothing', (tester) async {
      await pump(tester, const DaylistScreen(), _state);
      await openDialog(tester);
      await tester.tap(find.text('Annulla'));
      await tester.pumpAndSettle();
      final saved = (await tester.runAsync(() => h.db.select(h.db.playlists).get()))!;
      expect(saved, isEmpty);
      expect(find.textContaining('creata'), findsNothing);
      await h.dispose(tester);
    });

    testWidgets('a failed save shows the error and no playlist message', (tester) async {
      await pump(
        tester,
        const DaylistScreen(),
        _state,
        extra: [daylistSaveProvider.overrideWithValue(_FailingSave())],
      );
      await openDialog(tester);
      await tester.tap(find.text('Salva'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('Impossibile salvare la playlist. Riprova.'), findsOneWidget);
      expect(find.textContaining('creata'), findsNothing);
      await h.dispose(tester);
    });

    testWidgets('no ⋮ when the daylist has too few songs', (tester) async {
      await pump(tester, const DaylistScreen(), (_) => _state(const [], tooFew: true));
      expect(find.byKey(const ValueKey('daylist-more')), findsNothing);
      await h.dispose(tester);
    });

    testWidgets('no ⋮ without a daylist', (tester) async {
      await pump(tester, const DaylistScreen(), (_) => null);
      expect(find.byKey(const ValueKey('daylist-more')), findsNothing);
      expect(find.byTooltip('Impostazioni daylist'), findsOneWidget);
      await h.dispose(tester);
    });
  });

  testWidgets('a swipe on a daylist row queues the track (R-220)', (
    tester,
  ) async {
    // A phone: on a desktop the own rows are dragged to the sidebar, as in a playlist.
    debugIsDesktopOverride = false;
    addTearDown(() => debugIsDesktopOverride = null);
    await pump(tester, const DaylistScreen(), _state);
    expect(find.byType(SwipeToQueue), findsWidgets);
    final y = tester.getCenter(find.text('Song 0')).dy;
    await tester.dragFrom(Offset(150, y), const Offset(300, 0));
    await tester.pump(const Duration(milliseconds: 600));
    expect(h.handler.queueIds, hasLength(1));
    await h.dispose(tester);
  });
}
