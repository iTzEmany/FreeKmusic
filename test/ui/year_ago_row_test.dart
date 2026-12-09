import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/data/repositories/play_history_repository.dart';
import 'package:codecore/providers/history_providers.dart';
import 'package:codecore/providers/player_providers.dart';
import 'package:codecore/providers/player_streams.dart' show PlayContext;
import 'package:codecore/ui/screens/home/home_bottom_rows.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';

class _Spy implements PlayerController {
  final played = <List<int>>[];
  @override
  Future<void> playFromList(
    List<Track> snapshot,
    int index, {
    PlayContext? context,
    Object? listKey,
  }) async => played.add([for (final t in snapshot) t.id]);
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

void main() {
  Future<(_Spy, List<Track>, Harness)> open(
    WidgetTester tester,
    bool withGroup,
  ) async {
    tester.view.physicalSize = const Size(400, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final h = await Harness.create(tester, tracks: 5);
    final tracks = (await h.db.select(h.db.tracks).get()).reversed.toList();
    final spy = _Spy();
    await h.pump(
      tester,
      const SingleChildScrollView(child: HomeBottomRows()),
      extraOverrides: [
        playerControllerProvider.overrideWithValue(spy),
        yearAgoProvider.overrideWith(
          (ref, day) async => [if (withGroup) YearAgoGroup(2, tracks)],
        ),
      ],
    );
    await tester.pump();
    await tester.pump();
    return (spy, tracks, h);
  }

  testWidgets('shows «2 anni fa»; play queues the group in order', (
    tester,
  ) async {
    final (spy, tracks, h) = await open(tester, true);
    expect(find.text('2 anni fa'), findsOneWidget);
    await tester.tap(find.text('Riproduci'));
    await tester.pump();
    expect(spy.played.single, [for (final t in tracks) t.id]);
    await h.dispose(tester);
  });

  testWidgets('no group: no row', (tester) async {
    final (_, _, h) = await open(tester, false);
    expect(find.textContaining('anni fa'), findsNothing);
    await h.dispose(tester);
  });
}
