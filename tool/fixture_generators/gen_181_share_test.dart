// Throwaway generator (task 181.2): writes the wire fixtures from the v1.9.0 code. Usage: dart run tool/gen_181_share.dart <outdir>
import 'dart:convert';
import 'dart:io';

import 'package:basic_utils/basic_utils.dart';
import 'package:codecore/data/settings/settings_store.dart';
import 'package:codecore/services/audio/play_queue.dart';
import 'package:codecore/services/backup/user_data.dart';
import 'package:codecore/services/online/credits.dart';
import 'package:codecore/services/share/collection_sync.dart';
import 'package:codecore/services/share/continue_routes.dart' show ContinueNow;
import 'package:codecore/services/share/continue_snapshot.dart';
import 'package:codecore/services/share/device_identity.dart';
import 'package:codecore/services/share/lan_server.dart';
import 'package:codecore/services/share/move_journal.dart';
import 'package:codecore/services/share/move_manifest.dart';
import 'package:codecore/services/share/offers.dart';
import 'package:codecore/services/share/playlist_sync.dart';
import 'package:codecore/services/share/request_signing.dart';
import 'package:codecore/services/share/settings_sync.dart';
import 'package:codecore/services/share/tables_sync.dart';
import 'package:codecore/services/share/track_meta.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shelf/shelf.dart';

late String out;

void w(String path, Object body) {
  final f = File('$out/$path')..createSync(recursive: true);
  f.writeAsStringSync(body is String ? body : jsonEncode(body));
}

const sha = 'e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855';
const uuid1 = '11111111-2222-4333-8444-555555555555', uuid2 = 'aaaaaaaa-bbbb-4ccc-8ddd-eeeeeeeeeeee';

void main() {
  test('generate', () async {
    out = Platform.environment['GEN_OUT']!;
    await lan();
    sync();
    cont();
    settings();
    await move();
    await tls();
  });
}

final _meta = TrackMeta(
  title: 'Blue Hour', artist: 'Test Artist', albumArtist: 'Test Artist', album: 'Test Album', year: 2020,
  genre: 'Pop', trackNumber: 3, discNumber: 1, isrc: 'GBAYE0601498', lyricsPlain: 'la la\nla la',
  enrichStatus: 1, youtubeId: 'dQw4w9WgXcQ', curiosities: 'Recorded in a test studio.',
  credits: [TrackCredit('Test Producer', 'producer', 'deezer')],
  details: const TrackDetails(bpm: 120.0, label: 'Test Label', digitalReleaseDate: '2020-01-02', recordType: 'album', rank: 5, albumFans: 10, explicit: false),
);

ShareEntry _file(int id, String title, String artist, String album, {TrackMeta? meta, bool cover = false}) => ShareEntry(
    id: id, path: '/test/music/$id.mp3', title: title, artist: artist, album: album, sizeBytes: 1000 * id,
    durationMs: 180000, ext: 'mp3', meta: meta, coverPath: cover ? '/test/cover/$id.jpg' : null);

ShareEntry _stream(int id, String key, String title, {bool shadow = false}) => ShareEntry(
    id: id, path: '', title: title, artist: 'Stream Artist', album: 'Stream Album', sizeBytes: 0,
    durationMs: 200000, ext: '', streamKey: key, shadow: shadow);

String _payload(OutgoingOffer o, {int? tls}) {
  final svc = OfferService(deviceId: 'dev-test-a', deviceName: 'Test Phone');
  return jsonEncode(svc.offerPayload(o, 4567, tlsPort: tls));
}

