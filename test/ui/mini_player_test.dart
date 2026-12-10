import 'package:codecore/core/audio/queue_id.dart';
import 'package:codecore/data/repositories/stream_row_repository.dart';
import 'dart:async';

import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/providers/player_streams.dart' show onlineEntriesProvider;
import 'package:codecore/core/online/yt_types.dart';
import 'package:codecore/ui/shell/app_shell.dart';
import 'package:codecore/ui/widgets/mini_player.dart';
import 'package:drift/drift.dart' show Value;
import 'package:codecore/ui/widgets/marquee_text.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';
import '../support/fake_stream_preparer.dart';
import '../support/temp_dir.dart';
import '../support/wait_until.dart';

// The horizontal swipe is covered in transitions_characterization_test.dart.
Future<Harness> _shell(WidgetTester t, {double textScale = 1}) async {
  t.view.physicalSize = const Size(360, 800);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final h = await Harness.create(t, tracks: 2);
  final rows = await t.runAsync(() => h.db.select(h.db.tracks).get());
  await t.runAsync(
      () => h.handler.playQueue([for (final i in rows!.map((r) => r.id).toList()) QueueId(i)], 0));
  await h.pump(t, const AppShell(), textScale: textScale);
  await pumpUntil(t, () => find.descendant(of: find.byType(MiniPlayer), matching: find.text('Song 0')).evaluate().isNotEmpty,
      reason: 'the mini player shows the playing track');
  for (var i = 0; i < 3; i++) {
    await t.pump(const Duration(milliseconds: 300));
  }
  return h;
}

void main() {
  _favoriteSnackTest();
  testWidgets('textScale 2.0 on 360 px: mini player and dock do not overflow',
      (t) async {
    final h = await _shell(t, textScale: 2);
    expect(t.takeException(), isNull);
    expect(find.byType(MiniPlayer), findsOneWidget);
    await h.dispose(t);
  });

  testWidgets('a long title scrolls on one line (D-486)', (t) async {
    final longTitle = 'A very long title ' * 20;
    final h = await Harness.create(t, tracks: 1);
    await t.runAsync(() => h.db.update(h.db.tracks).write(TracksCompanion(title: Value(longTitle))));
    final rows = await t.runAsync(() => h.db.select(h.db.tracks).get());
    await t.runAsync(() => h.handler.playQueue([QueueId(rows!.first.id)], 0));
    await h.pump(t, const Scaffold(body: MiniPlayer()));
    await pumpUntil(t, () => find.widgetWithText(MarqueeText, longTitle).evaluate().isNotEmpty, reason: 'the long title shows');
    await t.pump(const Duration(milliseconds: 300));
    expect(find.widgetWithText(MarqueeText, longTitle), findsOneWidget);
    expect(t.widget<Text>(find.text(longTitle)).softWrap, isFalse);
    await h.dispose(t);
  });

  testWidgets('mini player says «Caricamento…» while a stream loads, the artist after', (t) async {
    final h = await Harness.create(t, radio: true);
    final dir = tempDir('mini_loading');
    final online = h.handler.online!;
    final preparer = FakeStreamPreparer(StreamRowRepository(h.db), dir);
    final gate = preparer.gates['youtube:v1'] = Completer<void>();
    final handler = h.handler..preparer = preparer;
    final id = online.register(const YtResult(
        id: 'v1', title: 'Online song', channel: 'Chan', artists: ['Ann'], duration: null));
    await h.pump(t, const Scaffold(body: MiniPlayer()), extraOverrides: [
      onlineEntriesProvider.overrideWithValue(online),
    ]);
    unawaited(handler.playQueue([id], 0));
    await pumpUntil(t, () => find.text('Online song').evaluate().isNotEmpty, reason: 'the online song shows');
    await t.pump(const Duration(milliseconds: 300));
    expect(find.text('Online song'), findsOneWidget);
    await t.pump(const Duration(milliseconds: 300));
    expect(find.text('Caricamento…'), findsOneWidget);
    expect(find.text('Ann'), findsNothing);
    expect(find.byKey(const ValueKey('mini-loading')), findsOneWidget);

    gate.complete();
    await pumpUntil(t, () => find.text('Ann').evaluate().isNotEmpty, reason: 'the artist replaces the loading text');
    for (var i = 0; i < 3; i++) {
      await t.pump(const Duration(milliseconds: 300));
    }
    expect(find.text('Caricamento…'), findsNothing);
    expect(find.text('Ann'), findsOneWidget);
    expect(find.byKey(const ValueKey('mini-loading')), findsNothing);
    expect(find.byTooltip('Aggiungi ai preferiti'), findsOneWidget); // the heart is there for a stream too

    await t.pumpWidget(const SizedBox());
    await h.dispose(t);
  });
}

void _favoriteSnackTest() {
  testWidgets('the mini player heart says «Aggiunto ai preferiti» with «Annulla»', (t) async {
    final h = await _shell(t);
    await t.tap(find.descendant(of: find.byType(MiniPlayer), matching: find.byTooltip('Aggiungi ai preferiti')));
    await pumpUntil(t, () => find.text('Aggiunto ai preferiti').evaluate().isNotEmpty, reason: 'the snackbar shows');
    await t.pump(const Duration(milliseconds: 300));
    expect(find.text('Aggiunto ai preferiti'), findsOneWidget);
    expect(find.text('Annulla'), findsOneWidget);
    await h.dispose(t);
  });
}
