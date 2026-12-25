import 'dart:async';

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/text/lrc_parser.dart';
import '../../../data/db/app_database.dart';
import '../../../data/sync/track_meta.dart';
import '../../../l10n/l10n_ext.dart';
import '../../../providers/settings_providers.dart';
import '../../../providers/translation_providers.dart';
import '../../../services/lyrics/lyrics_shown.dart';
import '../../../services/lyrics/script_detect.dart' show hasCjk;
import '../../theme/tokens.dart';
import '../../widgets/cover_image.dart';
import '../../widgets/karaoke_sheet.dart';
import '../../widgets/panel_shell.dart';
import '../../widgets/show_msg.dart';
import 'lyrics_menu.dart';
import 'lyrics_translate_flow.dart';
import 'lyrics_view.dart';

/// The «Testo» panel of [track] (a streamed one is its shadow row): header,
/// actions, cover line and [LyricsView].
/// [embedded] (desktop side panel, which has its own header) is the body only.
/// [LyricsPanel.shared] is somebody else's text (a Jam item): copy is the one action.
class LyricsPanel extends ConsumerWidget {
  const LyricsPanel({super.key, required this._track, this.embedded = false})
    : meta = null,
      cover = null,
      position = null,
      onSeek = null,
      translation = null,
      durationMs = 0,
      title = null,
      artist = null;

  const LyricsPanel.shared({
    super.key,
    required TrackMeta this.meta,
    required Widget this.cover,
    required ValueListenable<Duration> this.position,
    this.onSeek,
    this.title,
    this.artist,
    this.translation,
    this.durationMs = 0,
  }) : _track = null,
       embedded = false;

  final Track? _track;

  /// The library row; only a local panel has one.
  Track get track => _track!;

  final bool embedded;
  final TrackMeta? meta;

  /// The shared item's art, [CcDims.gap48] wide.
  final Widget? cover;
  final ValueListenable<Duration>? position;
  final ValueChanged<Duration>? onSeek;

  /// Where the shared text's translation is kept; null: no translation, no transliteration.
  final TranslationTarget? translation;

  /// The shared item's length, for the transliteration search.
  final int durationMs;

  /// Shown when the shared meta has none.
  final String? title, artist;

  Widget _copy(BuildContext context, String text) => PanelAction(
    icon: Icons.copy_rounded,
    label: context.l10n.copy,
    onPressed: () async {
      await Clipboard.setData(ClipboardData(text: text));
      if (context.mounted) showMsg(context, context.l10n.copied);
    },
  );

  static bool _isSynced(String? synced) => synced != null && parseLrc(synced).isNotEmpty;

  /// The cover line (not on a short panel, which keeps the text only) over [view].
  Widget _body(BuildContext context, {required Widget cover, required String title, String? artist, Widget? trailing, required Widget view}) {
    final theme = Theme.of(context).textTheme;
    return Column(
      children: [
        if (!PanelShell.compactOf(context))
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: CcDims.margin, vertical: CcDims.gap4),
            child: Row(
              spacing: CcDims.gap12,
              children: [
                cover,
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.bodyLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                          fontVariations: const [FontVariation.weight(700)],
                        ),
                      ),
                      Text(
                        artist ?? context.l10n.unknownArtist,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.bodyMedium,
                      ),
                    ],
                  ),
                ),
                ?trailing,
              ],
            ),
          ),
        Expanded(key: const ValueKey('lyrics-view'), child: view),
      ],
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final meta = this.meta;
    if (meta != null) {
      final plain = plainTextOf(meta.lyricsPlain, meta.lyricsSynced);
      return PanelPage(
        title: l.lyrics,
        subtitle: plain == null ? null : (_isSynced(meta.lyricsSynced) ? l.lyricsSynced : l.lyricsNotSynced),
        actions: [
          if (plain != null && translation != null) ...[
            if (ref.watch(lyricsTranslatorProvider) != null)
              _TranslateButton(target: translation!, synced: meta.lyricsSynced, plain: meta.lyricsPlain),
            if (hasCjk(plain)) _romanizeButton(context, ref),
          ],
          if (plain != null) _copy(context, plain),
        ],
        body: _body(
          context,
          cover: cover!,
          title: meta.title ?? title ?? '',
          artist: meta.artist ?? artist,
          view: LyricsView.shared(
            meta: meta,
            position: position!,
            onSeek: onSeek,
            translation: translation,
            // Our own row has its transliteration already (the typed one too).
            romanizeAs: translation == null || translation!.cacheId != null
                ? null
                : (
                    title: meta.title ?? title ?? '',
                    artist: meta.artist ?? artist ?? '',
                    durationSec: durationMs > 0 ? (durationMs / 1000).round() : null,
                    plain: meta.lyricsPlain,
                    synced: meta.lyricsSynced,
                  ),
          ),
        ),
      );
    }
    final track = this.track;
    if (embedded) return LyricsView(track: track);
    final shown = lyricsAsShown(track, ref.watch(unsyncedLyricsProvider));
    final plain = lyricsPlainText(track);
    return PanelPage(
      title: l.lyrics,
      subtitle: plain == null ? null : (_isSynced(shown.lyricsSynced) ? l.lyricsSynced : l.lyricsNotSynced),
      actions: [
        if (plain != null && ref.watch(lyricsTranslatorProvider) != null)
          _TranslateButton(
            target: (id: shown.id, jam: false, cacheId: shown.id),
            synced: shown.lyricsSynced,
            plain: shown.lyricsPlain,
          ),
        if (plain != null) _copy(context, plain),
        LyricsMenuButton(track: track),
      ],
      body: _body(
        context,
        cover: CoverImage(coverKey: track.coverKey, size: CcDims.gap48),
        title: track.title,
        artist: track.artist,
        trailing: const KaraokeButton(labelled: true),
        view: LyricsView(track: track),
      ),
    );
  }
}

