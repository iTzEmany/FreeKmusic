import 'dart:async';

import 'package:codecore/core/audio/queue_id.dart';
import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/providers/preview_providers.dart';
import 'package:codecore/services/audio/audio_backend.dart';
import 'package:codecore/ui/widgets/trim_preview.dart';
import 'package:codecore/ui/widgets/trim_sheet.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app_harness.dart';
import '../support/fake_backend.dart';

Future<void> _settle(WidgetTester tester) async {
  // fixed wait: the in-memory DB answers in real time
  await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 120)));
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pump(const Duration(milliseconds: 300));
}

void main() {
  late Harness h;
  late List<FakeBackend> previews;

  // Track 0 lasts 3:05; trimmed 0:35..3:50 is not possible on it, so 0:35..2:50 (170000).
  Future<void> open(WidgetTester tester, {bool playing = true}) async {
    tester.view.physicalSize = const Size(700, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    previews = [];
    h = await Harness.create(tester, tracks: 1);
    await h.db.update(h.db.tracks).write(const TracksCompanion(trimStartMs: Value(35000), trimEndMs: Value(170000)));
    final t0 = (await tester.runAsync(() => h.db.select(h.db.tracks).getSingle()))!;
    await h.pump(
      tester,
      Builder(builder: (c) => TextButton(onPressed: () => showTrimSheet(c, t0), child: const Text('open'))),
      extraOverrides: [
        previewBackendFactoryProvider.overrideWithValue(() {
          final b = FakeBackend();
          previews.add(b);
          return b;
        }),
      ],
    );
    if (playing) {
      await tester.runAsync(() => h.handler.playQueue([QueueId(t0.id)], 0));
      await _settle(tester);
      expect(h.handler.isPlaying, isTrue);
    }
    await tester.tap(find.text('open'));
    await _settle(tester);
  }

  testWidgets('«Ascolta la fine» plays the 5 s before the end point; the main player pauses', (tester) async {
    await open(tester);
    final mainLoads = h.backend.loaded.length;
    await tester.tap(find.text('Ascolta la fine'));
    await _settle(tester);
    expect(previews, hasLength(1));
    expect(previews.single.loaded, ['/m/t0.mp3']);
    expect(previews.single.loadClips, [const Clip(startMs: 165000, endMs: 170000)]);
    expect(previews.single.playing, isTrue);
    expect(h.handler.isPlaying, isFalse);
    expect(h.backend.loaded.length, mainLoads); // the queue's player was not touched
    await h.dispose(tester);
  });

  testWidgets('«Ascolta dall\'inizio» plays start..start+5 s on a new backend each time', (tester) async {
    await open(tester);
    await tester.tap(find.text('Ascolta dall’inizio'));
    await _settle(tester);
    await tester.tap(find.text('Ascolta la fine'));
    await _settle(tester);
    expect(previews[0].loadClips, [const Clip(startMs: 35000, endMs: 40000)]);
    expect(previews[0].disposed, isTrue);
    expect(previews[1].loadClips, [const Clip(startMs: 165000, endMs: 170000)]);
    await h.dispose(tester);
  });

  testWidgets('closing disposes the preview backend and the main player carries on at its place', (tester) async {
    await open(tester);
    final queueBefore = h.handler.queueIds;
    final track = h.handler.currentIndex;
    await tester.tap(find.text('Ascolta la fine'));
    await _settle(tester);
    await tester.tap(find.text('Annulla'));
    await _settle(tester);
    expect(previews.single.disposed, isTrue);
    expect(h.handler.isPlaying, isTrue);
    expect(h.handler.queueIds, queueBefore);
    expect(h.handler.currentIndex, track);
    // Never touched the listening history.
    expect(await tester.runAsync(() => h.db.select(h.db.plays).get()), isEmpty);
    await h.dispose(tester);
  });

  testWidgets('a main player that was paused stays paused', (tester) async {
    await open(tester, playing: false);
    await tester.tap(find.text('Ascolta la fine'));
    await _settle(tester);
    await tester.tap(find.text('Annulla'));
    await _settle(tester);
    expect(h.handler.isPlaying, isFalse);
    await h.dispose(tester);
  });

  test('closing while the main player is still pausing hands it back afterwards', () async {
    final pause = Completer<bool>();
    var resumed = 0;
    final p = TrimPreview(FakeBackend.new, pauseMain: () => pause.future, resumeMain: () async => resumed++);
    final playing = p.play('/a.mp3', 0, 5000);
    await p.close();
    expect(resumed, 0);
    pause.complete(true);
    await playing;
    expect(resumed, 1);
  });

  test('two plays in the same window leave one backend', () async {
    final made = <FakeBackend>[];
    final p = TrimPreview(() => FakeBackend()..also(made), pauseMain: () async => false, resumeMain: () async {});
    await Future.wait([p.play('/a.mp3', 0, 5000), p.play('/a.mp3', 0, 5000)]);
    expect(made, hasLength(1));
    await p.close();
    expect(made.single.disposed, isTrue);
  });

  test('a load that throws something else is logged, not thrown', () async {
    final p = TrimPreview(_ThrowingBackend.new, pauseMain: () async => false, resumeMain: () async {});
    await p.play('/a.mp3', 0, 5000);
    await p.close();
  });
}

class _ThrowingBackend extends FakeBackend {
  @override
  Future<void> load(String filePath, {Clip? clip}) async => throw StateError('disposed');
}

extension on FakeBackend {
  void also(List<FakeBackend> into) => into.add(this);
}
