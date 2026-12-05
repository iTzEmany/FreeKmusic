// Wire fixtures of the v1.9.0 LAN protocol (task 181.2, F-208): offers, PIN browse, manual link, /sync/*, TrackRef.
// Fixtures in test/fixtures/wire/1.9.0/{lan,sync} come from the v1.9.0 code with test data only.
import 'dart:convert';
import 'dart:io';

import 'package:codecore/services/backup/user_data.dart';
import 'package:codecore/services/share/collection_sync.dart';
import 'package:codecore/services/share/lan_server.dart';
import 'package:codecore/services/share/offers.dart';
import 'package:codecore/services/share/playlist_sync.dart';
import 'package:codecore/services/share/share_link.dart';
import 'package:codecore/services/share/tables_sync.dart';
import 'package:codecore/services/share/track_meta.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shelf/shelf.dart';

String _read(String p) => File('test/fixtures/wire/1.9.0/$p').readAsStringSync();
Object? _json(String p) => jsonDecode(_read(p));

/// Posts [fixture] to the offer route as a LAN peer and returns the parsed offer.
Future<IncomingOffer> _receive(String fixture) async {
  final svc = OfferService(deviceId: 'dev-test-b', deviceName: 'Test Tablet');
  addTearDown(svc.dispose);
  final res = await svc
      .buildRouter(clientIp: (_) => '192.168.1.50')
      .call(Request('POST', Uri.parse('http://x/'), body: _read(fixture)));
  expect(res.statusCode, 202, reason: fixture);
  return svc.incoming.values.single;
}

/// The sender of the fixture again: the entries rebuilt from what the receiver read, then the payload written.
String _rewrite(IncomingOffer o, {int port = 4567, int? tls}) {
  final entries = <ShareEntry>[
    for (final i in o.items)
      ShareEntry(
        id: i.id,
        path: '/x/${i.id}',
        title: i.title,
        artist: i.artist,
        album: i.album,
        sizeBytes: i.sizeBytes,
        durationMs: 0,
        ext: i.ext,
        meta: i.meta,
        coverPath: i.hasCover ? '/x/c' : null,
      ),
    for (final (n, s) in o.streams.indexed)
      ShareEntry(
        id: 1000 + n,
        path: '',
        title: s.title,
        artist: s.artist,
        album: s.album,
        sizeBytes: 0,
        durationMs: s.durationMs,
        ext: '',
        streamKey: s.key,
        shadow: s.shadow,
        meta: s.meta,
      ),
  ];
  final out = OutgoingOffer(
    offerId: o.offerId,
    toId: 'dev-test-b',
    toName: 'Test Tablet',
    token: o.token,
    entries: {for (final e in entries) e.id: e},
    playlist: o.playlist,
  );
  return jsonEncode(OfferService(deviceId: o.fromId, deviceName: o.fromName).offerPayload(out, port, tlsPort: tls));
}

