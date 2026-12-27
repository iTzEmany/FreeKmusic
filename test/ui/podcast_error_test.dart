import 'package:codecore/core/podcast/podcast_models.dart';
import 'package:codecore/providers/podcast_discover_providers.dart';
import 'package:codecore/providers/podcast_providers.dart';
import 'dart:io' show SocketException;

import 'package:codecore/services/podcast/feed_fetcher.dart';
import 'package:codecore/services/podcast/podcast_net_error.dart';
import 'package:codecore/ui/screens/podcast/podcast_preview_screen.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';

class _Fail implements HttpClientAdapter {
  _Fail(this.type);
  final DioExceptionType type;
  @override
  Future<ResponseBody> fetch(RequestOptions o, Stream<List<int>>? b, Future<void>? c) async =>
      throw DioException(requestOptions: o, type: type);
  @override
  void close({bool force = false}) {}
}

Future<PodcastErrorKind> _kindOf(DioExceptionType t) async {
  final fetch = dioFeedFetcher(dio: Dio()..httpClientAdapter = _Fail(t));
  try {
    await fetch('https://x/feed');
  } on PodcastException catch (e) {
    return e.kind;
  }
  throw StateError('no error');
}

// Changed by 270.8: names and texts of the glossary.
void main() {
  test('a SocketException is offline, any other failure a server error', () {
    expect(podcastNetKind(const SocketException('x')), PodcastErrorKind.offline);
    expect(podcastNetKind(StateError('x')), PodcastErrorKind.network);
  });

  test('no connection, timeout and server error are told apart', () async {
    expect(await _kindOf(DioExceptionType.connectionError), PodcastErrorKind.offline);
    expect(await _kindOf(DioExceptionType.receiveTimeout), PodcastErrorKind.network);
  });

  const listing = PodcastListing(
    origin: PodcastOrigin.apple,
    title: 'La Zanzara',
    feedUrl: 'https://x/feed',
  );
  for (final (kind, text) in [
    (PodcastErrorKind.offline, 'Non riesco a collegarmi: controlla la connessione a internet.'),
    (PodcastErrorKind.network, 'Non riesco a raggiungere il server. Controlla la connessione e riprova.'),
    (PodcastErrorKind.notFeed, 'Questo indirizzo non è un feed di podcast.'),
  ]) {
    testWidgets('$kind: the error page keeps the show title and «Riprova»', (tester) async {
      final h = await Harness.create(tester);
      var calls = 0;
      await h.pump(
        tester,
        const PodcastPreviewScreen(listing: listing),
        extraOverrides: [
          podcastPreviewProvider.overrideWith((ref, key) async {
            calls++;
            throw PodcastException(kind);
          }),
        ],
      );
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('La Zanzara'), findsOneWidget);
      expect(find.text(text), findsOneWidget);
      await tester.tap(find.text('Riprova'));
      await tester.pump(const Duration(milliseconds: 300));
      expect(calls, 2);
      await h.dispose(tester);
    });
  }
}
