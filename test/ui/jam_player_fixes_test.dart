import 'dart:typed_data';

import 'package:codecore/core/theme/cc_colors.dart';
import 'package:codecore/data/settings/settings_store.dart';
import 'package:codecore/data/sync/track_meta.dart';
import 'package:codecore/providers/jam_providers.dart';
import 'package:codecore/providers/settings_providers.dart';
import 'package:codecore/providers/spectrum_providers.dart';
import 'package:codecore/services/jam/jam_models.dart';
import 'package:codecore/services/spectrum/spectrum_codec.dart';
import 'package:codecore/ui/screens/jam/jam_parts.dart';
import 'package:codecore/ui/screens/jam/jam_player.dart';
import 'package:codecore/ui/screens/jam/jam_screen.dart';
import 'package:codecore/ui/screens/now_playing/now_playing_controls.dart' show LyricsEdge;
import 'package:codecore/ui/screens/now_playing/spectrum_bars.dart';
import 'package:codecore/ui/theme/app_theme.dart';
import 'package:codecore/ui/widgets/artist_avatar.dart' show artistHue;
import 'package:codecore/ui/widgets/panel_shell.dart';
import 'package:codecore/ui/widgets/spectrum_bars_painter.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app_harness.dart';

class _FakeJam extends JamController {
  _FakeJam(this.initial);
  final JamUiState initial;
  TrackMeta meta = const TrackMeta();

  void set(JamUiState s) => state = s;

  @override
  JamUiState build() => initial;

  @override
  Future<TrackMeta> fetchMeta(JamItem item) async => meta;

  @override
  int jamNowMs() => 0;
}

class _Settings extends SettingsNotifier {
  @override
  AppSettings build() => const AppSettings(playerBars: true);
}

/// «''» is this device in tests (the hub has no id).
JamUiState _jam({
  bool host = true,
  List<JamItem>? items,
  int current = 0,
  bool playing = false,
  int positionMs = 0,
  JamMode mode = JamMode.host,
}) => JamUiState(
  phase: JamPhase.active,
  role: host ? JamRole.host : JamRole.guest,
  jam: JamState(
    version: 1,
    mode: mode,
    items: items ?? const [JamItem(id: 1, ownerDeviceId: '', title: 'Prima', ext: 'mp3', artist: 'Band', durationMs: 180000)],
    currentIndex: current,
    playing: playing,
    positionMs: positionMs,
    hostDeviceId: 'giulia',
    outputDeviceId: 'giulia',
    participants: const [
      JamParticipant(id: 'giulia', name: 'Giulia'),
      JamParticipant(id: '', name: 'Franco Hu'),
      JamParticipant(id: 'marco', name: 'Marco'),
    ],
  ),
);