void main() {
  group('offers', () {
    test('a track offer is read, and written back byte for byte', () async {
      final o = await _receive('lan/offer_track.json');
      expect((o.fromId, o.fromName, o.fromPort, o.fromTlsPort), ('dev-test-a', 'Test Phone', 4567, 4568));
      expect(o.items.single.title, 'Blue Hour');
      expect(o.items.single.hasCover, isTrue);
      expect(o.items.single.meta!.youtubeId, 'dQw4w9WgXcQ');
      expect(o.items.single.meta!.credits.single.name, 'Test Producer');
      expect(o.playlist, isNull);
      expect(_rewrite(o, tls: 4568), _read('lan/offer_track.json'));
    });

    test('an album offer (loose tracks, no tlsPort) keeps the order and is rewritten byte for byte', () async {
      final o = await _receive('lan/offer_album.json');
      expect([for (final i in o.items) i.id], [1, 2]);
      expect(o.fromTlsPort, isNull);
      expect(o.items.every((i) => i.album == 'Test Album'), isTrue);
      expect(_rewrite(o), _read('lan/offer_album.json'));
    });

    test('a playlist offer: part 1 of 2, files, a saved stream and a shadow row, in order; byte for byte', () async {
      final o = await _receive('lan/offer_playlist_part1.json');
      final pl = o.playlist!;
      expect((pl.key, pl.name, pl.part, pl.parts), ('plkey-0001', 'Test Playlist', 1, 2));
      expect([for (final r in pl.order) r.item ?? r.stream], [1, 'youtube:dQw4w9WgXcQ', 'youtube:9bZkp7q19f0', 2]);
      expect([for (final s in o.streams) (s.key, s.shadow)], [('youtube:dQw4w9WgXcQ', false), ('youtube:9bZkp7q19f0', true)]);
      expect(_rewrite(o, tls: 4568), _read('lan/offer_playlist_part1.json'));
    });

    test('every offer fixture is also read by the strict item parser', () {
      for (final f in ['lan/offer_track.json', 'lan/offer_album.json', 'lan/offer_playlist_part1.json']) {
        final m = _json(f) as Map;
        expect([for (final i in m['items'] as List) OfferItem.tryParse(i)], everyElement(isNotNull), reason: f);
      }
    });
  });

  group('PIN browse and manual link', () {
    final entries = [
      for (final i in [1, 2])
        ShareEntry(
          id: i,
          path: '/x',
          title: i == 1 ? 'Blue Hour' : 'Second Song',
          artist: 'Test Artist',
          album: 'Test Album',
          sizeBytes: 1000 * i,
          durationMs: 180000,
          ext: 'mp3',
        ),
    ];
    final handler = buildShareHandler(
      entries: entries,
      guard: LanGuard(pin: '123456'),
      deviceName: 'Test Phone',
      clientIp: (_) => '192.168.1.50',
    );

    test('/hello is byte for byte the 1.9.0 answer', () async {
      final r = await handler(Request('GET', Uri.parse('http://x/hello')));
      expect(await r.readAsString(), _read('lan/hello.json'));
    });

    test('/manifest with the PIN lists the tracks; the 1.9.0 manifest is read by the strict parser', () async {
      final fixture = _json('lan/manifest.json') as List;
      expect(fixture, hasLength(2));
      expect([for (final m in fixture) OfferItem.tryParse(m)], everyElement(isNotNull));
      expect((fixture.first as Map)['meta'], isNotNull);
      // The current server writes the same bytes for the second track (the first one has a meta in the fixture).
      final r = await handler(Request('GET', Uri.parse('http://x/manifest'), headers: {'x-pin': '123456'}));
      final now = jsonDecode(await r.readAsString()) as List;
      expect([for (final m in now) (m as Map)['id']], [1, 2]);
      expect(now.last, fixture.last);
    });

    test('the manual link of the QR code: the 1.9.0 text is read, odd ones are not', () {
      final l = parseShareLink(_read('lan/link_manual.txt'))!;
      expect((l.host, l.port, l.pin), ('192.168.1.20', 4567, '123456'));
      expect(l.toString(), _read('lan/link_manual.txt'));
      for (final bad in [
        'http://8.8.8.8:4567/?pin=123456',
        'http://192.168.1.20:4567/',
        'http://192.168.1.20:4567/?pin=12345',
        'https://192.168.1.20:4567/?pin=123456',
      ]) {
        expect(parseShareLink(bad), isNull, reason: bad);
      }
    });
  });

  group('/sync/* bodies', () {
    test('TrackRef: file, outside every folder and stream forms are read and written byte for byte', () {
      final raw = _json('sync/trackrefs.json') as List;
      final refs = [for (final j in raw) RemotePlaylist.parseTrackRef(j)];
      expect([for (final r in refs) (r.folder, r.relPath, r.streamKey)], [
        ('/test/music', 'Artist/Album/01 One.mp3', null),
        ('/test/other/two.flac', null, null),
        (null, null, 'youtube:dQw4w9WgXcQ'),
      ]);
      expect(jsonEncode([for (final r in refs) r.toJson()]), _read('sync/trackrefs.json'));
    });

    test('GET /sync/playlists', () {
      final body = _json('sync/playlists.json') as Map;
      final pls = [for (final p in body['playlists'] as List) RemotePlaylist.fromJson(p as Map<String, dynamic>)];
      expect([for (final p in pls) (p.name, p.items.length)], [('Test Playlist', 2), ('Empty one', 0)]);
      expect(jsonEncode({'playlists': [for (final p in pls) p.toJson()]}), _read('sync/playlists.json'));
    });

    test('GET /sync/collections: every list is read and written back byte for byte', () {
      final b = _json('sync/collections.json') as Map;
      List<Object?> l(String k) => b[k] as List;
      final favorites = [for (final j in l('favorites')) FavoriteCollectionData.tryParse(j)!];
      final streams = [for (final j in l('streams')) StreamEntry.tryParse(j)!];
      final tombs = [for (final j in l('tombstones')) TombstoneData.tryParse(j)!];
      final plays = [for (final j in l('plays')) PlayEntry.tryParse(j)!];
      final tags = [for (final j in l('tags')) TagEntry.tryParse(j)!];
      final tagged = [for (final j in l('tagged')) TaggedTrack.tryParse(j)!];
      expect((favorites.length, streams.length, tombs.length, plays.length, tags.length), (2, 1, 1, 1, 2));
      expect(tagged.single.tags, ['Gym', 'Calm']);
      expect(streams.single.favorite && streams.single.saved, isTrue);
      final again = {
        'favorites': [for (final x in favorites) x.toJson()],
        'streams': [for (final x in streams) x.toJson()],
        'tombstones': [for (final x in tombs) x.toJson()],
        'settings': b['settings'],
        'plays': [for (final x in plays) x.toJson()],
        'tags': [for (final x in tags) x.toJson()],
        'tagged': [for (final x in tagged) x.toJson()],
      };
      expect(jsonEncode(again), _read('sync/collections.json'));
    });

    test('GET /sync/inventory and POST /sync/texts', () {
      final inv = _json('sync/inventory.json') as Map;
      expect(inv['v'], 1);
      final refs = [for (final j in inv['tracks'] as List) RemotePlaylist.parseTrackRef(j)];
      expect(jsonEncode({'v': 1, 'at': inv['at'], 'tracks': [for (final r in refs) r.toJson()]}), _read('sync/inventory.json'));
      final t = _json('sync/texts.json') as Map;
      final texts = [for (final j in t['texts'] as List) TextEntry.tryParse(j)!];
      expect(texts.single.plain, 'la la');
      expect(jsonEncode({'texts': [for (final x in texts) x.toJson()], 'next': t['next']}), _read('sync/texts.json'));
    });

    test('POST /sync/want: the request is read like the route does', () {
      final b = _json('sync/want_request.json') as Map;
      final refs = [for (final e in b['refs'] as List) TrackRef.fromJson(e as Map<String, dynamic>)];
      expect((refs.length, b['port'], b['tlsPort']), (2, 4567, 4568));
      expect(jsonEncode({'refs': [for (final r in refs) r.toJson()], 'port': b['port'], 'tlsPort': b['tlsPort']}),
          _read('sync/want_request.json'));
      expect(_json('sync/want_response.json'), {'offered': 2});
    });
  });

  test('TrackMeta of the fixtures survives a parse and a write', () {
    final item = ((_json('lan/offer_track.json') as Map)['items'] as List).single as Map;
    expect(jsonEncode(TrackMeta.tryParse(item['meta'])!.toJson()), jsonEncode(item['meta']));
  });
}
