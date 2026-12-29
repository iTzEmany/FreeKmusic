import 'package:material_ui/material_ui.dart';

import '../../../l10n/l10n_ext.dart';
import '../../../data/library/duplicate_finder.dart';
import '../../theme/tokens.dart';
import 'duplicate_member_row.dart';

/// One group of duplicates: its copies side by side (one column at large text), the one
/// proposed to keep highlighted («Keep this» picks another), and the two ways out.
class DuplicateGroupCard extends StatefulWidget {
  const DuplicateGroupCard({
    super.key,
    required this.group,
    required this.onMerge,
    required this.onNotDuplicates,
  });

  final DuplicateGroup group;
  final void Function(int keepId) onMerge;
  final VoidCallback onNotDuplicates;

  @override
  State<DuplicateGroupCard> createState() => _DuplicateGroupCardState();
}

class _DuplicateGroupCardState extends State<DuplicateGroupCard> {
  late int _keepId = widget.group.proposed.id;

  @override
  void didUpdateWidget(DuplicateGroupCard old) {
    super.didUpdateWidget(old);
    if (old.group.key != widget.group.key) _keepId = widget.group.proposed.id;
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cc = context.cc;
    final theme = Theme.of(context).textTheme;
    final g = widget.group;
    final first = g.proposed;
    return Padding(
      key: ValueKey('dup-${g.key}'),
      padding: const EdgeInsets.symmetric(
        horizontal: CcDims.margin,
        vertical: CcDims.gap6,
      ),
      child: Material(
        color: cc.surface1,
        borderRadius: BorderRadius.circular(CcDims.rCard),
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: CcDims.gap8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: CcDims.gap16),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Semantics(
                            header: true,
                            child: Text(first.title, style: theme.titleMedium),
                          ),
                          if ((first.artist ?? '').isNotEmpty) Text(first.artist!, style: theme.bodyMedium),
                        ],
                      ),
                    ),
                    const SizedBox(width: CcDims.gap8),
                    Text(
                      g.exact
                          ? l.duplicatesExactBadge
                          : l.duplicatesProbableBadge,
                      style: theme.labelMedium?.copyWith(
                        color: g.exact ? cc.accentText : cc.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: CcDims.gap8),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: CcDims.gap12),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 640),
                  child: LayoutBuilder(
                    builder: (context, c) {
                      final columns = MediaQuery.textScalerOf(context).scale(10) >= 15 ? 1 : 2;
                      final width = (c.maxWidth - CcDims.gap8 * (columns - 1)) / columns;
                      return Wrap(
                        spacing: CcDims.gap8,
                        runSpacing: CcDims.gap8,
                        children: [
                          for (final m in g.members)
                            SizedBox(
                              width: width,
                              child: DuplicateMemberRow(
                                entry: m,
                                keep: m.id == _keepId,
                                onTap: () => setState(() => _keepId = m.id),
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(CcDims.gap8, CcDims.gap4, CcDims.gap8, 0),
                child: SizedBox(
                  width: double.infinity,
                  child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  spacing: CcDims.gap8,
                  children: [
                    TextButton(
                      onPressed: widget.onNotDuplicates,
                      child: Text(l.duplicatesNotDuplicates),
                    ),
                    FilledButton(
                      onPressed: () => widget.onMerge(_keepId),
                      child: Text(l.duplicatesMerge),
                    ),
                  ],
                ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
