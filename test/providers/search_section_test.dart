// Fase 265 (265.2): one field per Search section, Music again on every entry, nothing of Music in lite.
import 'package:codecore/core/constants.dart' show kEnableYoutube;
import 'package:codecore/providers/nav_providers.dart';
import 'package:codecore/providers/shazam_providers.dart';
import 'package:codecore/providers/smart_search_providers.dart';
import 'package:codecore/providers/ui_providers.dart';
import 'package:codecore/services/online/search/shared_text.dart' show ShazamShare;
import 'package:codecore/ui/shell/app_shell.dart';
import 'package:codecore/ui/shell/shazam_share.dart';
import 'package:codecore/ui/shell/shell_nav.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app_harness.dart';

class _Inbox implements ShazamInbox {
  @override
  Future<ShazamResult> add(ShazamShare s) async => const ShazamNotFound();
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

Future<void> _settle(WidgetTester t) async {
  await t.runAsync(() => pumpEventQueue(times: 100));
  for (var i = 0; i < 3; i++) {
    await t.pump(const Duration(milliseconds: 300));
  }
}

ProviderContainer _container(WidgetTester t) => ProviderScope.containerOf(t.element(find.byType(AppShell)));

WidgetRef _ref(WidgetTester t) => t.element(find.byType(AppShell)) as WidgetRef;

Future<Harness> _shell(WidgetTester t, {List<Override> extra = const []}) async {
  t.view.physicalSize = const Size(400, 900);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final h = await Harness.create(t, tracks: 1);
  await h.pump(t, const AppShell(), extraOverrides: [
    smartSearchProvider.overrideWith((ref, request) => const Stream.empty()),
    shazamInboxProvider.overrideWithValue(_Inbox()),
    ...extra,
  ]);
  await _settle(t);
  return h;
}

void main() {
  test('each section has its own field and focus', () {
    final c = ProviderContainer();
    addTearDown(c.dispose);
    c.read(searchControllerProvider(SearchSection.podcast)).text = 'history';
    expect(c.read(searchControllerProvider(SearchSection.radio)).text, isEmpty);
    expect(c.read(searchControllerProvider(SearchSection.music)).text, isEmpty);
    expect(
      c.read(searchFocusProvider(SearchSection.music)),
      isNot(same(c.read(searchFocusProvider(SearchSection.radio)))),
    );
  });

  test('without YouTube Search starts on Podcast and Music cannot be picked', () {
    final c = ProviderContainer(overrides: [searchHasMusicProvider.overrideWithValue(false)]);
    addTearDown(c.dispose);
    expect(c.read(searchSectionProvider), SearchSection.podcast);
    c.read(searchSectionProvider.notifier).set(SearchSection.radio);
    c.read(searchSectionProvider.notifier).set(SearchSection.music);
    expect(c.read(searchSectionProvider), SearchSection.podcast);
  });

  testWidgets('leaving Search brings back Music with every field empty', (t) async {
    final h = await _shell(t);
    final c = _container(t);
    ShellNav.showSearch(t.element(find.byType(AppShell)), _ref(t), section: SearchSection.radio);
    await _settle(t);
    expect(c.read(searchSectionProvider), SearchSection.radio);
    for (final s in SearchSection.values) {
      c.read(searchControllerProvider(s)).text = s.name;
    }
    c.read(navIndexProvider.notifier).set(NavTab.home.index);
    await _settle(t);
    c.read(navIndexProvider.notifier).set(NavTab.search.index);
    await _settle(t);
    expect(c.read(searchSectionProvider), SearchSection.music);
    for (final s in SearchSection.values) {
      expect(c.read(searchControllerProvider(s)).text, isEmpty, reason: s.name);
    }
    await h.dispose(t);
  }, skip: !kEnableYoutube);

  testWidgets('the Shazam prefill opens Music even from Radio', (t) async {
    final h = await _shell(t);
    final c = _container(t);
    ShellNav.showSearch(t.element(find.byType(AppShell)), _ref(t), section: SearchSection.radio);
    await _settle(t);
    handleShazamShare(t.element(find.byType(AppShell)), _ref(t), const ShazamShare('Siren', 'Band'));
    await _settle(t);
    await t.tap(find.widgetWithText(SnackBarAction, 'Cerca'));
    await _settle(t);
    expect(c.read(searchSectionProvider), SearchSection.music);
    expect(c.read(searchControllerProvider(SearchSection.music)).text, 'Siren Band');
    await h.dispose(t);
  }, skip: !kEnableYoutube);

  testWidgets('without YouTube Shazam offers no «Cerca» and nothing opens Search', (t) async {
    final h = await _shell(t, extra: [searchHasMusicProvider.overrideWithValue(false)]);
    handleShazamShare(t.element(find.byType(AppShell)), _ref(t), const ShazamShare('Siren', 'Band'));
    await _settle(t);
    expect(find.text('Non trovato su YouTube Music: Siren'), findsOneWidget);
    expect(find.byType(SnackBarAction), findsNothing);
    openSearchWith(t.element(find.byType(AppShell)), _ref(t), 'words');
    await _settle(t);
    expect(_container(t).read(navIndexProvider), NavTab.home.index);
    expect(_container(t).read(searchPrefillProvider), isNull);
    await h.dispose(t);
  });
}
