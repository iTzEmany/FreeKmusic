import 'dart:async';
import 'dart:math';
import 'dart:typed_data';

import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/settings/settings_store.dart';
import 'package:codecore/providers/player_streams.dart' show currentTrackProvider, isPlayingProvider, playbackSpeedProvider, positionProvider;
import 'package:codecore/providers/settings_providers.dart';
import 'package:codecore/providers/spectrum_providers.dart';
import 'package:codecore/services/spectrum/spectrum_codec.dart';
import 'package:codecore/core/theme/cc_colors.dart';
import 'package:codecore/ui/screens/now_playing/spectrum_bars.dart';
import 'package:codecore/ui/theme/app_theme.dart';
import 'package:codecore/ui/widgets/spectrum_bars_painter.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/spectrum_support.dart';

class _Settings extends SettingsNotifier {
  _Settings(this.bars);
  final bool bars;
  @override
  AppSettings build() => AppSettings(playerBars: bars);
}

/// 100 frames (10 s): band b of frame f is loud from frame 50 on, quiet before.
final _data = SpectrumData(
  bands: spectrumBands,
  fps: spectrumFps,
  durationMs: 10000,
  frames: Uint8List.fromList([
    for (var f = 0; f < 100; f++)
      for (var b = 0; b < spectrumBands; b++) f < 50 ? 25 : 255,
  ]),
);

const _coverKey = ValueKey('cover');

class _Host {
  final position = StreamController<Duration>.broadcast();
  final playing = StreamController<bool>.broadcast();

  Future<void> pump(
    WidgetTester tester, {
    Track? track,
    SpectrumData? data,
    bool bars = true,
    bool square = false,
    bool play = true,
    bool still = false,
    bool visible = true,
    SpectrumStatus? status,
    double speed = 1,
    Size box = const Size(328, 340),
  }) async {
    final t = track ?? spectrumTrack(1);
    await tester.pumpWidget(ProviderScope(
      overrides: [
        settingsProvider.overrideWith(() => _Settings(bars)),
        // Both ids always: a test can change track.
        for (final id in [1, 2]) ...[
          spectrumProvider(id).overrideWithValue(id == t.id ? data : null),
          spectrumStatusProvider(id).overrideWithValue(
            id != t.id ? SpectrumStatus.notApplicable : status ?? (data != null ? SpectrumStatus.ready : SpectrumStatus.notApplicable),
          ),
        ],
        positionProvider.overrideWith((_) => position.stream),
        isPlayingProvider.overrideWith((_) async* {
          yield play;
          yield* playing.stream;
        }),
        playbackSpeedProvider.overrideWith((_) => Stream.value(speed)),
      ],
      child: MaterialApp(
        theme: buildThemeFromColors(CcColors.notte, false),
        home: Builder(
          builder: (c) => MediaQuery(
            data: MediaQuery.of(c).copyWith(disableAnimations: still),
            child: TickerMode(
              enabled: visible,
              child: SpectrumBars(
                track: t,
                square: square,
                box: box,
                cap: 460,
                builder: (s) => SizedBox.square(key: _coverKey, dimension: s),
              ),
            ),
          ),
        ),
      ),
    ));
    await tester.pump();
  }

  Future<void> run(WidgetTester tester, int ms) async {
    for (var i = 0; i < ms; i += 40) {
      await tester.pump(const Duration(milliseconds: 40));
    }
  }

  Future<void> close() async {
    await position.close();
    await playing.close();
  }
}

SpectrumBarsPainter? _painter(WidgetTester tester) =>
    tester.widgetList<CustomPaint>(find.byType(CustomPaint)).map((p) => p.painter).whereType<SpectrumBarsPainter>().firstOrNull;

double _frame(WidgetTester tester) => (tester.state(find.byType(SpectrumBars)) as dynamic).frame as double;

List<double> _snapshot(WidgetTester tester) {
  final l = _painter(tester)!.looks;
  return [...l.level, ...l.tone, ...l.alpha];
}

