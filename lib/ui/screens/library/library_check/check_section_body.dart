import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../data/db/app_database.dart';
import '../../../../l10n/l10n_ext.dart';
import '../../../../providers/library_check_providers.dart';
import '../../../theme/tokens.dart';
import '../../../widgets/async_body.dart';
import 'check_duplicates.dart';
import 'check_empty.dart';
import 'check_meta.dart';
import 'check_row.dart';
import 'check_row_actions.dart';
import 'check_unavailable.dart';

/// What is under a section: its rule, the actions on the whole section, the rows (a first page, then
/// «Mostra altri N») or, with no problem, one sentence and «Ricontrolla» (F-1411).
class CheckSectionBody extends ConsumerStatefulWidget {
  const CheckSectionBody({super.key, required this.section});

  final LibraryCheckSection section;

  @override
  ConsumerState<CheckSectionBody> createState() => _CheckSectionBodyState();
}

class _CheckSectionBodyState extends ConsumerState<CheckSectionBody> {
  static const _firstPage = 10, _nextPage = 50;
  int _shown = _firstPage;

  @override
  Widget build(BuildContext context) {
    final s = widget.section;
    if (s == LibraryCheckSection.duplicates) return const CheckDuplicates();
    if (s == LibraryCheckSection.unavailable) return CheckUnavailable(rows: _rows);
    return AsyncBody<List<Track>>(
      value: ref.watch(libraryCheckRowsProvider(s)),
      onRetry: () => ref.invalidate(libraryCheckRowsProvider(s)),
      loading: const Padding(padding: EdgeInsets.all(CcDims.margin), child: LinearProgressIndicator()),
      data: (rows) => rows.isEmpty ? CheckEmpty(section: s) : _rows(context, rows),
    );
  }

  Widget _rows(BuildContext context, List<Track> rows) {
    final l = context.l10n;
    final s = widget.section;
    final act = CheckActions(context, ref);
    final visible = rows.take(_shown).toList();
    final rest = rows.length - visible.length;
    Widget button(Widget b) => Padding(padding: const EdgeInsets.only(right: CcDims.gap8), child: b);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CheckRule(text: s.rule(l)),
        Padding(
          padding: const EdgeInsets.fromLTRB(CcDims.margin, 0, CcDims.margin, CcDims.gap8),
          child: Wrap(
            runSpacing: CcDims.gap8,
            children: [
              if (s.enrichable || s == LibraryCheckSection.nothingFound)
                button(
                  FilledButton.icon(
                    key: const ValueKey('check-search-all'),
                    style: FilledButton.styleFrom(minimumSize: const Size(48, 48)),
                    icon: const Icon(Icons.search_rounded),
                    label: Text(l.lcheckSearchAll(rows.length)),
                    onPressed: () => act.searchAll(s, rows),
                  ),
                ),
              if (s.removable)
                button(
                  FilledButton.icon(
                    key: const ValueKey('check-remove-all'),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(48, 48),
                      backgroundColor: context.cc.error,
                      foregroundColor: context.cc.bg,
                    ),
                    icon: const Icon(Icons.warning_amber_rounded),
                    label: Text(l.lcheckRemoveAll(rows.length)),
                    onPressed: () => act.removeMany(s, rows),
                  ),
                )
              else
                button(
                  OutlinedButton(
                    key: const ValueKey('check-ignore-all'),
                    style: OutlinedButton.styleFrom(minimumSize: const Size(48, 48), shape: const StadiumBorder()),
                    onPressed: () => act.ignoreAll(s, rows),
                    child: Text(l.lcheckIgnoreAll),
                  ),
                ),
            ],
          ),
        ),
        if (s.removable)
          Padding(
            padding: const EdgeInsets.fromLTRB(CcDims.margin, 0, CcDims.margin, CcDims.gap8),
            child: Text(l.lcheckRemoveNote, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: context.cc.textMuted)),
          ),
        for (final t in visible) CheckRow(key: ValueKey('check-row-${s.name}-${t.id}'), section: s, track: t),
        if (rest > 0)
          Padding(
            padding: const EdgeInsets.all(CcDims.margin),
            child: OutlinedButton(
              key: const ValueKey('check-show-more'),
              style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48), shape: const StadiumBorder()),
              onPressed: () => setState(() => _shown += _nextPage),
              child: Text(l.lcheckShowMore(rest)),
            ),
          ),
      ],
    );
  }
}
