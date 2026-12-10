import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderListenable;

import '../core/app_log.dart';
import '../data/db/app_database.dart' show Folder;
import '../data/repositories/folder_repository.dart';
import '../data/repositories/credits_repository.dart';
import '../data/repositories/playlist_sync_repository.dart';
import '../services/covers/cover_store.dart';
import '../services/online/ytdlp/download_index.dart';
import '../services/scanner/library_scanner.dart';
import '../services/share/lan_client.dart';
import '../services/share/offers.dart';
import '../services/share/playlist_parts.dart';
import '../services/share/received_meta.dart';
import '../services/share/received_playlist.dart';
import 'database_providers.dart';
import 'settings_providers.dart';

/// The state of one accepted offer while it is received.
class _Run {
  _Run(this.cancel);
  final CancelToken cancel;
  final saved = <String>[];
  final savedItems = <String, OfferItem>{};
  Object? failure;
  StackTrace? failureSt;
  bool playlistOk = true;
}

/// Where the files of an offer go: [base] is the library folder (id, path) — null for an offer of streams only —
/// and [out] the folder written to.
typedef _Dest = ({(Directory, Folder)? base, Directory out});

/// Receiving: the person here answers an offer, and what it holds is downloaded and saved, in named steps:
/// confirm with the sender → find the folder → download → publish (library, tags, playlist) → tell the sender.
/// Port style: the owner passes functions and values, never the notifier.
class HubOffers {
  HubOffers({
    required this.read,
    required this.lan,
    required this.covers,
    required this.scanner,
    required this.credits,
    required this.downloadIndex,
    required this.downloadFolder,
    required this.receiveDir,
    required this.publishReceived,
    required this.afterReceive,
    required this.pinOf,
    required this.parts,
    required this.notify,
    required this.failed,
  });

  final T Function<T>(ProviderListenable<T>) read;

  /// The LAN client, read at each call (it gets its identity when the hub starts).
  final LanClient Function() lan;

  /// The providers and functions of the library side, passed as values: this file stays out of the import cycle.
  final ProviderListenable<CoverStore> covers;
  final ProviderListenable<LibraryScanner> scanner;
  final ProviderListenable<CreditsRepository> credits;
  final ProviderListenable<Future<DownloadIndex>> downloadIndex;
  final Future<(Directory, Folder)?> Function(FolderRepository repo, {required String location}) downloadFolder;

  /// Where received files are written under the library folder at the given path.
  final Future<Directory> Function(String publicBase) receiveDir;

  /// Publishes a received file (a no-op below Android 11); a refused publish drops the work copy.
  final Future<String> Function(String path) publishReceived;

  /// A received song is ready: enrich it.
  final void Function(int trackId) afterReceive;

  /// The fingerprint saved for a paired device, null if the id is not paired.
  final String? Function(String id) pinOf;

  final PlaylistParts parts;

  /// The offers changed: the hub publishes its state.
  final void Function() notify;

  /// An error the person should see.
  final void Function(LanError e) failed;

  /// The offers being downloaded, by id.
  final cancels = <String, CancelToken>{};

  Future<void> decline(IncomingOffer o) async {
    o.status = OfferStatus.declined;
    parts.firstDone(o, ok: false);
    notify();
    try {
      await lan().offerAction(o.fromHost, o.fromPort, o.offerId, 'decline', o.token,
          tlsPort: o.fromTlsPort, pin: pinOf(o.fromId));
    } on LanException catch (e) {
      AppLog.w('decline not delivered: $e');
    }
  }

  Future<void> accept(IncomingOffer o) async {
    if (o.status != OfferStatus.pending) return;
    final client = lan();
    if (!await _confirm(o, client)) return;
    o.status = OfferStatus.accepted;
    parts.answered(o);
    notify();
    final run = _Run(cancels[o.offerId] = CancelToken());
    var reached = false;
    var doneSent = false;
    try {
      final dest = await _destination(o);
      await _download(o, client, run, dest);
      await _publish(o, client, run, dest);
      // A failed offer reports after what arrived was saved.
      if (run.failure != null) Error.throwWithStackTrace(run.failure!, run.failureSt!);
      reached = !run.cancel.isCancelled;
      o.status = o.received == o.items.length && run.playlistOk ? OfferStatus.done : OfferStatus.failed;
      doneSent = true;
      await _sendDone(o, client);
    } on LanException catch (e) {
      AppLog.w('offer download failed: $e');
      o.status = OfferStatus.failed;
      failed(e.error);
    } on Object catch (e, st) {
      // A disk or publish error must not leave the offer «accepted» forever.
      AppLog.w('offer download failed: $e', e, st);
      o.status = OfferStatus.failed;
      failed(LanError.failed);
      if (!doneSent) await _sendDone(o, client);
    } finally {
      cancels.remove(o.offerId);
      parts.firstDone(o, ok: reached);
      notify();
    }
  }

