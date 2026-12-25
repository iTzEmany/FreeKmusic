import 'package:material_ui/material_ui.dart';

import '../../theme/tokens.dart';
import '../../../core/text/format_utils.dart';

/// Width (at normal text size) of the size label column of a [WeightRow].
const sizeColumnWidth = 76.0;

/// Below this width for the title (large text), the size column drops under it.
const _minTitleWidth = 120.0;

/// Width of a row's leading square (cover or [IconBox]).
const _leadingWidth = 44.0;

/// A row of a «Memoria» list: name, what it holds, how much space it takes,
/// and a thin dimmed bar of its share ([fraction] 0–1, null = no bar).
/// [detail] is a small faint line (a folder path).
class WeightRow extends StatelessWidget {
  const WeightRow({
    super.key,
    required this.title,
    required this.bytes,
    this.subtitle,
    this.detail,
    this.leading,
    this.fraction,
    this.onTap,
    this.trailing,
    this.semanticLabel,
  });

  final String title;
  final String? subtitle, detail;
  final int bytes;
  final Widget? leading;
  final double? fraction;
  final VoidCallback? onTap;

  /// Under the size (a folder's «apri» icon, «Svuota», a chevron).
  final Widget? trailing;

  /// Replaces what a screen reader reads for the whole row.
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final cc = context.cc;
    final theme = Theme.of(context).textTheme;
    final f = fraction;
    // A fixed minimum, so every bar in the list has the same track and every
    // size ends on the same edge, with or without an action under it.
    final columnWidth = MediaQuery.textScalerOf(context).scale(sizeColumnWidth);
    final size = formatBytes(bytes, Localizations.localeOf(context).toString());
    final info = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: theme.bodyLarge),
        if (subtitle != null)
          Text(
            subtitle!,
            style: theme.bodyMedium?.copyWith(color: cc.textMuted),
          ),
        if (detail != null)
          Text(
            detail!,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.bodySmall?.copyWith(color: cc.textFaint),
          ),
        if (f != null) ...[
          const SizedBox(height: CcDims.gap6),
          ExcludeSemantics(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(CcDims.rBar),
              child: LinearProgressIndicator(
                value: f.clamp(0.0, 1.0),
                minHeight: 3,
                color: cc.surface3,
                backgroundColor: Colors.transparent,
              ),
            ),
          ),
        ],
      ],
    );
    final side = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        SizedBox(
          width: columnWidth,
          child: Text(
            size,
            maxLines: 1,
            textAlign: TextAlign.end,
            style: theme.titleSmall?.copyWith(color: cc.text),
          ),
        ),
        ?trailing,
      ],
    );
    final row = InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: CcDims.margin,
          vertical: CcDims.gap10,
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final lead = leading == null ? 0 : _leadingWidth + CcDims.gap12;
            final below =
                constraints.maxWidth - lead - CcDims.gap12 - columnWidth <
                _minTitleWidth;
            final top = Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (leading != null) ...[
                  leading!,
                  const SizedBox(width: CcDims.gap12),
                ],
                Expanded(child: info),
                if (!below) ...[const SizedBox(width: CcDims.gap12), side],
              ],
            );
            if (!below) return top;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [top, side],
            );
          },
        ),
      ),
    );
    final label = semanticLabel;
    if (label == null) return row;
    return Semantics(
      button: true,
      label: [label, ?subtitle, size].join('. '),
      excludeSemantics: true,
      onTap: onTap,
      child: row,
    );
  }
}

/// Share of [part] in [whole] for a bar; 0 when there is no whole.
double shareOf(int part, int whole) => whole <= 0 ? 0 : part / whole;

/// The 44 px icon square that stands for a row without a cover.
class IconBox extends StatelessWidget {
  const IconBox(this.icon, {super.key});

  final IconData icon;

  @override
  Widget build(BuildContext context) => Container(
    width: 44,
    height: 44,
    decoration: BoxDecoration(
      color: context.cc.surface2,
      borderRadius: BorderRadius.circular(CcDims.rList),
    ),
    child: Icon(icon, size: 22, color: context.cc.textMuted),
  );
}
