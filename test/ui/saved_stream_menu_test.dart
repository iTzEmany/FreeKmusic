// The menu of a saved streaming song (a queue entry bound to its library row) says each action once.
import 'package:codecore/core/online/yt_types.dart';
import 'package:codecore/data/repositories/stream_row_repository.dart';
import 'package:codecore/providers/track_state_providers.dart';
import 'package:codecore/ui/widgets/track_actions.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app_harness.dart';

const _a = YtResult(id: 'aaaaaaaaaaa', title: 'A', channel: 'ch', duration: null, artists: ['X']);

void main() {
  testWidgets('«Vai all’artista» once', (t) async {
    final h = await Harness.create(t, streamDefault: true);
    final row = (await t.runAsync(() async {
      final repo = StreamRowRepository(h.db);
      await repo.saveStream(_a);
      return repo.streamRow('youtube:${_a.id}');
    }))!;
    var labels = <String>[];
    await h.pump(
      t,
      Consumer(
        builder: (context, ref, _) {
          // Listened, as under an open sheet: else the row reads as not saved yet (the short menu).
          ref.watch(trackStateProvider(trackStateKey(row)));
          return TextButton(
            onPressed: () => labels = [
              for (final g in trackActions(context, ref, row.copyWith(id: -5), row: row))
                for (final a in g.actions) a.label,
            ],
            child: const Text('go'),
          );
        },
      ),
    );
    await t.pumpAndSettle();
    await t.tap(find.text('go'));
    expect(labels.where((l) => l == 'Vai all’artista'), hasLength(1));
    expect(labels.toSet(), hasLength(labels.length));
    await h.dispose(t);
  });
}
