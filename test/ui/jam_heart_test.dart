import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/stream_row_repository.dart';
import 'package:codecore/providers/jam_providers.dart';
import 'package:codecore/services/jam/jam_online_adder.dart';
import 'package:codecore/services/jam/jam_models.dart';
import 'package:codecore/ui/screens/jam/jam_screen.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app_harness.dart';

class _Jam extends JamController {
  _Jam(this.initial);
  final JamUiState initial;

  @override
  JamUiState build() => initial;

  void play(int index) => state = _state(index);

  void drop(int id) => state = state.copyWith(
    jam: state.jam!.copyWith(items: [for (final i in _items) if (i.id != id) i], currentIndex: 0),
  );
}

/// This device has no id in tests: '' is «ours», «m» is Marco.
const _items = [
  JamItem(id: 1, ownerDeviceId: '', title: 'Mio', ext: 'mp3', ref: '1'),
  JamItem(id: 2, ownerDeviceId: 'm', title: 'Dal tubo', artist: 'Luna', ext: 'm4a', ref: 'yt:youtube:abc', videoId: 'abc'),
  JamItem(id: 3, ownerDeviceId: 'm', title: 'Suo file', ext: 'mp3', ref: '1'),
];

JamUiState _state(int index) => JamUiState(
  phase: JamPhase.active,
  role: JamRole.guest,
  jam: JamState(
    version: index + 1,
    items: _items,
    currentIndex: index,
    hostDeviceId: 'm',
    outputDeviceId: 'm',
    participants: const [JamParticipant(id: 'm', name: 'Marco')],
  ),
);

const _add = 'Aggiungi ai preferiti', _remove = 'Rimuovi dai preferiti';

Future<(Harness, _Jam)> _open(WidgetTester tester, int index, {Future<void> Function(Harness h)? seed}) async {
  tester.view.physicalSize = const Size(411, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final h = await Harness.create(tester, tracks: 1);
  if (seed != null) await tester.runAsync(() => seed(h));
  final jam = _Jam(_state(index));
  await h.pump(tester, const JamScreen(), extraOverrides: [jamProvider.overrideWith(() => jam)]);
  await _settle(tester);
  return (h, jam);
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 5; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<List<Track>> _rows(WidgetTester tester, Harness h) async =>
    (await tester.runAsync(() => h.db.select(h.db.tracks).get()))!;

Future<void> _close(WidgetTester tester, Harness h) async {
  await tester.pumpWidget(const SizedBox());
  await h.dispose(tester);
}

void main() {
  testWidgets('our own track: the heart toggles its row', (tester) async {
    final (h, _) = await _open(tester, 0);
    await tester.tap(find.byTooltip(_add));
    await _settle(tester);
    expect((await _rows(tester, h)).single.isFavorite, isTrue);
    await tester.tap(find.byTooltip(_remove));
    await _settle(tester);
    expect((await _rows(tester, h)).single.isFavorite, isFalse);
    await _close(tester, h);
  });

  testWidgets('a YouTube track of somebody else is saved once, even on a double tap; un-heart works', (tester) async {
    final (h, _) = await _open(tester, 1);
    await tester.tap(find.byTooltip(_add));
    await tester.tap(find.byTooltip(_add));
    await _settle(tester);
    var saved = (await _rows(tester, h)).where((t) => t.title == 'Dal tubo').single;
    expect(saved.isFavorite, isTrue);
    expect(saved.saved, isTrue);
    await tester.tap(find.byTooltip(_remove));
    await _settle(tester);
    saved = (await _rows(tester, h)).where((t) => t.title == 'Dal tubo').single;
    expect(saved.isFavorite, isFalse);
    await _close(tester, h);
  });

  testWidgets('a shadow row nobody saved goes into the library with the heart', (tester) async {
    final (h, _) = await _open(
      tester,
      1,
      seed: (h) async => StreamRowRepository(h.db).ensureStreamRow(jamYtResult(_items[1])),
    );
    await tester.tap(find.byTooltip(_add));
    await _settle(tester);
    final row = (await _rows(tester, h)).where((t) => t.title == 'Dal tubo').single;
    expect((row.isFavorite, row.saved), (true, true));
    await _close(tester, h);
  });

  testWidgets('already a favourite: the heart is lit and follows the track', (tester) async {
    final (h, jam) = await _open(
      tester,
      0,
      seed: (h) => h.db.update(h.db.tracks).write(const TracksCompanion(isFavorite: Value(true))),
    );
    expect(find.byTooltip(_remove), findsOneWidget);
    jam.play(1);
    await _settle(tester);
    expect(find.byTooltip(_remove), findsNothing);
    expect(find.byTooltip(_add), findsOneWidget);
    await _close(tester, h);
  });

  testWidgets('a file only somebody else has: heart off, and the menu says the same', (tester) async {
    // Its ref is our row 1: it must not be read as ours.
    final (h, _) = await _open(
      tester,
      2,
      seed: (h) => h.db.update(h.db.tracks).write(const TracksCompanion(isFavorite: Value(true))),
    );
    expect(find.byTooltip(_remove), findsNothing);
    expect(tester.widget<IconButton>(find.ancestor(of: find.byTooltip('file di Marco'), matching: find.byType(IconButton))).onPressed, isNull);
    expect(find.text('file di Marco'), findsOneWidget); // readable without a long press
    await tester.tap(find.byTooltip('Altre azioni'));
    await _settle(tester);
    final row = find.widgetWithText(ListTile, 'file di Marco');
    expect(tester.widget<ListTile>(row).enabled, isFalse);
    await _close(tester, h);
  });

  testWidgets('our own file gone from the library: no heart row in the menu that does nothing', (tester) async {
    final (h, _) = await _open(tester, 0, seed: (h) => h.db.delete(h.db.tracks).go());
    await tester.tap(find.byTooltip('Altre azioni'));
    await _settle(tester);
    expect(find.widgetWithText(ListTile, _add), findsNothing);
    await _close(tester, h);
  });

  testWidgets('the item left the queue with the menu open: the menu row does nothing', (tester) async {
    final (h, jam) = await _open(tester, 1);
    await tester.tap(find.byTooltip('Altre azioni'));
    await _settle(tester);
    jam.drop(2);
    await _settle(tester);
    await tester.tap(find.widgetWithText(ListTile, _add));
    await _settle(tester);
    expect((await _rows(tester, h)).where((t) => t.title == 'Dal tubo'), isEmpty);
    await _close(tester, h);
  });
}
