import 'package:codecore/services/export/playlist_exporter.dart';
import 'package:codecore/ui/screens/playlists/export_dialog.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';

const _playlist = (name: 'Viaggio lungo', count: 37, coverKeys: <String>[]);

void main() {
  ExportChoice? result;
  var closed = false;

  Future<Harness> open(WidgetTester t, {double textScale = 1, bool single = true}) async {
    result = null;
    closed = false;
    final h = await Harness.create(t);
    await h.pump(
      t,
      Scaffold(
        body: Builder(
          builder: (c) => TextButton(
            onPressed: () async {
              result = await ExportSheet.show(c, playlist: single ? _playlist : null);
              closed = true;
            },
            child: const Text('apri'),
          ),
        ),
      ),
      textScale: textScale,
    );
    await t.tap(find.text('apri'));
    await t.pumpAndSettle();
    return h;
  }

  Future<void> tapVisible(WidgetTester t, Finder f) async {
    await t.ensureVisible(f);
    await t.pumpAndSettle();
    await t.tap(f);
    await t.pumpAndSettle();
  }

  testWidgets('header, three formats with their use, relative paths only for M3U8', (t) async {
    final h = await open(t);
    expect(find.text('Esporta playlist'), findsOneWidget);
    expect(find.text('Viaggio lungo'), findsOneWidget);
    expect(find.text('37 brani'), findsOneWidget);
    for (final s in ['M3U8', 'CSV', 'JSON', 'Per aprirla in altri lettori musicali', 'Percorsi relativi']) {
      expect(find.text(s), findsOneWidget);
    }
    await tapVisible(t, find.text('CSV'));
    expect(find.text('Percorsi relativi'), findsNothing);
    await h.dispose(t);
  });

  for (final format in ExportFormat.values) {
    testWidgets('returns ${format.name}; relative only for M3U8', (t) async {
      final h = await open(t);
      // Switched on while M3U8 is selected, then another format is picked.
      await tapVisible(t, find.text('Percorsi relativi'));
      await tapVisible(t, find.byKey(ValueKey(format)));
      await tapVisible(t, find.text('Esporta'));
      expect(result?.format, format);
      expect(result?.relative, format == ExportFormat.m3u8);
      await h.dispose(t);
    });
  }

  testWidgets('«Annulla» returns nothing', (t) async {
    final h = await open(t);
    await tapVisible(t, find.text('Annulla'));
    expect(closed, isTrue);
    expect(result, isNull);
    await h.dispose(t);
  });

  testWidgets('all playlists: no single playlist header', (t) async {
    final h = await open(t, single: false);
    expect(find.text('Esporta tutte le playlist'), findsOneWidget);
    expect(find.textContaining('tutti in uno ZIP'), findsOneWidget);
    expect(find.text('Viaggio lungo'), findsNothing);
    await h.dispose(t);
  });

  testWidgets('360 wide with 200% text does not overflow', (t) async {
    t.view.physicalSize = const Size(360, 640);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final h = await open(t, textScale: 2);
    await tapVisible(t, find.text('Esporta'));
    expect(t.takeException(), isNull);
    expect(result?.format, ExportFormat.m3u8);
    await h.dispose(t);
  });
}
