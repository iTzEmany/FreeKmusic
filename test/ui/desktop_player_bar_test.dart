import 'package:codecore/core/audio/queue_id.dart';
import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/ui/shell/desktop_player_bar.dart';
import 'package:codecore/ui/widgets/quality_tag.dart';
import 'package:codecore/ui/widgets/seek_bar.dart';
import 'package:codecore/ui/widgets/speed_button.dart';
import 'package:drift/drift.dart' show Value;
import 'package:codecore/data/repositories/track_kinds.dart' show kStreamKind;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';

Future<void> _settle(WidgetTester t) async {
  await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
  for (var i = 0; i < 3; i++) {
    await t.pump(const Duration(milliseconds: 300));
  }
}

void main() {
  /// The bar over a queue of [tracks] songs, the first one playing.
  Future<Harness> openBar(WidgetTester t, {int tracks = 3, bool stream = false, double width = 1280}) async {
    t.view.physicalSize = Size(width, 800);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final h = await Harness.create(t, tracks: tracks);
    if (stream) {
      await t.runAsync(() => h.db.update(h.db.tracks).write(const TracksCompanion(kind: Value(kStreamKind))));
    }
    final rows = await t.runAsync(() => h.db.select(h.db.tracks).get());
    await t.runAsync(() => h.handler.playQueue([for (final r in rows!) QueueId(r.id)], 0));
    await h.pump(
      t,
      const Scaffold(
        body: Align(alignment: Alignment.bottomCenter, child: DesktopPlayerBar()),
      ),
    );
    await _settle(t);
    return h;
  }

  Future<void> tapTip(WidgetTester t, String tip) async {
    await t.tap(find.byTooltip(tip));
    await _settle(t);
  }

  testWidgets('play/pause toggles playback', (t) async {
    final h = await openBar(t);
    expect(h.backend.playing, isTrue, reason: 'playQueue starts playing');
    await tapTip(t, 'Pausa');
    expect(h.backend.playing, isFalse);
    await tapTip(t, 'Riproduci');
    expect(h.backend.playing, isTrue);
    await h.dispose(t);
  });

  testWidgets('Repeat announces its mode', (t) async {
    final h = await openBar(t);
    expect(find.byTooltip('Ripeti: spenta'), findsOneWidget);
    await tapTip(t, 'Ripeti: spenta');
    expect(find.byTooltip('Ripeti: tutto'), findsOneWidget);
    await h.dispose(t);
  });

  testWidgets('next and previous move through the queue', (t) async {
    final h = await openBar(t);
    await tapTip(t, 'Brano successivo');
    expect(h.handler.currentIndex, 1);
    expect(find.text('Song 1'), findsWidgets);
    await tapTip(t, 'Brano precedente');
    expect(h.handler.currentIndex, 0);
    await h.dispose(t);
  });

  testWidgets('the heart favourites the playing song', (t) async {
    final h = await openBar(t);
    await tapTip(t, 'Aggiungi ai preferiti');
    final row = await t.runAsync(
      () => (h.db.select(h.db.tracks)..where((r) => r.title.equals('Song 0'))).getSingle(),
    );
    expect(row!.isFavorite, isTrue);
    expect(find.byTooltip('Rimuovi dai preferiti'), findsOneWidget);
    await h.dispose(t);
  });

  testWidgets('the heart is there for a streamed track too and favourites it', (t) async {
    final h = await openBar(t, tracks: 1, stream: true);
    await tapTip(t, 'Aggiungi ai preferiti');
    final row = await t.runAsync(() => h.db.select(h.db.tracks).getSingle());
    expect(row!.isFavorite, isTrue);
    await h.dispose(t);
  });

  testWidgets('timer and queue sit in the bar next to lyrics and devices', (t) async {
    final h = await openBar(t);
    expect(find.byKey(const Key('np-sleep-chip')), findsOneWidget);
    for (final tip in ['Testo', 'Coda', 'Dispositivi']) {
      expect(find.byTooltip(tip), findsOneWidget, reason: tip);
    }
    await h.dispose(t);
  });

  testWidgets('at 800 px the bar does not overflow and keeps lyrics, queue and devices', (t) async {
    final h = await openBar(t, width: 800);
    expect(t.takeException(), isNull);
    expect(find.byKey(const Key('np-sleep-chip')), findsNothing);
    for (final tip in ['Testo', 'Coda', 'Dispositivi']) {
      expect(find.byTooltip(tip), findsOneWidget, reason: tip);
    }
    await h.dispose(t);
  });

  testWidgets('the volume slider sets the volume, mute zeroes it and restores it', (t) async {
    final h = await openBar(t);
    final volume = find.byType(Slider).last; // the first one is the seek line
    final start = t.widget<Slider>(volume).value;
    expect(start, greaterThan(0));
    await t.drag(volume, const Offset(-1000, 0));
    await _settle(t);
    expect(h.backend.volumes.last, 0.0);
    await t.tap(volume);
    await _settle(t);
    expect(h.backend.volumes.last, closeTo(0.5, 0.05));
    await tapTip(t, 'Muto');
    expect(h.backend.volumes.last, 0.0);
    await tapTip(t, 'Muto');
    expect(h.backend.volumes.last, greaterThan(0));
    await h.dispose(t);
  });

  for (final w in [840.0, 1000.0, 1100.0, 1199.0, 1200.0, 1440.0]) {
    testWidgets('at $w px the seek line has room and every control is there', (t) async {
      final h = await openBar(t, width: w);
      expect(t.takeException(), isNull);
      expect(t.getSize(find.byType(SeekBar)).width, greaterThanOrEqualTo(w < 1200 ? w - 130 : 260));
      expect(t.getSize(find.byType(DesktopPlayerBar)).height, 80);
      expect(find.byType(QualityTag), findsOneWidget);
      expect(find.byType(SpeedButton), findsOneWidget);
      for (final tip in ['Brano precedente', 'Brano successivo', 'Ripeti: spenta', 'Testo', 'Coda', 'Dispositivi']) {
        expect(find.byTooltip(tip), findsOneWidget, reason: tip);
      }
      expect(find.byType(Slider), findsAtLeastNWidgets(1));
      await h.dispose(t);
    });
  }
}