/// Frames the app draws in [ms] of a 60 Hz screen: a frame is drawn only if one was asked for.
Future<int> _frames(WidgetTester tester, [int ms = 1000]) async {
  var n = 0, counting = true;
  tester.binding.addPersistentFrameCallback((_) {
    if (counting) n++;
  });
  for (var i = 0; i < ms * 60 ~/ 1000; i++) {
    await tester.pump(const Duration(microseconds: 16667));
  }
  counting = false;
  return n;
}

/// No frame asked for, and no timer left to ask for one.
Future<void> _expectStopped(WidgetTester tester) async {
  // A rebuild of the host animates the theme for a moment; a chain of bar frames would outlive it.
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pump(const Duration(milliseconds: 300));
  expect(await _frames(tester, 200), 0);
  expect(tester.binding.transientCallbackCount, 0);
  expect(tester.binding.hasScheduledFrame, isFalse);
}

void main() {
  late _Host host;
  setUp(() => host = _Host());
  tearDown(() => host.close());

  for (final seed in [270, 271]) {
    testWidgets('random loading, ready, pause, hidden and next song, seed $seed: finite rays, nothing left ticking', (tester) async {
      final rnd = Random(seed);
      var id = 1, play = true, visible = true, still = false;
      SpectrumData? data;
      SpectrumStatus? status = SpectrumStatus.running;
      Future<void> show() => host.pump(tester, track: spectrumTrack(id), data: data, status: status, visible: visible, still: still);
      await show();
      for (var step = 0; step < 60; step++) {
        switch (rnd.nextInt(6)) {
          case 0:
            data = null;
            status = SpectrumStatus.running;
          case 1:
            data = _data;
            status = null;
          case 2:
            host.playing.add(play = !play);
          case 3:
            visible = !visible;
          case 4:
            id = 3 - id;
            data = null;
            status = rnd.nextBool() ? SpectrumStatus.running : null;
          case 5:
            still = !still;
        }
        await show();
        await host.run(tester, rnd.nextInt(10) * 100);
        expect(tester.takeException(), isNull, reason: 'seed $seed step $step');
        expect(_snapshot(tester).every((v) => v.isFinite && v >= 0 && v <= 1.001), isTrue, reason: 'seed $seed step $step');
      }
      if (play) host.playing.add(false);
      data = null;
      status = null;
      visible = true;
      await show();
      await host.run(tester, 3000);
      await _expectStopped(tester);
    });
  }

  testWidgets('the frame is read at trim start + position, again after a seek', (tester) async {
    final track = spectrumTrack(1).copyWith(trimStartMs: const Value(2000));
    await host.pump(tester, track: track, data: _data);
    host.position.add(const Duration(seconds: 1));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 40));
    expect(_frame(tester), closeTo(30, 0.5));
    expect(_painter(tester)!.looks.level[30], lessThan(0.3));

    host.position.add(const Duration(seconds: 6));
    await tester.pump();
    await host.run(tester, 400);
    expect(_frame(tester), closeTo(84, 1));
    expect(_painter(tester)!.looks.level[30], greaterThan(0.9));
  });

  testWidgets('at double speed the frames run twice as fast', (tester) async {
    await host.pump(tester, data: _data, speed: 2);
    host.position.add(Duration.zero);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 40));
    final from = _frame(tester);
    await host.run(tester, 1000);
    expect(_frame(tester) - from, closeTo(20, 1));
  });

  testWidgets('data shorter than the track holds the last frame', (tester) async {
    await host.pump(tester, data: _data);
    host.position.add(const Duration(seconds: 100));
    await tester.pump();
    await host.run(tester, 400);
    expect(tester.takeException(), isNull);
    expect(_painter(tester)!.looks.level[30], greaterThan(0.9));
  });

  testWidgets('no analysis: the rays are there, off, and the layout is the same', (tester) async {
    await host.pump(tester, data: _data);
    final with_ = tester.getRect(find.byKey(_coverKey));
    await host.pump(tester);
    await host.run(tester, 1200);
    final looks = _painter(tester)!.looks;
    expect(looks.tone.every((t) => t == 0), isTrue);
    expect(looks.alpha.every((a) => (a - RayLooks.offAlpha).abs() < 0.001), isTrue);
    expect(looks.level.every((v) => (v - RayLooks.silence).abs() < 0.001), isTrue);
    expect(tester.getRect(find.byKey(_coverKey)), with_);
  });

  testWidgets('switch off: the cover keeps its old size', (tester) async {
    await host.pump(tester, bars: false);
    expect(tester.getSize(find.byKey(_coverKey)).width, 328);
  });

  testWidgets('disableAnimations: still at half height, no frames', (tester) async {
    await host.pump(tester, data: _data, still: true);
    final before = List.of(_painter(tester)!.looks.level);
    expect(before.every((v) => v >= 0.2 && v <= 0.45), isTrue);
    await host.run(tester, 400);
    expect(_painter(tester)!.looks.level, before);
    await _expectStopped(tester);
  });

  testWidgets('pause: the rays go low, then no more frames', (tester) async {
    await host.pump(tester, data: _data);
    host.position.add(const Duration(seconds: 6));
    await tester.pump();
    await host.run(tester, 400);
    host.playing.add(false);
    await tester.pump();
    await host.run(tester, 2000);
    expect(_painter(tester)!.looks.level.every((v) => (v - 0.04).abs() < 0.001), isTrue);
    await _expectStopped(tester);
  });

  testWidgets('while playing about 30 frames a second are asked for, not one per vsync', (tester) async {
    await host.pump(tester, data: _data);
    expect(await _frames(tester), inInclusiveRange(27, 31));
  });

  testWidgets('TickerMode off: no frames; on again: they restart, one chain only', (tester) async {
    await host.pump(tester, data: _data, visible: false);
    await _expectStopped(tester);
    await host.pump(tester, data: _data);
    await host.pump(tester, data: _data, visible: false);
    await _expectStopped(tester);
    await host.pump(tester, data: _data);
    await host.run(tester, 400);
    expect(await _frames(tester), inInclusiveRange(27, 31));
  });

  testWidgets('analysis gone or widget removed: nothing left pending', (tester) async {
    await host.pump(tester, data: _data);
    await host.pump(tester);
    await host.run(tester, 1200);
    await _expectStopped(tester);
    await host.pump(tester, data: _data);
    await tester.pumpWidget(const SizedBox());
    await _expectStopped(tester);
  });

  testWidgets('app hidden or paused: no frame scheduled; inactive (window without focus): it runs', (tester) async {
    addTearDown(() => tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed));
    await host.pump(tester, data: _data);
    expect(await _frames(tester, 200), greaterThan(0));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    host.position.add(const Duration(seconds: 6));
    await tester.pump();
    await host.run(tester, 400);
    expect(_frame(tester), greaterThan(60));
    for (final s in [AppLifecycleState.hidden, AppLifecycleState.paused]) {
      tester.binding.handleAppLifecycleStateChanged(s);
    }
    await tester.pump();
    await _expectStopped(tester);
    for (final s in [AppLifecycleState.hidden, AppLifecycleState.inactive, AppLifecycleState.resumed]) {
      tester.binding.handleAppLifecycleStateChanged(s);
    }
    await tester.pump();
    expect(await _frames(tester, 200), greaterThan(0));
  });

  testWidgets('a sheet or a dialog over the player stops the bars until it closes', (tester) async {
    await host.pump(tester, data: _data);
    final context = tester.element(find.byType(SpectrumBars));
    for (final open in [
      () => showModalBottomSheet<void>(context: context, builder: (_) => const SizedBox(height: 100)),
      () => showDialog<void>(context: context, builder: (_) => const SizedBox()),
    ]) {
      unawaited(open());
      await host.run(tester, 1000);
      await _expectStopped(tester);
      Navigator.of(context).pop();
      await host.run(tester, 1000);
      expect(await _frames(tester, 200), greaterThan(0));
    }
  });

  testWidgets('switching «Riduci animazioni» on repaints at once', (tester) async {
    await host.pump(tester, data: _data, play: false);
    var repaints = 0;
    void count() => repaints++;
    final painter = _painter(tester)!..addListener(count);
    await host.pump(tester, data: _data, play: false, still: true);
    painter.removeListener(count);
    expect(repaints, greaterThan(0));
  });

  testWidgets('a new analysis while paused starts from low rays', (tester) async {
    await host.pump(tester, data: _data);
    host.position.add(const Duration(seconds: 6));
    await tester.pump();
    await host.run(tester, 400);
    await host.pump(tester);
    host.playing.add(false);
    await tester.pump();
    await host.pump(tester, data: SpectrumData(bands: _data.bands, fps: _data.fps, durationMs: 10000, frames: _data.frames));
    await host.run(tester, 1200);
    expect(_painter(tester)!.looks.level.every((v) => (v - 0.04).abs() < 0.001), isTrue);
  });

  testWidgets('60 rays around the ring, 48 on the square cover; shorter rays on a short screen', (tester) async {
    await host.pump(tester, data: _data, play: false);
    expect(_painter(tester)!.halo, 30); // the default test screen is 600 high
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await host.pump(tester, data: _data, play: false);
    expect(_painter(tester)!.rays, 60);
    expect(_painter(tester)!.halo, 44);
    await host.pump(tester, data: _data, play: false, square: true);
    expect(_painter(tester)!.rays, 48);
  });

  /// Every frame of [ms] at 60 Hz, checked against the one before: no ray jumps.
  Future<void> smooth(WidgetTester tester, int ms) async {
    var last = _snapshot(tester);
    for (var i = 0; i < ms ~/ 16; i++) {
      await tester.pump(const Duration(microseconds: 16667));
      final now = _snapshot(tester);
      for (var k = 0; k < now.length; k++) {
        // Levels, tones, alphas, one third each. The wave itself climbs up to 0.3 of tone in a frame.
        final most = k ~/ (now.length ~/ 3) == 1 ? 0.35 : 0.18;
        expect((now[k] - last[k]).abs(), lessThan(most), reason: 'frame $i, value $k');
      }
      last = now;
    }
  }

  SpectrumData flat(int level) => SpectrumData(
    bands: spectrumBands,
    fps: spectrumFps,
    durationMs: 10000,
    frames: Uint8List(spectrumBands * 100)..fillRange(0, spectrumBands * 100, level),
  );

  for (final play in [true, false]) {
    testWidgets('loading to ready ${play ? 'playing' : 'paused'}: the wave fades into the levels with no jump', (tester) async {
      await host.pump(tester, status: SpectrumStatus.running, play: play);
      await host.run(tester, 1200);
      final before = _snapshot(tester);
      final data = flat(255);
      await host.pump(tester, data: data, play: play);
      final at = _snapshot(tester);
      for (var k = 0; k < at.length; k++) {
        expect(at[k], closeTo(before[k], 0.16), reason: 'starts from the current look');
      }
      await smooth(tester, 1100);
      final looks = _painter(tester)!.looks;
      expect(looks.tone.every((t) => t == 1), isTrue);
      if (play) {
        expect(looks.level.every((v) => v > 0.9), isTrue);
        expect(await _frames(tester), inInclusiveRange(27, 31));
      } else {
        await _expectStopped(tester);
      }
    });
  }

  testWidgets('the handover starts from the low bands', (tester) async {
    await host.pump(tester, status: SpectrumStatus.notApplicable);
    await host.pump(tester, data: flat(255), play: false);
    await host.run(tester, 320);
    final looks = _painter(tester)!.looks;
    expect(looks.tone[30], greaterThan(looks.tone[0] + 0.3));
  });

  testWidgets('a cached analysis: no wave, still a soft handover', (tester) async {
    await host.pump(tester, status: SpectrumStatus.running, play: false);
    await tester.pump(const Duration(milliseconds: 100));
    expect(_painter(tester)!.looks.tone.every((t) => t == 0), isTrue, reason: 'no wave before 300 ms');
    expect(await _frames(tester, 100), 0);
    await host.pump(tester, data: flat(200), play: false);
    await smooth(tester, 1100);
    expect(_painter(tester)!.looks.tone.every((t) => t == 1), isTrue);
  });

  testWidgets('the track changes mid-handover: no jump, then the wave', (tester) async {
    await host.pump(tester, status: SpectrumStatus.running);
    await host.run(tester, 800);
    await host.pump(tester, data: flat(255));
    await host.run(tester, 400);
    await host.pump(tester, track: spectrumTrack(2), status: SpectrumStatus.running);
    await smooth(tester, 1500);
    expect(await _frames(tester), inInclusiveRange(27, 31));
  });

  testWidgets('loading: the wave after 300 ms, climbing from the bottom, paused too', (tester) async {
    await host.pump(tester, status: SpectrumStatus.running, play: false);
    await _frames(tester, 250);
    expect(_painter(tester)!.looks.tone.every((t) => t == 0), isTrue);
    await host.run(tester, 500);
    final looks = _painter(tester)!.looks;
    expect(looks.tone[30], greaterThan(0.2));
    expect(looks.tone[0], lessThan(0.1));
    expect(await _frames(tester), inInclusiveRange(27, 31));
    await smooth(tester, 2000);
  });

  testWidgets('loading covered, hidden or out of TickerMode: no frames', (tester) async {
    addTearDown(() => tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed));
    await host.pump(tester, status: SpectrumStatus.running, visible: false);
    await host.run(tester, 600);
    await _expectStopped(tester);
    await host.pump(tester, status: SpectrumStatus.running);
    final context = tester.element(find.byType(SpectrumBars));
    unawaited(showDialog<void>(context: context, builder: (_) => const SizedBox()));
    await host.run(tester, 1000);
    await _expectStopped(tester);
    Navigator.of(context).pop();
    await host.run(tester, 1000);
    expect(await _frames(tester, 200), greaterThan(0));
    for (final s in [AppLifecycleState.inactive, AppLifecycleState.hidden]) {
      tester.binding.handleAppLifecycleStateChanged(s);
    }
    await tester.pump();
    await _expectStopped(tester);
  });

  for (final end in [SpectrumStatus.failed, SpectrumStatus.waiting, SpectrumStatus.notApplicable]) {
    testWidgets('running then ${end.name}: the wave settles and the frames stop', (tester) async {
      await host.pump(tester, status: SpectrumStatus.running);
      await host.run(tester, 800);
      await host.pump(tester, status: end);
      await smooth(tester, 1100);
      expect(_painter(tester)!.looks.tone.every((t) => t == 0), isTrue);
      await _expectStopped(tester);
    });

    testWidgets('${end.name} from the start: still stubs, no frames', (tester) async {
      await host.pump(tester, status: end);
      expect(_painter(tester)!.looks.tone.every((t) => t == 0), isTrue);
      await _expectStopped(tester);
    });
  }

  testWidgets('«Riduci animazioni»: loading is still stubs, ready is at once', (tester) async {
    await host.pump(tester, status: SpectrumStatus.running, still: true);
    await host.run(tester, 600);
    expect(_painter(tester)!.looks.tone.every((t) => t == 0), isTrue);
    await _expectStopped(tester);
    await host.pump(tester, data: flat(200), still: true);
    expect(_painter(tester)!.looks.tone.every((t) => t == 1), isTrue);
  });

  test('the playing track is asked for with the switch on only', () async {
    for (final (on, playing, id, expected) in [
      (true, true, 3, [3]),
      (false, true, 3, <int>[]),
      (true, false, 3, <int>[]),
      (true, true, -3, <int>[]),
    ]) {
      final asked = <int>[];
      final c = ProviderContainer(overrides: [
        settingsProvider.overrideWith(() => _Settings(on)),
        currentTrackProvider.overrideWith((_) => Stream.value(spectrumTrack(id))),
        isPlayingProvider.overrideWith((_) => Stream.value(playing)),
        spectrumProvider.overrideWith((_, id) {
          asked.add(id);
          return null;
        }),
      ]);
      c.listen(spectrumWarmupProvider, (_, _) {});
      // The streams deliver, then the provider rebuilds.
      await pumpEventQueue();
      c.read(spectrumWarmupProvider);
      expect(asked, expected, reason: '$on $playing $id');
      c.dispose();
    }
  });

  test('low bands at the bottom, mirrored', () {
    expect(SpectrumBarsPainter.bandOf(30, 60, 24), 0);
    expect(SpectrumBarsPainter.bandOf(0, 60, 24), 23);
    expect(SpectrumBarsPainter.bandOf(14, 60, 24), SpectrumBarsPainter.bandOf(45, 60, 24));
  });
}
