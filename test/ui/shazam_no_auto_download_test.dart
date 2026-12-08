import 'package:codecore/core/platform.dart' as platform;
import 'package:codecore/providers/shazam_providers.dart';
import 'package:codecore/providers/smart_search_providers.dart';
import 'package:codecore/providers/youtube_providers.dart';
import 'package:codecore/services/online/catalog/collection_matcher.dart';
import 'package:codecore/services/online/ytdlp/download_queue.dart' show DownloadItem;
import 'package:codecore/services/online/catalog/external_collection.dart';
import 'package:codecore/services/online/search/shared_text.dart';
import 'package:codecore/core/online/yt_types.dart';
import 'package:codecore/ui/screens/settings/download_settings_tiles.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';
import '../support/fake_ytm.dart';

class _Matcher implements CollectionMatcher {
  @override
  Stream<(int, TrackMatch)> match(List<ExternalTrack> tracks) async* {
    yield (0, TrackReady.online(ytmSong('y1', 'Siren', artist: 'The Chainsmokers')));
  }

  @override
  void cancel() {}
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _Downloads extends DownloadsNotifier {
  final added = <String>[];
  @override
  List<DownloadItem> build() => const [];
  @override
  Future<bool> add(YtResult r, {String? tag}) async {
    added.add(r.id);
    return false;
  }
}

void main() {
  testWidgets('no «Scarica i brani da Shazam» option; a recognised song goes to the playlist, nothing is downloaded', (tester) async {
    platform.debugIsAndroidOverride = true;
    addTearDown(() => platform.debugIsAndroidOverride = null);
    tester.view.physicalSize = const Size(400, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final h = await Harness.create(tester, streamDefault: true);
    final downloads = _Downloads();
    await h.pump(
      tester,
      const Scaffold(body: SingleChildScrollView(child: DownloadSettingsTiles())),
      extraOverrides: [
        collectionMatcherProvider.overrideWith((ref, page) => _Matcher()),
        downloadsProvider.overrideWith(() => downloads),
      ],
    );
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 150)));
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.byKey(const ValueKey('shazam-auto-download')), findsNothing, reason: 'the option is gone (D-867)');
    final c = ProviderScope.containerOf(tester.element(find.byType(Scaffold).first));

    final r = await tester.runAsync(() => c.read(shazamInboxProvider).add(const ShazamShare('Siren', 'The Chainsmokers')));
    expect(r, isA<ShazamAdded>());
    expect(downloads.added, isEmpty, reason: 'nothing is downloaded any more');
    await h.dispose(tester);
  });
}
