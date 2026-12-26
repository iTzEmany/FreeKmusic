// How the order of the lists is remembered today.
import 'package:codecore/providers/settings_providers.dart' show settingsProvider;
import 'package:codecore/ui/screens/home/home_blocks.dart' show AddedLately;
import 'package:codecore/ui/screens/library/library_screen.dart';
import 'package:codecore/ui/shell/app_shell.dart';
import 'package:codecore/ui/widgets/track_row.dart';
import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app_harness.dart';
import '../support/wait_until.dart';

/// Ends the route animations under way.
Future<void> _settle(WidgetTester tester) async {
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pump(const Duration(milliseconds: 300));
}

Future<Harness> _open(WidgetTester tester, Widget child) async {
  tester.view.physicalSize = const Size(400, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final h = await Harness.create(tester, tracks: 4);
  await h.pump(tester, child);
  return h;
}

List<String> _titles(WidgetTester tester) =>
    [for (final r in tester.widgetList<TrackRow>(find.byType(TrackRow))) r.track.title];

Future<void> _tap(WidgetTester tester, Finder f) async {
  await pumpUntil(tester, () => f.evaluate().isNotEmpty, reason: '$f');
  await _settle(tester);
  await tester.tap(f);
  await _settle(tester);
}

Future<void> _shows(WidgetTester tester, List<String> titles) =>
    pumpUntil(tester, () => listEquals(_titles(tester), titles), reason: '$titles');

void main() {
  // Flipped by F-1755 (fase 264)
  testWidgets('after «Aggiunti da poco» on Home, «Tutti i brani» stays sorted by date', (tester) async {
    final h = await _open(tester, const AppShell());
    await _tap(tester, find.text('Libreria').last);
    await _tap(tester, find.text('Tutti i brani'));
    await _shows(tester, ['Song 0', 'Song 2', 'Song 1', 'Song 3']); // the default order (by album) at first
    await _tap(tester, find.text('Home').last);
    await _tap(tester, find.descendant(of: find.byType(AddedLately), matching: find.byType(TextButton)));
    await _shows(tester, ['Song 3', 'Song 2', 'Song 1', 'Song 0']);
    await _tap(tester, find.text('Libreria').last);
    await _tap(tester, find.text('Tutti i brani'));
    await _shows(tester, ['Song 3', 'Song 2', 'Song 1', 'Song 0']);
    await h.dispose(tester);
  });

  testWidgets('the order chosen for albums leaves the playlists as they were (F-1758)', (tester) async {
    final h = await _open(tester, const Scaffold(body: LibraryScreen()));
    await _tap(tester, find.text('Album').first);
    await _tap(tester, find.byKey(const ValueKey('sort-button')));
    await _tap(tester, find.text('Titolo').last);
    await _tap(tester, find.byType(BackButton));
    await _tap(tester, find.text('Artisti').first);
    await pumpUntil(tester, () => find.byKey(const ValueKey('sort-button')).evaluate().isNotEmpty);
    expect(find.textContaining('Titolo A-Z'), findsNothing);
    final settings = ProviderScope.containerOf(tester.element(find.byType(LibraryScreen, skipOffstage: false))).read(settingsProvider);
    expect(settings.listSorts['albums'], 'title:asc');
    expect(settings.listSorts['playlists'], 'recent:desc');
    await h.dispose(tester);
  });
}
