// Fase 265 (265.1, 265.4): the six ways into the Search tab with a text, and who sees the tab.
import 'dart:async';

import 'package:codecore/core/constants.dart' show kEnableYoutube;
import 'package:codecore/core/online/yt_types.dart' show YtResult;
import 'package:codecore/core/platform.dart' show debugIsDesktopOverride;
import 'package:codecore/providers/exportify_providers.dart' show IncomingText, incomingTextProvider;
import 'package:codecore/providers/nav_providers.dart';
import 'package:codecore/providers/online_collection_providers.dart';
import 'package:codecore/providers/player_providers.dart';
import 'package:codecore/providers/shazam_providers.dart';
import 'package:codecore/providers/smart_search_providers.dart';
import 'package:codecore/providers/ui_providers.dart';
import 'package:codecore/providers/youtube_providers.dart';
import 'package:codecore/providers/ytm_catalog_providers.dart';
import 'package:codecore/services/online/catalog/collection_matcher.dart';
import 'package:codecore/services/online/catalog/external_collection.dart';
import 'package:codecore/services/online/catalog/external_links.dart';
import 'package:codecore/services/online/search/shared_text.dart' show ShazamShare;
import 'package:codecore/ui/screens/library/library_screen.dart';
import 'package:codecore/ui/screens/online/online_playlist_screen.dart';
import 'package:codecore/ui/screens/radio/radio_actions.dart';
import 'package:codecore/ui/screens/releases/followed_artists_screen.dart';
import 'package:codecore/ui/screens/search/search_screen.dart';
import 'package:codecore/ui/screens/youtube/online_results.dart';
import 'package:codecore/ui/shell/app_shell.dart';
import 'package:codecore/ui/shell/bottom_bar.dart';
import 'package:codecore/ui/shell/desktop_sidebar.dart';
import 'package:codecore/ui/shell/shazam_share.dart';
import 'package:dio/dio.dart' show CancelToken;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app_harness.dart';
import '../support/fake_youtube.dart';
import '../support/fake_ytm.dart';

