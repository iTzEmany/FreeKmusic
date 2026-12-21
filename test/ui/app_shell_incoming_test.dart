import 'dart:io';

import 'package:codecore/providers/open_files_providers.dart';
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
    // Never created: the import fails at once, so no file read is left in flight (open handle = errno 32 on Windows).
    final h = await boot(t, p.join(tempDir().path, 'x.zip'));
    await t.tap(find.text('go'));
    await t.pump();
    expect(find.byType(SharedFileScreen), findsNothing);
    await h.dispose(t);
  });

  testWidgets('desktop cold start: a .m3u8 opened before the shell listens still opens its page', (t) async {
    final f = File(p.join(tempDir().path, 'serate.m3u8'))
      ..writeAsStringSync('#EXTM3U\n#EXTINF:200,Marea Alta - Sera sul molo\nhttps://youtu.be/abcdefghijk\n');
    final h = await Harness.create(t);
    late ProviderContainer c;
    await h.pump(
      t,
      Consumer(builder: (context, ref, _) {
        c = ProviderScope.containerOf(context);
        return const SizedBox();
      }),
    );
    // Before any listener: what OpenFiles.start(args) does in main.
    await t.runAsync(() => c.read(openFilesProvider).handle([f.path]));
    final seen = <List<String>>[];
    c.listen(openPlaylistsProvider, (_, n) {
      if (n.value != null) seen.add(n.value!);
    });
    await pumpUntil(t, () => seen.isNotEmpty);
    expect(seen, [
      [p.normalize(p.absolute(f.path))],
    ]);
    await h.dispose(t);
  });

  testWidgets('the openPlaylists listener opens a page for every file, without waiting for the first to close', (t) async {
    final dir = tempDir();
    String make(String n) => (File(p.join(dir.path, n))
          ..writeAsStringSync('#EXTM3U\n#EXTINF:200,Marea Alta - Sera sul molo\nhttps://youtu.be/abcdefghijk\n'))
        .path;
    final a = make('a.m3u8'), b = make('b.m3u8');
    final h = await Harness.create(t);
    await h.pump(
      t,
      Consumer(builder: (context, ref, _) {
        listenIncoming(context, ref);
        return Scaffold(body: TextButton(onPressed: () => ref.read(openFilesProvider).handle([a, b]), child: const Text('go')));
      }),
    );
    await t.runAsync(() => ProviderScope.containerOf(t.element(find.text('go'))).read(openFilesProvider).handle([a, b]));
    await pumpUntil(t, () => find.byType(SharedFileScreen, skipOffstage: false).evaluate().length == 2);
    // Desktop: the chip's second line names the folder the file sits in.
    expect(t.widgetList<SharedFileScreen>(find.byType(SharedFileScreen, skipOffstage: false)).map((w) => w.from).toSet(), {p.basename(dir.path)});
    await h.dispose(t);
  });
}
