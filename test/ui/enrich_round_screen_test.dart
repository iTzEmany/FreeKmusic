import 'dart:convert';

import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/providers/activity_log_providers.dart';
import 'package:codecore/providers/activity_providers.dart';
import 'package:codecore/ui/screens/activity/activity_log_screen.dart';
import 'package:codecore/data/repositories/enrich_parts.dart';
import 'package:drift/drift.dart' show Value;
import 'package:codecore/providers/enrich_completer_providers.dart';
import 'package:flutter/widgets.dart' show ValueKey;
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';

const _item = ActivityItem(
  kind: ActivityKind.enrichBackground,
  key: 'r',
  name: null,
  done: 2,
  total: 1,
  running: false,
);

void main() {
  testWidgets('two groups with the part; a song deleted meanwhile is left out', (tester) async {
    final h = await Harness.create(tester, tracks: 3);
    await h.pump(
      tester,
      EnrichRoundScreen(
        entry: LogEntry(
          at: DateTime(2026),
          item: _item,
          detail: const {
            'updated': {
              'lyrics': [1, 2],
              'curio': [99], // no such song any more
            },
            'none': {
              'lyrics': [3],
            },
          },
        ),
      ),
    );
    expect(find.text('Aggiornati'), findsOneWidget);
    expect(find.text('Senza risultato'), findsOneWidget);
    expect(find.text('Song 0'), findsOneWidget);
    expect(find.text('Song 1'), findsOneWidget);
    expect(find.text('Song 2'), findsOneWidget);
    expect(find.textContaining('Testo'), findsNWidgets(3));
    expect(find.textContaining('Curiosità'), findsNothing);
    await h.dispose(tester);
  });

  testWidgets('a stopped completion offers «Segnala», a normal round does not', (tester) async {
    final h = await Harness.create(tester, tracks: 3);
    const detail = {
      'none': {'lyrics': [3]},
    };
    await h.pump(
      tester,
      EnrichRoundScreen(entry: LogEntry(at: DateTime(2026), item: _item, detail: const {...detail, 'noAnswer': true})),
    );
    expect(find.byKey(const ValueKey('log-report')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('log-report')));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byKey(const ValueKey('report-title')), findsOneWidget);
    await h.dispose(tester);

    final h2 = await Harness.create(tester, tracks: 3);
    await h2.pump(tester, EnrichRoundScreen(entry: LogEntry(at: DateTime(2026), item: _item, detail: detail)));
    expect(find.byKey(const ValueKey('log-report')), findsNothing);
    await h2.dispose(tester);
  });

  testWidgets('a song with two parts is queued once', (tester) async {
    final h = await Harness.create(tester, tracks: 2);
    final tracks = await h.db.select(h.db.tracks).get();
    final rows = <EnrichRoundRow>[
      (part: EnrichPart.lyrics, track: tracks[0]),
      (part: EnrichPart.curio, track: tracks[0]),
      (part: EnrichPart.lyrics, track: tracks[1]),
    ];
    expect(uniqueRoundTracks(rows).map((t) => t.id), [tracks[0].id, tracks[1].id]);
    await h.dispose(tester);
  });

  testWidgets('the line of a round in the Registro opens its songs', (tester) async {
    final h = await Harness.create(tester, tracks: 3);
    await h.db.into(h.db.activityLogRows).insert(
      ActivityLogRowsCompanion.insert(
        at: DateTime.now().millisecondsSinceEpoch,
        kind: 'enrichBackground',
        name: '',
        done: const Value(2),
        total: const Value(1),
        detail: Value(
          jsonEncode({
            'updated': {'lyrics': [1, 2]},
            'none': {'lyrics': [3]},
          }),
        ),
      ),
    );
    await h.pump(
      tester,
      const ActivityLogScreen(),
      extraOverrides: [activityProvider.overrideWithValue(const ActivityState([], []))],
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Testi e copertine aggiunti'), findsOneWidget);
    expect(find.textContaining('1 senza risultato'), findsOneWidget);
    await tester.tap(find.text('Testi e copertine aggiunti'));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Cosa ha aggiunto'), findsOneWidget);
    expect(find.text('Song 2'), findsOneWidget);
    await tester.tap(find.text('Vedi i brani'));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Aggiornati'), findsOneWidget);
    await h.dispose(tester);
  });
}
