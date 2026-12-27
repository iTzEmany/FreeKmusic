import 'package:material_ui/material_ui.dart';

import '../../../l10n/l10n_ext.dart';
import '../../theme/tokens.dart';

/// How many style rows show before «Mostra tutti gli stili».
const kStyleRowsShown = 5;

typedef StyleRow = ({String id, String name, int count});

/// The styles block of a genre page: a header that opens and closes, the rows with a bar for their share.
class GenreStylesCard extends StatelessWidget {
  const GenreStylesCard({
    super.key,
    required this.open,
    required this.rows,
    required this.chosen,
    required this.total,
    required this.showAll,
    required this.onToggle,
    required this.onChoose,
    required this.onShowAll,
  });

  final bool open, showAll;
  final List<StyleRow> rows;
  final String? chosen;

  /// The songs of the whole genre: what a bar is a share of.
  final int total;
  final VoidCallback onToggle, onShowAll;

  /// Null: back to all the songs.
  final ValueChanged<String?> onChoose;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    var shown = showAll ? rows : rows.take(kStyleRowsShown).toList();
    final picked = rows.where((r) => r.id == chosen).firstOrNull;
    if (picked != null && !shown.contains(picked)) shown = [...shown, picked];
    final label = open
        ? l.genreStylesTitle
        : picked == null
        ? l.genreStylesCount(rows.length)
        : '${picked.name}, ${l.tracksCount(picked.count)}';
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: CcDims.margin, vertical: CcDims.gap4),
      child: Material(
        color: context.cc.surface1,
        borderRadius: BorderRadius.circular(CcDims.rCard),
        clipBehavior: Clip.antiAlias,
        child: AnimatedSize(
          duration: ccDuration(context, CcMotion.sheet),
          alignment: Alignment.topCenter,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _Header(
                label: label,
                open: open,
                clear: open ? null : picked,
                onToggle: onToggle,
                onClear: () => onChoose(null),
              ),
              if (open) ...[
                for (final r in shown)
                  _Row(r, total: total, chosen: r.id == chosen, onTap: () => onChoose(r.id == chosen ? null : r.id)),
                if (shown.length < rows.length)
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: TextButton(
                      key: const ValueKey('genre-styles-all'),
                      style: TextButton.styleFrom(minimumSize: const Size(CcDims.gap48, CcDims.gap48)),
                      onPressed: onShowAll,
                      child: Text(l.genreStylesShowAll),
                    ),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.label, required this.open, required this.clear, required this.onToggle, required this.onClear});

  final String label;
  final bool open;

  /// The chosen style, when the block is closed: its ✕ goes back to all the songs.
  final StyleRow? clear;
  final VoidCallback onToggle, onClear;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cc = context.cc;
    final clear = this.clear;
    final title = Semantics(
      button: true,
      expanded: open,
      label: label,
      onTap: onToggle,
      excludeSemantics: true,
      child: Text(label, style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
    );
    return InkWell(
      key: const ValueKey('genre-styles-header'),
      onTap: onToggle,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(CcDims.gap14, CcDims.gap4, CcDims.gap4, CcDims.gap4),
          child: Row(
            children: [
              Expanded(
                child: Row(
                  spacing: CcDims.gap4,
                  children: [
                    Flexible(child: title),
                    if (clear != null)
                      IconButton(
                        key: const ValueKey('genre-styles-clear'),
                        tooltip: l.genreStyleClear(clear.name),
                        onPressed: onClear,
                        icon: CircleAvatar(
                          radius: CcDims.gap16,
                          backgroundColor: cc.surface3,
                          child: Icon(Icons.close_rounded, size: CcDims.gap18, color: cc.text),
                        ),
                      ),
                  ],
                ),
              ),
              ExcludeSemantics(
                child: SizedBox.square(
                  dimension: CcDims.gap48,
                  child: Icon(open ? Icons.expand_less_rounded : Icons.expand_more_rounded, color: cc.accentSoft),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row(this.row, {required this.total, required this.chosen, required this.onTap});

  final StyleRow row;
  final int total;
  final bool chosen;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cc = context.cc;
    final theme = Theme.of(context).textTheme;
    final share = total == 0 ? 0.0 : (row.count / total).clamp(0.02, 1.0);
    return Padding(
      padding: const EdgeInsets.fromLTRB(CcDims.gap4, 0, CcDims.gap4, CcDims.gap2),
      child: Semantics(
        button: true,
        selected: chosen,
        label: l.genreStyleBar(row.name, row.count, total),
        onTap: onTap,
        excludeSemantics: true,
        child: Material(
          color: chosen ? cc.accent.withValues(alpha: 0.24) : Colors.transparent,
          borderRadius: BorderRadius.circular(CcDims.rGrid),
          child: InkWell(
            key: ValueKey('genre-style-${row.id}'),
            borderRadius: BorderRadius.circular(CcDims.rGrid),
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: CcDims.gap48),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: CcDims.gap12, vertical: CcDims.gap6),
                child: Row(
                  spacing: CcDims.gap12,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(row.name, style: theme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                          const SizedBox(height: CcDims.gap4),
                          FractionallySizedBox(
                            key: ValueKey('genre-bar-${row.id}'),
                            widthFactor: share,
                            child: Container(
                              height: CcDims.gap4,
                              decoration: BoxDecoration(color: cc.accent, borderRadius: BorderRadius.circular(CcDims.rBar)),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (chosen) Icon(Icons.check_rounded, size: CcDims.gap20, color: cc.accentSoft),
                    Text('${row.count}', style: theme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
