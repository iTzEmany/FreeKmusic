import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' show Rect;

import 'package:drift/drift.dart' show Value;
import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../l10n/l10n_for.dart';
import '../core/app_log.dart';
import '../data/repositories/track_kinds.dart' show kStreamKind;
import '../data/db/app_database.dart' show Track;
import '../data/sync/track_meta.dart' show TrackMeta;
import '../data/db/chunked.dart' show inChunks;
import 'database_providers.dart' show databaseProvider;
import 'online_providers.dart' show creditsRepositoryProvider;
import '../services/share/external_share.dart';
import '../services/share/external_share_text.dart';
import '../services/share/share_png.dart';
import '../core/share/share_fragment.dart';
import '../services/share/share_m3u8.dart';
import 'external_share_provider.dart';
import '../l10n/app_localizations.dart';
import 'settings_providers.dart';
import 'youtube_providers.dart' show downloadIndexProvider;

/// Makes the share card PNG of a track, album or playlist; throws when it cannot (the caller shares text then).
/// Defined here, drawn in lib/ui (see [shareCardPainterProvider]).
typedef ShareCardPainter = Future<Uint8List> Function(SharedKind kind, String title, String? subtitle, List<Track> tracks);

/// The share card drawer: null (no card, text only) until the app composes it with the ui one.
final shareCardPainterProvider = Provider<ShareCardPainter?>((ref) => null);

/// The texts of the share in the app's language.
AppLocalizations shareL10n(Ref ref) => l10nFor(ref.read(settingsProvider).language);

/// «Condividi» (D-677): the system share sheet with readable text and links, or an m3u8 above the limit (D-702).
class ExternalShareActions {
  ExternalShareActions(this._share, this._tempDir, {bool? canShareFiles, this.cardPainter, this.downloadedId, this.metaLoader, this.untitled, this.noQrNote})
    : _canShareFiles = canShareFiles ?? !Platform.isLinux;

  /// Draws the share card (D-712); null, or a failure, shares the text instead.
  final ShareCardPainter? cardPainter;

  /// The name of a share with no title, in the app's language (the caption); null: the fragment's own.
  final String Function()? untitled;

  /// Why the card has no QR, for the caption (null: no line).
  final String Function()? noQrNote;

  /// The video id a file was downloaded from (the download index): for files saved before the id was kept on the row.
  final Future<String?> Function(String path)? downloadedId;

  /// The metadata of the rows for the file's `#FK-META` lines; null: a file without them.
  final Future<Map<int, TrackMeta>> Function(List<Track> tracks)? metaLoader;

  final ExternalShare _share;
  final Future<Directory> Function() _tempDir;

  /// Linux has no sheet (D-702): the text goes to the clipboard. Windows takes files from 10 RS5;
  /// on older ones share_plus throws and the catch below copies.
  final bool _canShareFiles;
  bool _busy = false;

  /// [origin] anchors the sheet on iPad and desktop. True when the text was copied to the clipboard
  /// instead of shared (the caller says so); false when shared, or when another share is in progress.
  Future<bool> share(SharedKind kind, String title, List<Track> rows, {String? subtitle, Rect? origin}) async {
    if (_busy) return false;
    _busy = true;
    String? text;
    try {
      final tracks = await _withIds(rows);
      if (exceedsShareLimit(tracks, kind: kind, title: title)) {
        text = shareM3u8Body(title, tracks);
        if (!_canShareFiles) return await _copy(text);
        // A folder of our own: only it is emptied before a new file is written.
        final dir = await _shareDir();
        final file = await writeShareM3u8(dir, title, tracks, metas: await _metas(tracks));
        await _share.shareFile(file.path, text: title, origin: origin);
      } else {
        text = buildShareText(kind, title, tracks, subtitle: subtitle);
        final png = _canShareFiles ? await _card(kind, title, subtitle, tracks) : null;
        if (png != null) {
          await _share.shareFile(png.path, text: buildShareCaption(kind, title, tracks, untitled: untitled?.call() ?? untitledShare, noQrNote: noQrNote?.call()), origin: origin);
        } else {
          await _share.shareText(text, subject: title, origin: origin);
        }
      }
      return false;
    } on Object catch (e, st) {
      AppLog.w('external share failed', e, st);
      return text != null && await _copy(text);
    } finally {
      _busy = false;
    }
  }

  Future<Map<int, TrackMeta>?> _metas(List<Track> tracks) async {
    try {
      return await metaLoader?.call(tracks);
    } on Object catch (e, st) {
      AppLog.w('share: metadata not added to the file', e, st);
      return null;
    }
  }

  Future<List<Track>> _withIds(List<Track> rows) async {
    final lookup = downloadedId;
    if (lookup == null) return rows;
    return [
      for (final t in rows)
        t.kind == kStreamKind || t.videoId != null ? t : t.copyWith(videoId: Value(await lookup(t.path))),
    ];
  }

  /// The card as a file in our own folder, or null (logged) when it cannot be drawn in time.
  Future<File?> _card(SharedKind kind, String title, String? subtitle, List<Track> tracks) async {
    try {
      final png = await cardPainter?.call(kind, title, subtitle, tracks);
      return png == null ? null : await writeSharePng(await _shareDir(), title, png);
    } on Object catch (e, st) {
      AppLog.w('share card failed, sharing text', e, st);
      return null;
    }
  }

  Future<Directory> _shareDir() async => Directory(p.join((await _tempDir()).path, 'freekmusic_share'));

  Future<bool> _copy(String text) async {
    try {
      await Clipboard.setData(ClipboardData(text: text));
      return true;
    } on Object catch (e, st) {
      AppLog.w('share: text not copied', e, st);
      return false;
    }
  }
}

final externalShareActionsProvider = Provider<ExternalShareActions>(
  (ref) => ExternalShareActions(
    ref.watch(externalShareProvider),
    getTemporaryDirectory,
    cardPainter: ref.watch(shareCardPainterProvider),
    untitled: () => shareL10n(ref).shareUntitled,
    noQrNote: () => shareL10n(ref).shareNoQrNote,
    metaLoader: (tracks) async {
      final portable = await ref.read(creditsRepositoryProvider).portableOfMany([for (final t in tracks) t.id]);
      // The page hands light rows (no lyrics, no trivia): the full ones come from the db by id.
      final db = ref.read(databaseProvider);
      final full = {
        for (final r in await inChunks([for (final t in tracks) t.id], (c) => (db.select(db.tracks)..where((r) => r.id.isIn(c))).get())) r.id: r,
      };
      return {
        for (final t in tracks)
          t.id: TrackMeta.fromTrack(full[t.id] ?? t, credits: portable[t.id]?.credits ?? const [], details: portable[t.id]?.details),
      };
    },
    downloadedId: (path) async => (await ref.read(downloadIndexProvider.future)).idForPath(path),
  ),
);