Future<(_FakeJam, Harness)> _open(
  WidgetTester tester,
  JamUiState s, {
  int tracks = 0,
  double width = 500,
  double textScale = 1,
  TrackMeta meta = const TrackMeta(),
  List<Override> extra = const [],
}) async {
  tester.view.physicalSize = Size(width, 1000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final h = await Harness.create(tester, tracks: tracks);
  final fake = _FakeJam(s)..meta = meta;
  await h.pump(tester, const JamScreen(), textScale: textScale, extraOverrides: [jamProvider.overrideWith(() => fake), ...extra]);
  return (fake, h);
}

Future<void> _openQueue(WidgetTester tester) async {
  await tester.tap(find.text('Coda'));
  await tester.pumpAndSettle();
}

Finder _inPanels(Finder f) => find.descendant(of: find.byType(PanelShell), matching: f);

void main() {
  testWidgets('lyrics sheet follows a seek from outside while paused', (tester) async {
    const meta = TrackMeta(lyricsSynced: '[00:00.00]riga uno\n[00:05.00]riga due\n[00:30.00]riga tre');
    final (fake, h) = await _open(tester, _jam(), meta: meta);
    await tester.tap(find.byType(LyricsEdge));
    await tester.pumpAndSettle();
    fake.set(_jam(positionMs: 31000));
    await tester.pump();
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    Color box(String line) => tester.widget<Material>(find.ancestor(of: find.text(line), matching: find.byType(Material)).first).color!;
    expect(box('riga tre').a, 1);
    expect(box('riga uno').a, 0);
    await h.dispose(tester);
  });

  testWidgets('own item: the avatar has the device name, the text stays «te»', (tester) async {
    final (_, h) = await _open(tester, _jam());
    expect(find.text('Aggiunto da te'), findsOneWidget);
    expect(tester.widget<JamAvatar>(find.descendant(of: find.byType(JamTitleRow), matching: find.byType(JamAvatar))).name, 'Franco Hu');
    await h.dispose(tester);
  });

  for (final (label, colors) in [('dark', CcColors.notte), ('light', CcColors.chiaro)]) {
    testWidgets('avatar initials keep 4.5:1 on every hue, $label theme, and do not grow with text', (tester) async {
      final names = <double, String>{};
      for (var i = 0; names.length < 71; i++) {
        names.putIfAbsent(artistHue('n$i'), () => 'n$i');
      }
      await tester.pumpWidget(
        MaterialApp(
          theme: buildThemeFromColors(colors, false),
          home: MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(2)),
            child: SingleChildScrollView(child: Wrap(children: [for (final n in names.values) JamAvatar(name: n, size: 24)])),
          ),
        ),
      );
      for (final e in find.byType(JamAvatar).evaluate()) {
        final avatar = find.byWidget(e.widget);
        final box = tester.widget<Container>(find.descendant(of: avatar, matching: find.byType(Container))).decoration! as BoxDecoration;
        final text = tester.widget<Text>(find.descendant(of: avatar, matching: find.byType(Text)));
        final a = text.style!.color!.computeLuminance(), b = box.color!.computeLuminance();
        expect(((a > b ? a : b) + 0.05) / ((a > b ? b : a) + 0.05), greaterThanOrEqualTo(4.5), reason: (e.widget as JamAvatar).name);
        expect(text.textScaler, TextScaler.noScaling);
      }
    });
  }

  for (final scale in [1.0, 2.0]) {
    testWidgets('queue row at 360 dp, text $scale: «aggiunto da» has its own line', (tester) async {
      const item = JamItem(id: 1, ownerDeviceId: 'marco', title: 'Web', ext: 'm4a', videoId: 'abcdefghijk',
          ref: 'yt:youtube:abcdefghijk', artist: 'Un artista con un nome lunghissimo che non finisce mai');
      final (_, h) = await _open(tester, _jam(items: const [item]), width: 360, textScale: scale);
      await _openQueue(tester);
      final line = _inPanels(find.textContaining('aggiunto da Marco'));
      expect(tester.widget<Text>(line).data, 'aggiunto da Marco, YouTube');
      expect(_inPanels(find.byType(JamAvatar)), findsOneWidget);
      expect(tester.takeException(), isNull);
      await h.dispose(tester);
    });
  }

  for (final host in [true, false]) {
    testWidgets('queue panel, ${host ? 'host' : 'guest'}: mode in the subtitle, «Invita» only for the host', (tester) async {
      final (_, h) = await _open(tester, _jam(host: host, mode: JamMode.together));
      await _openQueue(tester);
      expect(_inPanels(find.text('1 brano, Coda insieme')), findsOneWidget);
      expect(_inPanels(find.widgetWithText(TextButton, 'Invita')), host ? findsOneWidget : findsNothing);
      await h.dispose(tester);
    });
  }

  testWidgets('the queue opens on the current track, the played ones above under their heading', (tester) async {
    final items = [for (var i = 0; i < 40; i++) JamItem(id: i + 1, ownerDeviceId: 'marco', title: 'B$i', ext: 'mp3', artist: 'Band')];
    final (_, h) = await _open(tester, _jam(items: items, current: 30));
    await _openQueue(tester);
    expect(_inPanels(find.text('B30')).hitTestable(), findsOneWidget);
    expect(_inPanels(find.text('B0')), findsNothing);
    await tester.scrollUntilVisible(_inPanels(find.text('B0')), -200, scrollable: _inPanels(find.byType(Scrollable)).last, maxScrolls: 100);
    expect(_inPanels(find.text('Cronologia')), findsOneWidget);
    await h.dispose(tester);
  });

  final data = SpectrumData(bands: spectrumBands, fps: spectrumFps, durationMs: 180000, frames: Uint8List(spectrumBands * 100));
  Finder painter() => find.byWidgetPredicate((w) => w is CustomPaint && w.painter is SpectrumBarsPainter);
  List<Override> bars(int id) => [settingsProvider.overrideWith(_Settings.new), spectrumProvider(id).overrideWithValue(data)];

  testWidgets('bars: an item with a local row draws them, on the Jam position', (tester) async {
    // The harness inserts its first track with id 1.
    const item = JamItem(id: 7, ownerDeviceId: '', ref: '1', title: 'Mia', ext: 'mp3', durationMs: 180000);
    final (_, h) = await _open(tester, _jam(items: const [item], playing: true, positionMs: 60000), tracks: 1, extra: bars(1));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 100));
    expect(painter(), findsOneWidget);
    final frame = (tester.state(find.byType(SpectrumBars)) as dynamic).frame as double;
    expect(frame, inInclusiveRange(60 * spectrumFps, 90 * spectrumFps));
    await h.dispose(tester);
  });

  testWidgets('bars: they stop when the Jam pauses and start again when it resumes', (tester) async {
    const items = [JamItem(id: 7, ownerDeviceId: '', ref: '1', title: 'Mia', ext: 'mp3', durationMs: 180000)];
    final (fake, h) = await _open(tester, _jam(items: items, playing: true), tracks: 1, extra: bars(1));
    final state = tester.state(find.byType(SpectrumBars)) as dynamic;
    Future<bool> runs() async {
      state.frame = -1.0;
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      return state.frame != -1.0;
    }

    expect(await runs(), isTrue);
    fake.set(_jam(items: items));
    for (var i = 0; i < 60; i++) {
      await tester.pump(const Duration(milliseconds: 50)); // the rays sink, then rest
    }
    expect(await runs(), isFalse);
    fake.set(_jam(items: items, playing: true));
    await tester.pump();
    expect(await runs(), isTrue);
    await h.dispose(tester);
  });

  testWidgets('bars: another device\'s item draws none, even with the same row number here', (tester) async {
    const item = JamItem(id: 7, ownerDeviceId: 'marco', ref: '1', title: 'Sua', ext: 'mp3', durationMs: 180000);
    final (_, h) = await _open(tester, _jam(items: const [item], playing: true), tracks: 1, extra: bars(1));
    await tester.pump(const Duration(milliseconds: 100));
    final looks = (tester.widget<CustomPaint>(painter()).painter! as SpectrumBarsPainter).looks;
    expect(looks.tone.every((t) => t == 0), isTrue, reason: 'no file here: the rays stay off');
    expect(tester.takeException(), isNull);
    await h.dispose(tester);
  });
}
