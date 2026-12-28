import 'dart:convert';

import 'package:codecore/data/settings/jam_secret_store.dart';
import 'package:codecore/services/online/catalog/discogs_client.dart';
import 'package:codecore/services/online/catalog/discogs_key.dart';
import 'package:dio/dio.dart';

/// Discogs from memory: [answer] gives status and JSON body for a request.
class FakeDiscogsAdapter implements HttpClientAdapter {
  FakeDiscogsAdapter(this.answer);

  (int, Object?) Function(RequestOptions) answer;
  final sent = <RequestOptions>[];

  List<String> get paths => [for (final r in sent) r.uri.path];

  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<List<int>>? requestStream, Future<void>? cancelFuture) async {
    sent.add(options);
    final (code, body) = answer(options);
    return ResponseBody.fromString(jsonEncode(body), code, headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    });
  }

  @override
  void close({bool force = false}) {}
}

/// A client over [adapter]; [token] null = no key. No real waits.
(DiscogsClient, DiscogsKeyStore) fakeDiscogs(FakeDiscogsAdapter adapter, {String? token = 'SecretToken123', DateTime Function()? now}) {
  final store = DiscogsKeyStore(MemoryJamSecretStore({discogsTokenKey: ?token}));
  final dio = Dio(BaseOptions(validateStatus: (_) => true))..httpClientAdapter = adapter;
  return (DiscogsClient(store, dio: dio, pause: (_) async {}, now: now ?? () => DateTime(2026)), store);
}
