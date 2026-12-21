import 'dart:io';

import 'package:codecore/ui/screens/online/shared_file_screen.dart';
import 'package:codecore/ui/shell/incoming_handler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

import '../support/app_harness.dart';
import '../support/temp_dir.dart';
import '../support/wait_until.dart';

void main() {

  Future<Harness> boot(WidgetTester t, String path) async {
    final h = await Harness.create(t);
    await h.pump(
      t,
      Scaffold(body: Consumer(
        builder: (context, ref, _) => TextButton(
          onPressed: () => routeIncomingFile(context, ref, path),
          child: const Text('go'),
        ),
      )),
    );
    return h;
  }

  testWidgets('a .m3u8 path opens the file page', (t) async {
    final f = File(p.join(tempDir().path, 'serate.m3u8'))
      ..writeAsStringSync('#EXTM3U\n#EXTINF:200,Marea Alta - Sera sul molo\nhttps://youtu.be/abcdefghijk\n');
    final h = await boot(t, f.path);
    await t.tap(find.text('go'));
    await pumpUntil(t, () => find.byType(SharedFileScreen).evaluate().isNotEmpty);
    await h.dispose(t);
  });

  testWidgets('any other file goes to the import, not to the file page', (t) async {
    final f = File(p.join(tempDir().path, 'x.zip'))..writeAsStringSync('nope');
    final h = await boot(t, f.path);
    await t.tap(find.text('go'));
    await t.pump();
    expect(find.byType(SharedFileScreen), findsNothing);
    await h.dispose(t);
  });
}