Future<void> lan() async {
  final entries = [_file(1, 'Blue Hour', 'Test Artist', 'Test Album', meta: _meta, cover: true), _file(2, 'Second Song', 'Test Artist', 'Test Album')];
  final h = buildShareHandler(
      entries: entries, guard: LanGuard(pin: '123456'), deviceName: 'Test Phone', clientIp: (_) => '192.168.1.50');
  Future<String> get(String path, {String? pin}) async =>
      (await h(Request('GET', Uri.parse('http://x/$path'), headers: {'x-pin': ?pin}))).readAsString();
  w('lan/hello.json', await get('hello'));
  w('lan/manifest.json', await get('manifest', pin: '123456'));
  w('lan/link_manual.txt', 'http://192.168.1.20:4567/?pin=123456');

  OutgoingOffer off(String id, List<ShareEntry> e, [OfferPlaylist? pl]) => OutgoingOffer(
      offerId: id, toId: 'dev-test-b', toName: 'Test Tablet', token: '0123456789abcdef0123456789abcdef',
      entries: {for (final x in e) x.id: x}, playlist: pl);
  w('lan/offer_track.json', _payload(off('offer0000000000000000000000000001', [entries[0]]), tls: 4568));
  w('lan/offer_album.json', _payload(off('offer0000000000000000000000000002', entries)));
  final mixed = [
    entries[0],
    _stream(10, 'youtube:dQw4w9WgXcQ', 'Saved Stream'),
    _stream(11, 'youtube:9bZkp7q19f0', 'Shadow Stream', shadow: true),
    entries[1],
  ];
  final pl = OfferPlaylist(key: 'plkey-0001', name: 'Test Playlist', part: 1, parts: 2, order: [
    (item: 1, stream: null), (stream: 'youtube:dQw4w9WgXcQ', item: null),
    (stream: 'youtube:9bZkp7q19f0', item: null), (item: 2, stream: null),
  ], shadow: [
    StreamOffer(key: 'youtube:9bZkp7q19f0', title: 'Shadow Stream', artist: 'Stream Artist', album: 'Stream Album', durationMs: 200000, shadow: true)
  ]);
  w('lan/offer_playlist_part1.json', _payload(off('offer0000000000000000000000000003', mixed, pl), tls: 4568));
}

const _ref1 = TrackRef(folder: '/test/music', relPath: 'Artist/Album/01 One.mp3', title: 'One', artist: 'Test Artist', durationMs: 201000, sha256: sha);
const _ref2 = TrackRef(folder: '/test/other/two.flac', title: 'Two (outside every folder)', durationMs: 0);
const _ref3 = TrackRef(streamKey: 'youtube:dQw4w9WgXcQ', title: 'Saved Stream', artist: 'Stream Artist', durationMs: 200000);

void sync() {
  w('sync/trackrefs.json', [for (final r in [_ref1, _ref2, _ref3]) r.toJson()]);
  w('sync/playlists.json', {
    'playlists': [
      RemotePlaylist(uuid: uuid1, name: 'Test Playlist', createdAt: 1700000000000, updatedAt: 1700000100000, items: [_ref1, _ref3]).toJson(),
      RemotePlaylist(uuid: uuid2, name: 'Empty one', createdAt: 1700000000000, updatedAt: 1700000000000).toJson(),
    ]
  });
  w('sync/collections.json', {
    'favorites': [const FavoriteCollectionData(kind: 'album', key: 'test artist|test album', addedAt: 1700000000000).toJson(), const FavoriteCollectionData(kind: 'playlist', key: uuid1).toJson()],
    'streams': [
      const StreamEntry(key: 'youtube:dQw4w9WgXcQ', title: 'Saved Stream', artist: 'Stream Artist', album: 'Stream Album', durationMs: 200000, saved: true, addedAt: 1700000000000, favorite: true, favoritedAt: 1700000050000).toJson(),
    ],
    'tombstones': [const TombstoneData(kind: 'playlist', key: uuid2, deletedAt: 1700000200000).toJson()],
    'settings': syncedSettings(const AppSettings(theme: 'oled', shufflePlus: true, shufflePlusEvery: 6)),
    'plays': [const PlayEntry(ref: _ref1, playedAt: 1700000300000, msPlayed: 200000, context: 1, contextName: 'Test Playlist').toJson()],
    'tags': [const TagEntry(name: 'Gym', color: 3).toJson(), const TagEntry(name: 'Calm').toJson()],
    'tagged': [const TaggedTrack(ref: _ref1, tags: ['Gym', 'Calm']).toJson()],
  });
  w('sync/inventory.json', {'v': 1, 'at': 1700000400000, 'tracks': [_ref1.toJson(), _ref2.toJson()]});
  w('sync/texts.json', {'texts': [const TextEntry(ref: _ref1, plain: 'la la', synced: '[00:01.00]la la', curiosities: 'Test curiosity').toJson()], 'next': 7});
  w('sync/want_request.json', {'refs': [_ref1.toJson(), _ref3.toJson()], 'port': 4567, 'tlsPort': 4568});
  w('sync/want_response.json', {'offered': 2});
}

