import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/app_log.dart';
import '../../../data/db/app_database.dart' show Track;
import '../../../l10n/l10n_ext.dart';
import '../../../providers/curiosity_provider.dart';
import '../../../providers/settings_providers.dart';
import '../../../providers/translation_providers.dart';
import '../../../services/lyrics/lyrics_translator.dart';
import '../../theme/tokens.dart';
import '../../widgets/show_msg.dart';
import '../lyrics/lyrics_translate_flow.dart';

/// Buttons of the card and of the panel: 48x48 even with the desktop's compact density.
const curiosityButtonStyle = ButtonStyle(
  minimumSize: WidgetStatePropertyAll(Size.square(CcDims.gap48)),
  visualDensity: VisualDensity.standard,
  tapTargetSize: MaterialTapTargetSize.padded,
);

/// The search; null when it threw (logged), with the provider out of «loading».
Future<CuriosityOutcome?> fetchCuriosity(BuildContext context, WidgetRef ref, Track t) async {
  try {
    return await ref.read(curiosityProvider(t.id).notifier).fetch(t);
  } on Object catch (e, st) {
    AppLog.e('curiosity search failed', e, st);
    return null;
  }
}

/// `it` for `https://it.wikipedia.org/wiki/…`; null when it cannot be told.
String? wikiLangOf(String? url) {
  final host = url == null ? null : Uri.tryParse(url.trim())?.host;
  final m = host == null
      ? null
      : RegExp(r'^([a-z-]+)\.wikipedia\.org$').firstMatch(host);
  return m?.group(1);
}

/// One block of trivia: a heading, the text (a few lines, all of it on a tap or
/// on «Mostra tutto») and where it comes from. When it is in another language
/// than the app's and the phone can translate, «Traduci» shows it translated.
class CuriosityText extends ConsumerStatefulWidget {
  const CuriosityText({
    super.key,
    required this.heading,
    required this.text,
    this.url,
    this.lang,
  });

  final Widget heading;
  final String text;
  final String? url;

  /// Language of [text] (Wikipedia's code), if known.
  final String? lang;

  @override
  ConsumerState<CuriosityText> createState() => _CuriosityTextState();
}

class _CuriosityTextState extends ConsumerState<CuriosityText> {
  static const _collapsedLines = 5;
  bool _open = false;
  bool _busy = false;
  String? _translated;

  @override
  void didUpdateWidget(CuriosityText old) {
    super.didUpdateWidget(old);
    if (old.text != widget.text) {
      _translated = null; // a new search brought other text
    }
  }

  Future<void> _translate(String from, String to) async {
    final translator = ref.read(lyricsTranslatorProvider);
    if (translator == null) return;
    final l = context.l10n;
    final source = widget.text;
    setState(() => _busy = true);
    var ok = false;
    try {
      if (!await ensureTranslationModels(context, translator, [from, to])) {
        if (mounted) setState(() => _busy = false);
        return;
      }
      // Paragraphs one by one: the model keeps the sense of each.
      final parts = source.split('\n');
      final out = await translateKeepingLayout(
        translator,
        parts,
        from: from,
        to: to,
      );
      // A new search may have replaced the text meanwhile.
      if (mounted && widget.text == source) setState(() => _translated = out.join('\n'));
      ok = true;
    } on Object catch (e, st) {
      AppLog.e('curiosity translation failed', e, st);
    }
    if (!mounted) return;
    setState(() => _busy = false);
    if (!ok) {
      showMsg(context, l.translateFailed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cc = context.cc;
    final theme = Theme.of(context).textTheme;
    final style = theme.bodyLarge;
    final appLang = ref.watch(settingsProvider.select((s) => s.language));
    final from = widget.lang;
    final canTranslate =
        ref.watch(lyricsTranslatorProvider) != null &&
        from != null &&
        from != appLang &&
        translationLanguages.containsKey(from) &&
        translationLanguages.containsKey(appLang);
    final shown = _translated ?? widget.text;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        widget.heading,
        const SizedBox(height: CcDims.gap4),
        LayoutBuilder(
          builder: (context, box) {
            // Is the text longer than the collapsed height? Then it can grow.
            final painter = TextPainter(
              text: TextSpan(text: shown, style: style),
              maxLines: _collapsedLines,
              textDirection: Directionality.of(context),
              textScaler: MediaQuery.textScalerOf(context),
            )..layout(maxWidth: box.maxWidth);
            final longer = painter.didExceedMaxLines;
            painter.dispose();
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                InkWell(
                  onTap: longer ? () => setState(() => _open = !_open) : null,
                  child: AnimatedSize(
                    duration: ccDuration(context, CcMotion.enter),
                    alignment: Alignment.topCenter,
                    child: Text(
                      shown,
                      maxLines: _open ? null : _collapsedLines,
                      overflow: _open
                          ? TextOverflow.visible
                          : TextOverflow.ellipsis,
                      style: style,
                    ),
                  ),
                ),
                Wrap(
                  children: [
                    if (longer)
                      TextButton(
                        style: curiosityButtonStyle,
                        onPressed: () => setState(() => _open = !_open),
                        child: Text(_open ? l.showLess : l.showMore),
                      ),
                    if (canTranslate)
                      _busy
                          ? const Padding(
                              padding: EdgeInsets.all(CcDims.gap12),
                              child: SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              ),
                            )
                          : TextButton.icon(
                              key: const ValueKey('curiosity-translate'),
                              style: curiosityButtonStyle,
                              onPressed: _translated == null
                                  ? () => _translate(from, appLang)
                                  : () => setState(() => _translated = null),
                              icon: Icon(
                                _translated == null
                                    ? Icons.translate_rounded
                                    : Icons.undo_rounded,
                                size: 18,
                              ),
                              label: Text(
                                _translated == null
                                    ? l.translateLyrics
                                    : l.translateRemove,
                              ),
                            ),
                  ],
                ),
              ],
            );
          },
        ),
        // The button is capped so that at large text its label wraps instead of overflowing.
        LayoutBuilder(
          builder: (_, box) => Row(
            children: [
              Expanded(
                child: Text(switch (Uri.tryParse(widget.url ?? '')?.host) {
                  final h? when h.endsWith('discogs.com') =>
                    l.curiositySourceDiscogs,
                  final h? when h.endsWith('youtube.com') => l.sourceYoutubeMusic,
                  _ => l.sourceWikipedia,
                }, style: theme.labelSmall?.copyWith(color: cc.textMuted)),
              ),
              if (widget.url != null)
                ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: box.maxWidth * 2 / 3),
                  child: TextButton(
                    style: curiosityButtonStyle,
                    onPressed: () async {
                      await Clipboard.setData(ClipboardData(text: widget.url!));
                      if (!context.mounted) return;
                      showMsg(context, l.copied);
                    },
                    child: Text(l.copyLink),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
