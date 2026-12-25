import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/text/lrc_parser.dart';
import '../../../data/db/app_database.dart';
import '../../../l10n/l10n_ext.dart';
import '../../../providers/karaoke_providers.dart';
import '../../../providers/settings_providers.dart';
import '../../../providers/translation_providers.dart';
import '../../../services/lyrics/lyrics_shown.dart';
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
class LyricsPanel extends ConsumerWidget {
  const LyricsPanel({super.key, required this.track, this.embedded = false});

  final Track track;
  final bool embedded;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (embedded) return LyricsView(track: track);
    final l = context.l10n;
    final theme = Theme.of(context).textTheme;
    final shown = lyricsAsShown(track, ref.watch(unsyncedLyricsProvider));
    final plain = lyricsPlainText(track);
    final synced = shown.lyricsSynced != null && parseLrc(shown.lyricsSynced!).isNotEmpty;
    return PanelPage(
      title: l.lyrics,
      subtitle: plain == null ? null : (synced ? l.lyricsSynced : l.lyricsNotSynced),
      actions: [
        if (plain != null && ref.watch(lyricsTranslatorProvider) != null)
          _TranslateButton(track: shown),
        if (plain != null)
          PanelAction(
            icon: Icons.copy_rounded,
            label: l.copy,
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: plain));
              if (context.mounted) showMsg(context, l.copied);
            },
          ),
        LyricsMenuButton(track: track),
      ],
      body: Column(
        children: [
          // A short panel keeps the text only.
          if (!PanelShell.compactOf(context))
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: CcDims.margin, vertical: CcDims.gap4),
              child: Row(
                spacing: CcDims.gap12,
                children: [
                  CoverImage(coverKey: track.coverKey, size: CcDims.gap48),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          track.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.bodyLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                            fontVariations: const [FontVariation.weight(700)],
                          ),
                        ),
                        Text(
                          track.artist ?? l.unknownArtist,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.bodyMedium,
                        ),
                      ],
                    ),
                  ),
                  const _KaraokeChip(),
                ],
              ),
            ),
          Expanded(key: const ValueKey('lyrics-view'), child: LyricsView(track: track)),
        ],
      ),
    );
  }
}

/// «Karaoke» as a labelled chip on the song row; same visibility and state as [KaraokeButton].
class _KaraokeChip extends ConsumerWidget {
  const _KaraokeChip();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(karaokeButtonVisibleProvider)) return const SizedBox.shrink();
    final on = ref.watch(karaokeProvider.select((k) => k.on)) && !ref.watch(karaokeBypassProvider);
    final name = context.l10n.karaoke;
    final cc = context.cc;
    return Semantics(
      button: true,
      excludeSemantics: true,
      toggled: on,
      label: name,
      onTap: () => showKaraokeSheet(context),
      child: TextButton.icon(
        style: TextButton.styleFrom(
          backgroundColor: cc.surface2,
          foregroundColor: cc.text,
          minimumSize: const Size.square(CcDims.gap48),
          padding: const EdgeInsets.symmetric(horizontal: CcDims.gap16),
          visualDensity: VisualDensity.standard,
          tapTargetSize: MaterialTapTargetSize.padded,
        ),
        onPressed: () => showKaraokeSheet(context),
        icon: Icon(on ? Icons.mic_rounded : Icons.mic_none_rounded, size: 18, color: on ? cc.accent : cc.text),
        label: Text(name),
      ),
    );
  }
}

/// «Traduci» (Android only): opens the flow, or removes an active translation.
class _TranslateButton extends ConsumerStatefulWidget {
  const _TranslateButton({required this.track});

  final Track track;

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
    final id = widget.track.id;
    try {
      await runTranslateFlow(
        context,
        ref,
        widget.track,
        skipSaved: skipSaved,
        isCurrent: () => mounted && widget.track.id == id,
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
    if (old.track.id != widget.track.id) _closeMsg();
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
      lyricsTranslationProvider.select((t) => t?.trackId == widget.track.id),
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