void cont() {
  final now = DateTime.fromMillisecondsSinceEpoch(1700000000000, isUtc: true);
  ContinueSnapshot snap({ContinueLanInfo? lan}) => ContinueSnapshot(
      tracks: [_ref1, _ref2, _ref3], index: 1, positionMs: 65000, readAtMs: now.millisecondsSinceEpoch - 2500,
      playing: true, userAhead: 1, shuffle: true, repeat: PlayRepeat.all, contextKind: 2, contextName: 'Test Playlist',
      volume: 0.75, lan: lan);
  final lan = ContinueLanInfo(port: 4567, lease: '0123456789abcdef', secret: '0123456789abcdef0123456789abcdef0123456789abcdef');
  w('continue/state_no_lan.json', {'snapshot': snap().toJson(now: now)});
  w('continue/state_lan.json', {'snapshot': snap(lan: lan).toJson(now: now)});
  w('continue/state_none.json', {'snapshot': null});
  w('continue/take_request.json', {'snapshot': snap(lan: lan).toJson(now: now)});
  w('continue/now.json', {'now': const ContinueNow(playing: true, title: 'Two', artist: 'Test Artist', key: 'two|test artist').toJson()});
  w('continue/ok.json', {'ok': true});
}

void settings() {
  const s = AppSettings(
      theme: 'chiaro', accent: 'verde', fontScale: 1.15, compactMode: true, language: 'de', playbackSpeed: 1.25,
      crossfadeSeconds: 8, shufflePlus: true, shufflePlusEvery: 6, librarySortAscending: true);
  w('sync/settings_1_9_0.json', syncedSettings(s));
}

Future<void> move() async {
  final m = MoveManifest(schemaVersion: 28, appVersion: '1.9.0', flavor: 'full', playlists: 3, folders: ['/test/music', '/test/podcasts'], files: [
    const MoveFile(n: 0, folder: 0, relPath: 'Artist/Album/01 One.mp3', size: 4000000, sha256: sha),
    const MoveFile(n: 1, folder: 0, relPath: 'Single.flac', size: 25000000),
    const MoveFile(n: 2, folder: 1, relPath: 'show/ep1.mp3', size: 30000000, podcast: true),
  ]);
  w('move/manifest.json', m.toJson());
  w('move/start_response.json', {'token': List.filled(48, 'ab').join().substring(0, 48), 'schemaVersion': 28, 'appVersion': '1.9.0', 'flavor': 'full'});
  final dir = Directory.systemTemp.createTempSync('gen181');
  final j = MoveJournal(File('${dir.path}/journal.json'))..peerId = 'dev-test-a'..peerName = 'Test Phone'..phase = 'copied';
  j.entries[MoveJournal.keyOf(m, m.files[0])] = const MoveJournalEntry(done: true, size: 4000000, sha256: sha, dest: '/new/music/Artist/Album/01 One.mp3');
  j.entries[MoveJournal.keyOf(m, m.files[1])] = const MoveJournalEntry(done: true, size: 25000000, sha256: sha, dest: '/new/music/Single (1).flac', note: 'renamedExists');
  j.entries[MoveJournal.keyOf(m, m.files[2])] = const MoveJournalEntry(done: false, size: 30000000, reason: 'noSpace');
  await j.save();
  File('$out/move/journal.json').writeAsBytesSync(File('${dir.path}/journal.json').readAsBytesSync());
  dir.deleteSync(recursive: true);
}

Future<void> tls() async {
  final pair = CryptoUtils.generateEcKeyPair();
  final priv = pair.privateKey as ECPrivateKey, pub = pair.publicKey as ECPublicKey;
  final csr = X509Utils.generateEccCsrPem({'CN': 'FreeKmusic', 'O': 'FreeKmusic'}, priv, pub);
  final cert = X509Utils.generateSelfSignedCertificate(priv, csr, 365 * 20, sans: ['localhost']);
  final dir = Directory.systemTemp.createTempSync('gen181id');
  final folder = Directory('${dir.path}/identity')..createSync();
  File('${folder.path}/cert.pem').writeAsStringSync(cert);
  File('${folder.path}/key.pem').writeAsStringSync(CryptoUtils.encodeEcPrivateKeyToPem(priv));
  final id = await DeviceIdentity.loadOrCreate(dir);
  if (id.regenerated) throw StateError('pair not accepted');
  w('tls/cert.pem', id.certPem);
  w('tls/key.pem', id.keyPem);
  w('tls/fingerprint.txt', id.fingerprint);
  const ts = 1700000000000;
  final body = utf8.encode('{"offerId":"offer0000000000000000000000000001"}');
  final headers = signRequest(id, 'POST', '/offer/', body, now: DateTime.fromMillisecondsSinceEpoch(ts));
  w('tls/signed_request.json', {'method': 'POST', 'path': '/offer/', 'body': utf8.decode(body), 'now': ts, 'headers': headers});
  dir.deleteSync(recursive: true);
}