  /// Tells the sender «accept»; false (the offer is failed) when it could not be reached.
  Future<bool> _confirm(IncomingOffer o, LanClient client) async {
    try {
      await client.offerAction(o.fromHost, o.fromPort, o.offerId, 'accept', o.token,
          tlsPort: o.fromTlsPort, pin: pinOf(o.fromId));
      return true;
    } on LanException catch (e) {
      AppLog.w('offer accept failed: $e');
      o.status = OfferStatus.failed;
      failed(e.error);
      notify();
      parts.firstDone(o, ok: false);
      return false;
    }
  }

  /// The folders: only files need one (an offer of streams alone saves rows). Android 11+: scoped storage refuses
  /// files straight in Music, so they are received in the work folder and published. Names are reserved by the
  /// client with a `.part` file per item.
  Future<_Dest> _destination(IncomingOffer o) async {
    final base = o.items.isEmpty
        ? null
        : await downloadFolder(
            read(folderRepositoryProvider),
            location: read(settingsProvider).downloadLocation,
          );
    if (base == null && o.items.isNotEmpty) {
      AppLog.w('offer: no destination folder');
      throw const LanException(LanError.failed);
    }
    final out = base == null ? Directory('') : await receiveDir(base.$1.path); // streams only: no folder (an empty path = the cwd)
    return (base: base, out: out);
  }

  /// Downloads the files one by one; a failure is kept in [run] so that what already arrived is still saved.
  Future<void> _download(IncomingOffer o, LanClient client, _Run run, _Dest dest) async {
    try {
      for (final item in o.items) {
        if (run.cancel.isCancelled) break;
        await for (final e in client.downloadOfferItem(
          o.fromHost,
          o.fromPort,
          o.offerId,
          o.token,
          item,
          dest.out,
          cancel: run.cancel,
        )) {
          if (e.path != null) {
            final path = await publishReceived(e.path!);
            run.saved.add(path);
            run.savedItems[path] = item;
          } else if (e.fraction - o.fileProgress >= 0.02) {
            o.fileProgress = e.fraction; // throttled: each notify republishes the hub state
            notify();
          }
        }
        o.fileProgress = 0;
        o.received++;
        notify();
      }
    } on Object catch (e, st) {
      // Files already published still get their row and tags; the offer fails after that.
      run.failure = e;
      run.failureSt = st;
      o.fileProgress = 0;
    }
  }

  /// Rows, tags and cover of the saved files, the received streams, and the playlist.
  Future<void> _publish(IncomingOffer o, LanClient client, _Run run, _Dest dest) async {
    if (run.saved.isNotEmpty && dest.base != null) {
      await read(scanner).scanFiles(dest.base!.$2, run.saved).drain<void>();
      for (final entry in run.savedItems.entries) {
        final item = entry.value;
        await applyReceivedPackage(
          read(trackRepositoryProvider),
          read(trackWriteRepositoryProvider),
          read(coverRowsRepositoryProvider),
          read(covers),
          entry.key,
          item.meta,
          credits: read(credits),
          fetchCover: item.hasCover
              ? () => client.downloadOfferCover(o.fromHost, o.fromPort, o.offerId, o.token, item.id)
              : null,
        );
        final row = await read(trackRepositoryProvider).byPath(entry.key);
        if (row != null) afterReceive(row.id);
      }
    }
    final pl = o.playlist;
    // Shadow rows live only in the playlist (D-761): they are not saved to the library.
    final saveable = [for (final s in o.streams) if (!s.shadow) s];
    if (saveable.isNotEmpty && !run.cancel.isCancelled) {
      final index = await read(downloadIndex);
      await saveReceivedStreams(
        read(streamRowRepositoryProvider),
        saveable,
        hasFile: (r) => index.contains(r.id, source: r.source),
        credits: read(credits),
      );
    }
    // A failed offer writes no playlist: it would be missing songs.
    if (pl != null && !run.cancel.isCancelled && run.failure == null) {
      try {
        final id = await writeReceivedPlaylist(
          playlist: pl,
          items: o.items,
          streams: o.streams,
          pathOfItem: {for (final e in run.savedItems.entries) e.value.id: e.key},
          tracks: read(trackRepositoryProvider),
          streamRows: read(streamRowRepositoryProvider),
          playlists: read(playlistRepositoryProvider),
          resolver: await PlaylistSyncRepository(read(databaseProvider)).resolver(),
          credits: read(credits),
          appendTo: parts.playlistFor(o),
        );
        if (id != null) parts.wrote(o, id);
      } on Object catch (e, st) {
        AppLog.w('received playlist not written', e, st);
        run.playlistOk = false; // songs arrived, playlist did not: not «done»
        failed(LanError.failed);
      }
    }
  }

  /// «done» to the sender, also when a file failed mid-way (D-848) except on a [LanException] (that path sends none);
  /// informational only.
  Future<void> _sendDone(IncomingOffer o, LanClient client) async {
    try {
      await client.offerAction(o.fromHost, o.fromPort, o.offerId, 'done', o.token,
          tlsPort: o.fromTlsPort, pin: pinOf(o.fromId));
    } on LanException {
      // Informational only.
    }
  }
}
