import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/db/app_database.dart';
import '../../../l10n/l10n_ext.dart';
import '../../../providers/player_streams.dart' show currentShadowRowProvider, liveCurrentTrackProvider;
import '../../../providers/settings_providers.dart';
import '../../../providers/translation_providers.dart';
import '../../../services/lyrics/lyrics_shown.dart';
import '../../theme/tokens.dart';
import '../../widgets/cover_backdrop.dart';
import '../../widgets/cover_image.dart';
import '../../widgets/empty_state.dart';
import 'lyrics_menu.dart';
import 'lyrics_translate_flow.dart';
import 'lyrics_view.dart';
import '../../widgets/show_msg.dart';
import '../../widgets/cc_app_bar.dart';

/// Lyrics page: tinted backdrop, cover + title in the header, copy action.
/// [embedded] (desktop side panel) drops the app bar and the backdrop.
class LyricsScreen extends ConsumerWidget {
  const LyricsScreen({super.key, this.embedded = false});

  final bool embedded;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    // A streamed track reads and saves on its shadow row (real id).
    final track =
        ref.watch(currentShadowRowProvider) ??
        ref.watch(liveCurrentTrackProvider).value;
    if (track == null) {
      return Scaffold(
        backgroundColor: embedded ? Colors.transparent : null,
        appBar: embedded ? null : CcAppBar(title: l.lyrics),
        body: EmptyState(icon: Icons.lyrics_rounded, message: l.nothingPlaying),
      );
    }
    if (embedded) {
      return Scaffold(
        backgroundColor: Colors.transparent,
        body: LyricsView(track: track),
      );
    }
    final plain = lyricsPlainText(track);
    final theme = Theme.of(context).textTheme;
    return Scaffold(
      appBar: CcAppBar(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        titleSpacing: 0,
        titleWidget: Row(
          children: [
            CoverImage(coverKey: track.coverKey, size: 40),
            const SizedBox(width: CcDims.gap12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    track.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.bodyLarge,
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
          ],
        ),
        actions: [
          if (plain != null && ref.watch(lyricsTranslatorProvider) != null)
            _TranslateButton(
              track: lyricsAsShown(track, ref.watch(unsyncedLyricsProvider)),
            ),
          if (plain != null)
            IconButton(
              tooltip: l.copy,
              icon: const Icon(Icons.copy_rounded),
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: plain));
                if (context.mounted) showMsg(context, l.copied);
              },
            ),
          LyricsMenuButton(track: track),
        ],
      ),
      extendBodyBehindAppBar: false,
      body: CoverBackdrop(
        coverKey: track.coverKey,
        child: LyricsView(track: track),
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
    return IconButton(
      tooltip: active ? l.translateRemove : l.translateLyrics,
      icon: Icon(
        active ? Icons.translate_rounded : Icons.g_translate_rounded,
        color: active ? context.cc.accent : null,
      ),
      onPressed: () => active
          ? ref.read(lyricsTranslationProvider.notifier).clear()
          : _run(),
    );
  }
}