/// This device's transliteration switch, as in the local lyrics menu.
Widget _romanizeButton(BuildContext context, WidgetRef ref) {
  final l = context.l10n;
  final on = ref.watch(settingsProvider.select((s) => s.romanization));
  return PanelAction(
    icon: Icons.abc_rounded,
    label: l.romanization,
    semanticsLabel: '${l.romanization}, ${on ? l.lyricsSyncStateOn : l.lyricsSyncStateOff}',
    onPressed: () => ref.read(settingsProvider.notifier).update((s) => s.copyWith(romanization: !on)),
  );
}

/// «Traduci» (Android only): opens the flow, or removes an active translation.
class _TranslateButton extends ConsumerStatefulWidget {
  const _TranslateButton({required this.target, required this.synced, required this.plain});

  final TranslationTarget target;
  final String? synced, plain;

  @override
  ConsumerState<_TranslateButton> createState() => _TranslateButtonState();
}

class _TranslateButtonState extends ConsumerState<_TranslateButton> {
  bool _busy = false;
  ScaffoldFeatureController<SnackBar, SnackBarClosedReason>? _msg;
  ScaffoldMessengerState? _messenger;

  Future<void> _run({bool skipSaved = false}) async {
    if (_busy) return;
    _busy = true;
    final target = widget.target;
    try {
      await runTranslateFlow(
        context,
        ref,
        target,
        synced: widget.synced,
        plain: widget.plain,
        skipSaved: skipSaved,
        isCurrent: () => mounted && widget.target.id == target.id,
        onSavedMessage: (c) {
          _msg = c;
          _messenger = ScaffoldMessenger.maybeOf(context);
          c.closed.then((_) {
            if (identical(_msg, c)) _msg = null;
          });
        },
        again: () => _run(skipSaved: true),
      );
    } finally {
      _busy = false;
    }
  }

  /// Removes our own «saved» message, never another one. After the frame: the
  /// messenger cannot rebuild while this widget is being rebuilt or removed.
  void _closeMsg() {
    final c = _msg;
    if (c == null) return;
    scheduleMicrotask(() {
      if (!identical(_msg, c) || _messenger?.mounted != true) return; // closed, replaced or gone
      _msg = null;
      c.close();
    });
  }

  @override
  void didUpdateWidget(_TranslateButton old) {
    super.didUpdateWidget(old);
    if (old.target.id != widget.target.id) _closeMsg();
  }

  @override
  void dispose() {
    _closeMsg();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final active = ref.watch(
      lyricsTranslationProvider.select((t) => t?.trackId == widget.target.id && t?.jam == widget.target.jam),
    );
    return PanelAction(
      icon: active ? Icons.translate_rounded : Icons.g_translate_rounded,
      label: active ? l.translateRemove : l.translateLyrics,
      onPressed: () => active
          ? ref.read(lyricsTranslationProvider.notifier).clear()
          : _run(),
    );
  }
}
