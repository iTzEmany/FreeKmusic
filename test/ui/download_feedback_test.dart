import 'package:codecore/providers/library_add_providers.dart';
import 'package:codecore/services/online/youtube_service.dart';
import 'package:codecore/ui/screens/online/online_song_row.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';

class _Adder extends LibraryAdder {
  _Adder(super.ref, this.fail);
  final Set<String> fail;
  @override
  bool get streaming => true;
  @override
  bool alreadyThere(String id, MediaSource source) => false;
  @override
  Future<bool?> add(YtResult r, {String? tag}) async => fail.contains(r.id) ? null : true;
}

void main() {
  YtResult res(String id) => YtResult(id: id, title: id, channel: 'A', duration: const Duration(seconds: 10));

  Future<void> run(WidgetTester t, Set<String> fail) async {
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
      extraOverrides: [libraryAdderProvider.overrideWith((ref) => _Adder(ref, fail))],
    );
    await t.tap(find.text('go'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 300)); // the snackbar is in, not yet timed out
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
}
