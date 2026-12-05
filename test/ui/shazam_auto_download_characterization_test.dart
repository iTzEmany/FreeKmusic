import 'package:codecore/core/platform.dart' as platform;
import 'package:codecore/providers/settings_providers.dart';
import 'package:codecore/providers/shazam_providers.dart';
import 'package:codecore/providers/smart_search_providers.dart';
import 'package:codecore/providers/youtube_providers.dart';
import 'package:codecore/services/online/collection_matcher.dart';
import 'package:codecore/services/online/download_queue.dart' show DownloadItem;
import 'package:codecore/services/online/external_collection.dart';
import 'package:codecore/services/online/shared_text.dart';
import 'package:codecore/services/online/youtube_service.dart';
import 'package:codecore/ui/screens/settings/download_settings_tiles.dart';
import 'package:flutter/material.dart';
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
  testWidgets('«Scarica i brani da Shazam» on, in streaming: a saved row, no download', (tester) async {
    // CHAR-DEFECT F-1008: flips on purpose in phase 182 (the option goes away, D-867)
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

    final tile = find.byKey(const ValueKey('shazam-auto-download'));
    await tester.ensureVisible(tile);
    await tester.tap(tile);
    await tester.pump(const Duration(milliseconds: 300));
    final c = ProviderScope.containerOf(tester.element(find.byType(Scaffold).first));
    expect(c.read(shazamAutoDownloadProvider), isTrue);

    final r = await tester.runAsync(() => c.read(shazamInboxProvider).add(const ShazamShare('Siren', 'The Chainsmokers')));
    expect(r, isA<ShazamAdded>());
    expect(downloads.added, isEmpty, reason: 'streaming mode saves the row; nothing is downloaded');
    await h.dispose(tester);
  });
}