class _Inbox implements ShazamInbox {
  @override
  Future<ShazamResult> add(ShazamShare s) async => const ShazamNotFound();
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _Ctrl implements PlayerController {
  @override
  bool inJam = false;
  @override
  bool isPlayingList(Object key) => false;
  @override
  Future<bool?> playFromSearch({Object? track, YtResult? online}) async => true;
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _Reader implements ExternalReader {
  @override
  Future<ExternalCollection> read(ExternalLink link, {CancelToken? cancelToken}) async => const ExternalCollection(
    title: 'Chart',
    kind: CollectionKind.playlist,
    sourceUrl: 'https://www.deezer.com/playlist/1',
    tracks: [ExternalTrack(title: 'Two', artists: ['Band'], key: 'k')],
  );
}

class _Matcher implements CollectionMatcher {
  @override
  Stream<(int, TrackMatch)> match(List<ExternalTrack> tracks) => Stream.value((0, const TrackNotFound()));
  @override
  void cancel() {}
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

void _size(WidgetTester t, Size size) {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
}

Future<Harness> _shell(WidgetTester t, {List<Override> extra = const [], Size size = const Size(400, 900)}) async {
  _size(t, size);
  final h = await Harness.create(t, tracks: 2);
  await h.pump(t, const AppShell(), extraOverrides: [
    youtubeServiceProvider.overrideWithValue(FakeYoutube()),
    ytmCatalogProvider.overrideWithValue(FakeCatalog((_) async => null)),
    smartSearchProvider.overrideWith((ref, request) => const Stream.empty()),
    ...extra,
  ]);
  await _settle(t);
  return h;
}

/// The Search tab is on screen with [text] in its field.
void _expectSearch(WidgetTester t, String text) {
  expect(_container(t).read(navIndexProvider), NavTab.search.index);
  final field = find.descendant(of: find.byType(SearchScreen), matching: find.byType(TextField));
  expect(t.widget<TextField>(field).controller!.text, text);
  // The text is searched, not only written.
  if (text.isNotEmpty) expect(t.widget<OnlineResults>(find.byType(OnlineResults)).query, text);
}

void main() {
  testWidgets('a shared link', (t) async {
    final shared = StreamController<IncomingText>();
    addTearDown(shared.close);
    final h = await _shell(t, extra: [incomingTextProvider.overrideWith((ref) => shared.stream)]);
    shared.add(IncomingText('some words'));
    await _settle(t);
    _expectSearch(t, 'some words');
    await h.dispose(t);
  }, skip: !kEnableYoutube);

  // Flipped by F-1703 (fase 265): without Music there is no «Cerca» action.
  testWidgets('Shazam, the song not found', (t) async {
    final h = await _shell(t, extra: [shazamInboxProvider.overrideWithValue(_Inbox())]);
    unawaited(handleShazamShare(t.element(find.byType(AppShell)), _ref(t), const ShazamShare('Siren', 'Band')));
    await _settle(t);
    await t.tap(find.widgetWithText(SnackBarAction, 'Cerca'));
    await _settle(t);
    _expectSearch(t, 'Siren Band');
    await h.dispose(t);
  }, skip: !kEnableYoutube);

  testWidgets('a pasted link (Ctrl+L)', (t) async {
    debugIsDesktopOverride = true;
    addTearDown(() => debugIsDesktopOverride = null);
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.getData') return <String, Object?>{'text': 'https://example.com/x'};
      return null;
    });
    addTearDown(() => t.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
    final h = await _shell(t, size: const Size(1280, 800));
    await t.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await t.sendKeyEvent(LogicalKeyboardKey.keyL);
    await t.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await _settle(t);
    _expectSearch(t, 'https://example.com/x');
    await h.dispose(t);
  }, skip: !kEnableYoutube);

  testWidgets('«Cerca questo brano» of the radio', (t) async {
    final h = await _shell(t);
    searchOnAir(t.element(find.byType(AppShell)), _ref(t), 'Queen - Radio Ga Ga');
    await _settle(t);
    _expectSearch(t, 'Queen - Radio Ga Ga');
    await h.dispose(t);
  }, skip: !kEnableYoutube);

  testWidgets('«Cerca online» of the Library lens', (t) async {
    final h = await _shell(t);
    _container(t).read(navIndexProvider.notifier).set(NavTab.library.index);
    await _settle(t);
    await t.tap(find.descendant(of: find.byType(LibraryScreen), matching: find.byIcon(Icons.search_rounded)));
    await _settle(t);
    await t.enterText(find.descendant(of: find.byType(LibraryScreen), matching: find.byType(TextField)), 'oasis');
    await _settle(t);
    await t.tap(find.text('Cerca «oasis» online'));
    await _settle(t);
    _expectSearch(t, 'oasis');
    await h.dispose(t);
  }, skip: !kEnableYoutube);

  testWidgets('«Cerca a mano» on a chart or an imported list', (t) async {
    final h = await _shell(t, extra: [
      playerControllerProvider.overrideWithValue(_Ctrl()),
      externalReaderProvider.overrideWith((ref, s) => _Reader()),
      collectionMatcherProvider.overrideWith((ref, page) => _Matcher()),
    ]);
    unawaited(_container(t).read(tabNavigatorKeysProvider)[NavTab.home.index].currentState!.push(MaterialPageRoute<void>(
      builder: (_) => const OnlinePlaylistScreen(
        OnlineCollectionRef.external(ExternalLink(ExternalService.deezer, ExternalLinkKind.playlist, '1')),
      ),
    )));
    await _settle(t);
    await t.tap(find.text('Cerca a mano'));
    await _settle(t);
    _expectSearch(t, 'Two Band');
    await h.dispose(t);
  }, skip: !kEnableYoutube);

  // F-1866 (265.6): the one Search page, lit as a tab, with the Music field ready.
  testWidgets('«Cerca» of an empty followed artists page', (t) async {
    final h = await _shell(t);
    _container(t).read(navIndexProvider.notifier).set(NavTab.library.index);
    await _settle(t);
    unawaited(_container(t)
        .read(tabNavigatorKeysProvider)[NavTab.library.index]
        .currentState!
        .push(MaterialPageRoute<void>(builder: (_) => const FollowedArtistsScreen())));
    await _settle(t);
    await t.tap(find.widgetWithText(FilledButton, 'Cerca'));
    await _settle(t);
    _expectSearch(t, '');
    expect(find.byType(SearchScreen, skipOffstage: false), findsOneWidget);
    expect(_container(t).read(searchSectionProvider), SearchSection.music);
    expect(_container(t).read(searchFocusProvider(SearchSection.music)).hasFocus, isTrue);
    await h.dispose(t);
  }, skip: !kEnableYoutube);

  testWidgets('Ctrl+F from Radio or Podcast lands on Musica', (t) async {
    debugIsDesktopOverride = true;
    addTearDown(() => debugIsDesktopOverride = null);
    final h = await _shell(t, size: const Size(1280, 800));
    for (final s in [SearchSection.radio, SearchSection.podcast]) {
      _container(t).read(navIndexProvider.notifier).set(NavTab.search.index);
      _container(t).read(searchSectionProvider.notifier).set(s);
      await _settle(t);
      await t.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await t.sendKeyEvent(LogicalKeyboardKey.keyF);
      await t.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await _settle(t);
      expect(_container(t).read(searchSectionProvider), SearchSection.music);
    }
    await h.dispose(t);
  }, skip: !kEnableYoutube);

  // F-1700 (265.4): the tab is there in the lite build too.
  testWidgets('without YouTube the dock and the sidebar still have Search', (t) async {
    final h = await _shell(t, extra: [searchHasMusicProvider.overrideWithValue(false)]);
    expect(find.descendant(of: find.byType(ShellDock), matching: find.text('Cerca')), findsOneWidget);
    t.view.physicalSize = const Size(1280, 800);
    await _settle(t);
    expect(find.descendant(of: find.byType(DesktopSidebar), matching: find.text('Cerca')), findsOneWidget);
    await h.dispose(t);
  });

  testWidgets('without Music an imported list offers no «Cerca a mano»', (t) async {
    final h = await _shell(t, extra: [
      searchHasMusicProvider.overrideWithValue(false),
      playerControllerProvider.overrideWithValue(_Ctrl()),
      externalReaderProvider.overrideWith((ref, s) => _Reader()),
      collectionMatcherProvider.overrideWith((ref, page) => _Matcher()),
    ]);
    unawaited(_container(t).read(tabNavigatorKeysProvider)[NavTab.home.index].currentState!.push(MaterialPageRoute<void>(
      builder: (_) => const OnlinePlaylistScreen(
        OnlineCollectionRef.external(ExternalLink(ExternalService.deezer, ExternalLinkKind.playlist, '1')),
      ),
    )));
    await _settle(t);
    expect(find.byKey(const ValueKey('notfound-0')), findsOneWidget);
    expect(find.text('Cerca a mano'), findsNothing);
    await h.dispose(t);
  });

  testWidgets('without Music: Ctrl+L says so and stays put, Ctrl+F opens the lens', (t) async {
    debugIsDesktopOverride = true;
    addTearDown(() => debugIsDesktopOverride = null);
    final h = await _shell(t, extra: [searchHasMusicProvider.overrideWithValue(false)], size: const Size(1280, 800));
    Future<void> ctrl(LogicalKeyboardKey key) async {
      await t.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await t.sendKeyEvent(key);
      await t.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await _settle(t);
    }

    await ctrl(LogicalKeyboardKey.keyL);
    expect(find.text('Questa versione non cerca musica online'), findsOneWidget);
    expect(_container(t).read(navIndexProvider), NavTab.home.index);
    await ctrl(LogicalKeyboardKey.keyF);
    expect(_container(t).read(navIndexProvider), NavTab.library.index);
    await h.dispose(t);
  });
}
