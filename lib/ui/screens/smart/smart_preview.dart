import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../data/repositories/smart_playlist_repository.dart';
import '../../../l10n/app_localizations.dart';
import '../../../l10n/l10n_ext.dart';
import '../../../providers/smart_preview_providers.dart';
import '../../theme/tokens.dart';
import 'smart_filter_model.dart';
import 'smart_filter_widgets.dart';

/// What a card is called on a «Corrisponde a» chip: its field or flag, and the value if short.
String smartCardLabel(AppLocalizations l, FilterCard c) {
  final name = c.field != null
      ? filterFieldLabel(l, c.field!)
      : filterSpecLabel(l, FilterSpec.flag(c.flag!));
  final v = switch (c.kind) {
    FilterKind.text || FilterKind.device => c.text.trim(),
    FilterKind.list => c.values.join(', '),
    _ => '',
  };
  return '${c.exclude ? '− ' : ''}$name${v.isEmpty ? '' : ': $v'}';
}

/// The first 30 tracks of the rule being edited, live. With [cards] (2+ complete cards of an
/// «Almeno una» rule) each row lists the cards it satisfies.
class SmartPreview extends ConsumerStatefulWidget {
  const SmartPreview({
    super.key,
    required this.rules,
    required this.sort,
    required this.limit,
    this.cards = const [],
  });

  final String rules;
  final SmartSort sort;
  final int? limit;
  final List<FilterCard> cards;

  @override
  ConsumerState<SmartPreview> createState() => _SmartPreviewState();
}

class _SmartPreviewState extends ConsumerState<SmartPreview> {
  var _open = false;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cc = context.cc;
    final theme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ListTile(
          key: const Key('smart-preview-toggle'),
          contentPadding: EdgeInsets.zero,
          minTileHeight: 48,
          title: Text(l.smartPreviewTitle),
          trailing: Icon(_open ? Icons.expand_less_rounded : Icons.expand_more_rounded),
          onTap: () => setState(() => _open = !_open),
        ),
        if (_open)
          ref
              .watch(smartPreviewProvider((
                rules: widget.rules,
                sort: widget.sort,
                limit: widget.limit,
                cards: [for (final c in widget.cards) ?c.toExpr()?.canonical].join('\n'),
              )))
              .when(
                loading: () => Padding(
                  padding: const EdgeInsets.all(CcDims.gap16),
                  child: Center(
                    child: Semantics(
                      label: l.smartPreviewLoading,
                      child: const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2)),
                    ),
                  ),
                ),
                error: (_, _) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: CcDims.gap8),
                  child: Text(l.smartPreviewError, style: theme.bodyMedium?.copyWith(color: cc.error)),
                ),
                data: (rows) => rows.isEmpty
                    ? Padding(
                        padding: const EdgeInsets.symmetric(vertical: CcDims.gap8),
                        child: Text(l.smartPreviewEmpty, style: theme.bodyMedium),
                      )
                    : Column(
                        children: [
                          for (final r in rows)
                            _PreviewRow(
                              title: r.track.title,
                              artist: r.track.artist ?? '',
                              matches: [for (final i in r.cards) smartCardLabel(l, widget.cards[i])],
                            ),
                        ],
                      ),
              ),
      ],
    );
  }
}

class _PreviewRow extends StatelessWidget {
  const _PreviewRow({required this.title, required this.artist, required this.matches});

  final String title;
  final String artist;
  final List<String> matches;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cc = context.cc;
    final theme = Theme.of(context).textTheme;
    final matchText = matches.isEmpty ? '' : l.smartPreviewMatches(matches.join(', '));
    return Semantics(
      container: true,
      label: [title, if (artist.isNotEmpty) artist, if (matchText.isNotEmpty) matchText].join(', '),
      child: ExcludeSemantics(
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: CcDims.gap4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: theme.bodyMedium),
                if (artist.isNotEmpty)
                  Text(artist,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.bodySmall?.copyWith(color: cc.textMuted)),
                if (matches.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: CcDims.gap4),
                    child: Wrap(
                      spacing: CcDims.gap4,
                      runSpacing: CcDims.gap4,
                      children: [
                        for (final m in matches)
                          DecoratedBox(
                            decoration: BoxDecoration(color: cc.surface2, borderRadius: BorderRadius.circular(CcDims.rChip)),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: CcDims.gap8, vertical: CcDims.gap2),
                              child: Text(m, style: theme.bodySmall?.copyWith(fontSize: 12, color: cc.text)),
                            ),
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
