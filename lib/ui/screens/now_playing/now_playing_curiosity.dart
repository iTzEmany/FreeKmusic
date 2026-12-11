part of 'now_playing_cards.dart';


/// One block of trivia: a heading, the text (a few lines, all of it on a tap or
/// on «Mostra tutto») and where it comes from. When it is in another language
/// than the app's and the phone can translate, «Traduci» shows it translated.
class _CuriosityText extends ConsumerStatefulWidget {
  const _CuriosityText({
    required this.heading,
    required this.text,
    this.url,
    this.lang,
  });

  final String heading, text;
  final String? url;

  /// Language of [text] (Wikipedia's code), if known.
  final String? lang;

  @override
  ConsumerState<_CuriosityText> createState() => _CuriosityTextState();
}

class _CuriosityTextState extends ConsumerState<_CuriosityText> {
  static const _collapsedLines = 5;
  bool _open = false;
  bool _busy = false;
  String? _translated;

  @override
  void didUpdateWidget(_CuriosityText old) {
    super.didUpdateWidget(old);
    if (old.text != widget.text) {
      _translated = null; // a new search brought other text
    }
  }

  Future<void> _translate(String from, String to) async {
    final translator = ref.read(lyricsTranslatorProvider);
    if (translator == null) return;
    final l = context.l10n;
    setState(() => _busy = true);
    var ok = false;
    try {
      if (!await ensureTranslationModels(context, translator, [from, to])) {
        if (mounted) setState(() => _busy = false);
        return;
      }
      // Paragraphs one by one: the model keeps the sense of each.
      final parts = widget.text.split('\n');
      final out = await translateKeepingLayout(
        translator,
        parts,
        from: from,
        to: to,
      );
      if (mounted) setState(() => _translated = out.join('\n'));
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
        Text(
          widget.heading,
          style: theme.labelLarge?.copyWith(color: cc.accentSoft),
        ),
        const SizedBox(height: CcDims.gap4),
        LayoutBuilder(
          builder: (context, box) {
            // Is the text longer than the collapsed height? Then it can grow.
            final painter = TextPainter(
              text: TextSpan(text: shown, style: style),
              maxLines: _collapsedLines,
              textDirection: Directionality.of(context),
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
        Row(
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
              TextButton(
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: widget.url!));
                  if (!context.mounted) return;
                  showMsg(context, l.copied);
                },
                child: Text(l.copyLink),
              ),
          ],
        ),
      ],
    );
  }
}

/// The next three tracks of the queue and a shortcut to the full queue.
