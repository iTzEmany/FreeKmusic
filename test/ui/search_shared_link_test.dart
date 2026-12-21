import 'package:codecore/core/share/share_fragment.dart';
import 'package:codecore/providers/issue_providers.dart' show linkOpenerProvider;
import 'package:codecore/providers/player_providers.dart';
import 'package:codecore/providers/shared_link_providers.dart';
import 'package:codecore/ui/shell/shared_collection_import.dart' show handleSharedPage;
import 'package:codecore/providers/shared_lookup_providers.dart';
import 'package:codecore/providers/shuffle_plus_providers.dart' show networkProbeProvider;
import 'package:codecore/providers/youtube_providers.dart' show youtubeServiceProvider;
import 'package:codecore/ui/screens/youtube/online_results.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app_harness.dart';
import '../support/fake_youtube.dart';
import '../support/shared_page_fakes.dart';
import '../support/wait_until.dart';

const _fragment = SharedFragment(SharedKind.playlist, 'Serate', [
  SharedRow.id('abcdefghijk', artist: 'Marea Alta', title: 'Sera sul molo', seconds: 221),
]);

// A share link pasted in the search box opens its page on every platform; the text is never searched.
void main() {
  late Harness h;
  late FakeYoutube yt;
  late FakeOpener opener;
  final link = '$kSharePageUrl#${encodeShareFragment(_fragment)}';

  Future<void> paste(WidgetTester t, String query) async {
    t.view.physicalSize = const Size(400, 900);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    h = await Harness.create(t);
    yt = FakeYoutube();
    opener = FakeOpener();
    await h.pump(
      t,
      Scaffold(body: OnlineResults(query: query, submitted: 1)),
      extraOverrides: [
        youtubeServiceProvider.overrideWithValue(yt),
        playerControllerProvider.overrideWithValue(SharedCtrl()),
        networkProbeProvider.overrideWithValue(FakeNet(true)),
        linkOpenerProvider.overrideWithValue(opener),
        sharedLinkOpenerProvider.overrideWithValue((c, r, s) => handleSharedPage(c, r, s)),
        sharedYoutubeProvider.overrideWithValue(false), // the page itself makes no request here
      ],
    );
  }

  testWidgets('a valid link opens the shared page, nothing is searched', (t) async {
    await paste(t, link);
    await pumpUntil(t, () => find.text('Playlist condivisa').evaluate().isNotEmpty);
    expect(find.text('Sera sul molo'), findsOneWidget);
    expect(yt.calls, isEmpty);
    await h.dispose(t);
  });

  testWidgets('a link with text around it opens the page too', (t) async {
    await paste(t, 'senti questa: $link che bella!');
    await pumpUntil(t, () => find.text('Playlist condivisa').evaluate().isNotEmpty);
    expect(yt.calls, isEmpty);
    await h.dispose(t);
  });

  testWidgets('a hostile link (bad fragment, foreign address in it) says it is invalid and searches nothing', (t) async {
    await paste(t, '$kSharePageUrl#AAAA https://evil.example/x');
    await pumpUntil(t, () => find.text('Link di condivisione non valido').evaluate().isNotEmpty);
    await t.pump(const Duration(milliseconds: 400)); // the snack bar slides in
    await t.tap(find.text('Apri la pagina'));
    await t.pump();
    expect(opener.urls, [kSharePageUrl]);
    expect(yt.calls, isEmpty);
    await h.dispose(t);
  });
}
