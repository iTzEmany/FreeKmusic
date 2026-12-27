import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/l10n_ext.dart';
import '../../../providers/history_providers.dart';
import '../../theme/tokens.dart';
import '../../widgets/cc_sheet.dart';
import '../../widgets/day_label.dart';

/// «Vai a un mese»: the twelve months of a year with their listens, between the first listen's and today's.
Future<DateTime?> showMonthSheet(BuildContext context,
        {required DateTime shown, required DateTime? first, required DateTime today}) =>
    showCcSheet<DateTime>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => SafeArea(
        child: SingleChildScrollView(child: _MonthSheet(shown: shown, first: first ?? today, today: today)),
      ),
    );

class _MonthSheet extends ConsumerStatefulWidget {
  const _MonthSheet({required this.shown, required this.first, required this.today});

  final DateTime shown, first, today;

  @override
  ConsumerState<_MonthSheet> createState() => _MonthSheetState();
}

class _MonthSheetState extends ConsumerState<_MonthSheet> {
  late int _year = widget.shown.year;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context).textTheme;
    final counts = ref.watch(historyYearProvider(_year)).value;
    return Padding(
      padding: const EdgeInsets.fromLTRB(CcDims.margin, 0, CcDims.margin, CcDims.gap16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(header: true, child: Text(l.historyGoToMonth, style: theme.titleMedium)),
          Row(
            children: [
              IconButton(
                tooltip: l.historyPrevYear,
                icon: const Icon(Icons.chevron_left_rounded),
                onPressed: _year > widget.first.year ? () => setState(() => _year--) : null,
              ),
              Expanded(child: Text('$_year', textAlign: TextAlign.center, style: theme.titleSmall)),
              IconButton(
                tooltip: l.historyNextYear,
                icon: const Icon(Icons.chevron_right_rounded),
                onPressed: _year < widget.today.year ? () => setState(() => _year++) : null,
              ),
            ],
          ),
          for (var row = 0; row < 4; row++)
            Padding(
              padding: const EdgeInsets.only(top: CcDims.gap8),
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: CcDims.gap8,
                  children: [
                    for (var i = row * 3 + 1; i <= row * 3 + 3; i++) Expanded(child: _month(i, counts?[i - 1] ?? 0)),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _month(int number, int plays) {
    final cc = context.cc;
    final theme = Theme.of(context).textTheme;
    final locale = Localizations.localeOf(context).toString();
    final month = DateTime(_year, number);
    final enabled = plays > 0;
    final chosen = month == widget.shown;
    final radius = BorderRadius.circular(CcDims.rCard);
    void pick() => Navigator.pop(context, month);
    final faint = enabled ? null : cc.textFaint;
    return Semantics(
      button: true,
      enabled: enabled,
      selected: chosen,
      label: '${DateFormat.yMMMM(locale).format(month)}, '
          '${enabled ? context.l10n.statsPlays(plays) : context.l10n.historyNoListens.toLowerCase()}',
      excludeSemantics: true,
      onTap: enabled ? pick : null,
      child: Material(
        color: chosen ? cc.surface2 : Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(color: chosen ? cc.accent : cc.separator),
        ),
        child: InkWell(
          onTap: enabled ? pick : null,
          borderRadius: radius,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: CcDims.gap48),
            child: Padding(
              padding: const EdgeInsets.all(CcDims.gap12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(capitalized(DateFormat.MMM(locale).format(month)), style: theme.titleSmall?.copyWith(color: faint)),
                  Text(enabled ? '$plays' : '0', style: theme.bodyMedium?.copyWith(color: faint)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
