import 'package:codecore/providers/library_add_providers.dart';
import 'package:codecore/services/online/youtube_service.dart';
import 'package:codecore/ui/screens/online/online_song_row.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';

class _Adder extends LibraryAdder {
  _Adder(super.ref, this.fail, {this.boom = const {}, this.there = const {}});
  final Set<String> fail, boom, there;
  final tried = <String>[];
  @override
  bool get streaming => true;
  @override
  bool alreadyThere(String id, MediaSource source) => there.contains(id);
  @override
  Future<bool?> add(YtResult r, {String? tag}) async {
    tried.add(r.id);
    if (boom.contains(r.id)) throw StateError('boom');
    return fail.contains(r.id) ? null : true;
  }
}

void main() {
  YtResult res(String id) => YtResult(id: id, title: id, channel: 'A', duration: const Duration(seconds: 10));

  Future<_Adder> run(WidgetTester t, Set<String> fail, {Set<String> boom = const {}, Set<String> there = const {}, bool leave = false}) async {
    late _Adder adder;
    final h = await Harness.create(t);
    await h.pump(
      t,
      Consumer(
        builder: (c, ref, _) => Scaffold(
          body: TextButton(
            onPressed: () => startOnlineDownloads(c, ref, [res('a'), res('b'), res('c')]),
            child: const Text('go'),
          ),
        ),
      ),
      extraOverrides: [libraryAdderProvider.overrideWith((ref) => adder = _Adder(ref, fail, boom: boom, there: there))],
    );
    await t.tap(find.text('go'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 300)); // the snackbar is in, not yet timed out
    return adder;
  }

  testWidgets('bulk «Scarica» counts only what was saved and offers «Riprova»', (t) async {
    await run(t, {'b'});
    expect(find.text('2 aggiunti alla libreria, 1 non riusciti'), findsOneWidget);
    expect(find.text('Riprova'), findsOneWidget);
  });

  testWidgets('bulk «Scarica» with everything saved says «aggiunti»', (t) async {
    await run(t, {});
    expect(find.text('3 brani aggiunti alla libreria'), findsOneWidget);
  });

  testWidgets('an add that throws counts as failed, the others still count', (t) async {
    final a = await run(t, {}, boom: {'b'});
    expect(a.tried, ['a', 'b', 'c']);
    expect(find.text('2 aggiunti alla libreria, 1 non riusciti'), findsOneWidget);
  });

  testWidgets('everything failed says so, with «Riprova»', (t) async {
    await run(t, {'a', 'b', 'c'});
    expect(find.text('Riprova'), findsOneWidget);
    expect(find.text('2 aggiunti alla libreria, 1 non riusciti'), findsNothing);
    expect(find.textContaining('aggiunti'), findsNothing);
  });

  testWidgets('skipped items are reported and not added', (t) async {
    final a = await run(t, {}, there: {'a'});
    expect(a.tried, ['b', 'c']);
    expect(find.text('2 aggiunti alla libreria, 1 già presenti o in corso'), findsOneWidget);
  });

  testWidgets('the summary and «Riprova» work after the screen is closed', (t) async {
    final h = await Harness.create(t);
    late _Adder adder;
    final open = ValueNotifier(true);
    await h.pump(
      t,
      Scaffold(
        body: ValueListenableBuilder<bool>(
          valueListenable: open,
          builder: (c, o, _) => o
              ? Consumer(
                  builder: (c, ref, _) => TextButton(
                    onPressed: () async {
                      final f = startOnlineDownloads(c, ref, [res('a'), res('b')]);
                      open.value = false; // the screen goes away while the adds run
                      await f;
                    },
                    child: const Text('go'),
                  ),
                )
              : const SizedBox(),
        ),
      ),
      extraOverrides: [libraryAdderProvider.overrideWith((ref) => adder = _Adder(ref, {'b'}))],
    );
    await t.tap(find.text('go'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 300));
    expect(find.text('1 aggiunti alla libreria, 1 non riusciti'), findsOneWidget);
    t.widget<SnackBarAction>(find.byType(SnackBarAction)).onPressed();
    await t.pump();
    expect(adder.tried, ['a', 'b', 'a', 'b']);
    expect(t.takeException(), isNull);
  });
}
