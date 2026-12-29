import 'package:material_ui/material_ui.dart';

import '../../../../l10n/l10n_ext.dart';
import '../../../../providers/library_check_providers.dart';
import '../../../theme/tokens.dart';
import 'check_meta.dart';

/// The header row of one section: icon, name and what it checks, the count and the chevron (≥ 64 dp tall).
/// [count] null is «not checked» (a dash).
class CheckSectionTile extends StatelessWidget {
  const CheckSectionTile({
    super.key,
    required this.section,
    required this.count,
    required this.open,
    required this.onTap,
    this.chevron = true,
  });

  final LibraryCheckSection section;
  final int? count;
  final bool open, chevron;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cc = context.cc;
    final danger = section == LibraryCheckSection.missing && (count ?? 0) > 0;
    final tone = danger ? cc.error : cc.text;
    final number = count == null ? '—' : checkNum(context, count!);
    final small = Theme.of(context).textTheme.bodySmall?.copyWith(color: cc.textMuted);
    return Semantics(
      button: true,
      expanded: chevron ? open : null,
      selected: chevron ? null : open,
      label: '${section.title(l)}, $number',
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        color: open ? cc.surface1 : Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 64),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: CcDims.margin, vertical: CcDims.gap8),
              child: Row(
                children: [
                  Icon(section.icon, color: tone),
                  const SizedBox(width: CcDims.gap12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          section.title(l),
                          style: Theme.of(context).textTheme.titleSmall?.copyWith(color: danger ? cc.error : null),
                        ),
                        Text(section.sub(l, count ?? 0), style: small),
                      ],
                    ),
                  ),
                  const SizedBox(width: CcDims.gap8),
                  Text(
                    number,
                    key: ValueKey('check-count-${section.name}'),
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: (count ?? 0) == 0 ? FontWeight.w600 : FontWeight.w700,
                      color: (count ?? 0) == 0 ? cc.textMuted : null,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  if (chevron) ...[
                    const SizedBox(width: CcDims.gap4),
                    Icon(open ? Icons.expand_less_rounded : Icons.expand_more_rounded, color: cc.textMuted),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
