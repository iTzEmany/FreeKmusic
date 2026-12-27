import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/app_log.dart';
import '../../../core/fire_and_log.dart';
import '../../../core/genres/genre_pick.dart' show canMergeGenre;
import '../../../core/genres/genre_table.dart' show genreOfStyle;
import '../../../data/db/app_database.dart' show GenreRule, Track;
import '../../../data/repositories/genre_pick_repository.dart' show GenreCount;
import '../../../l10n/genre_names.dart';
import '../../../l10n/l10n_ext.dart';
import '../../../providers/genre_list_providers.dart';
import '../../theme/tokens.dart';
import '../../widgets/action_catalog.dart';
import '../../widgets/cc_sheet.dart';
import '../../widgets/confirm.dart' show showUndoSnack;
import '../../widgets/keep_offline_action.dart';
import '../../widgets/prompt_name.dart';
import '../../widgets/show_msg.dart';

/// The three dots of a genre page: rename, merge and undo, for the genre and for the chosen [style];
/// [download] adds «Scarica» for the streamed songs of the page.
Future<void> showGenreMenu(
  BuildContext context,
  WidgetRef ref, {
  required String? genre,
  required String? style,
  List<Track> download = const [],
}) {
  final l = context.l10n;
  final list = ref.read(genreListProvider).value ?? const <GenreCount>[];
  final rules = ref.read(genreRulesProvider).value ?? const <String, GenreRule>{};
  String name(String id) => genreLabelOf(l, id, rules[id]?.name);
  final found = list.where((g) => g.id == genre).firstOrNull;
  final count = found?.count ?? 0;

  List<CcAction<void>> node(String id, int songs) => [
    CcAction(
      icon: Icons.edit_outlined,
      label: l.rename,
      onTap: () => _rename(context, ref, id, name(id), rules, [
        for (final g in list) ...[?g.id, for (final s in g.styles) s.id],
      ]),
    ),
    CcAction(
      icon: Icons.merge_rounded,
      label: id.contains('.') ? l.genreMergeStyle : l.genreMergeGenre,
      onTap: () => _merge(context, ref, id, songs, list, rules),
    ),
    if (rules[id]?.name != null)
      CcAction(
        icon: Icons.restore_rounded,
        label: l.genreOriginalName,
        onTap: () => _run(context, () => ref.read(genreOpsProvider).rename(id, null)),
      ),
    for (final r in rules.values)
      if (r.mergedInto == id)
        CcAction(
          icon: Icons.call_split_rounded,
          label: l.genreSeparate(name(r.id)),
          onTap: () => _run(context, () => ref.read(genreOpsProvider).unmerge(r.id)),
        ),
  ];

  final styleCount = style == null ? 0 : found?.styles.where((s) => s.id == style).firstOrNull?.count ?? 0;
  return showCcActionSheet<void>(
    context: context,
    title: genre == null ? l.genreNone : '${name(genre)}, ${l.tracksCount(count)}',
    groups: [
      if (genre != null) node(genre, count),
      if (style != null && style != kRestStyle)
        [
          CcAction(
            icon: Icons.sell_outlined,
            label: l.genreStyleGroup(name(style)),
            onTap: () => showCcActionSheet<void>(
              context: context,
              title: '${name(style)}, ${l.tracksCount(styleCount)}',
              groups: [node(style, styleCount)],
            ),
          ),
        ],
      if (download.isNotEmpty)
        [
          CcAction(
            icon: CatalogAction.download.icon,
            label: CatalogAction.download.label(l),
            onTap: () => keepOfflineFlow(context, ref, download),
          ),
        ],
    ],
  );
}

Future<bool> _run(BuildContext context, Future<void> Function() write) async {
  try {
    await write();
    return true;
  } on Object catch (e, st) {
    AppLog.w('genre rule not written', e, st);
    if (context.mounted) showMsg(context, context.l10n.loadFailed);
    return false;
  }
}

Future<void> _rename(
  BuildContext context,
  WidgetRef ref,
  String id,
  String shown,
  Map<String, GenreRule> rules,
  List<String> ids,
) async {
  final l = context.l10n;
  final old = rules[id]?.name;
  final ops = ref.read(genreOpsProvider);
  final name = await promptName(context, title: l.rename, confirmLabel: l.save, initial: shown);
  if (name == null || name == shown || !context.mounted) return;
  if (genreNameTaken(l, id, name, {for (final r in rules.values) r.id: r.name}, ids)) {
    showMsg(context, l.genreRenameTaken(name));
    return;
  }
  if (!await _run(context, () => ops.rename(id, name)) || !context.mounted) return;
  showUndoSnack(context, l.genreRenamed, () => fireAndLog(ops.rename(id, old), 'genre rename undo'));
}

Future<void> _merge(
  BuildContext context,
  WidgetRef ref,
  String id,
  int songs,
  List<GenreCount> list,
  Map<String, GenreRule> rules,
) async {
  final l = context.l10n;
  final ops = ref.read(genreOpsProvider);
  String name(String id) => genreLabelOf(l, id, rules[id]?.name);
  final into = {for (final r in rules.values) r.id: ?r.mergedInto};
  final targets = [
    if (id.contains('.'))
      for (final g in list)
        if (g.id == genreOfStyle(id))
          for (final s in g.styles) (id: s.id, count: s.count),
    for (final g in list)
      if (g.id != null) (id: g.id!, count: g.count),
  ].where((t) => t.id != id && canMergeGenre(id, t.id, into)).toList();
  final to = await showCcSheet<String>(
    context: context,
    isScrollControlled: true,
    builder: (_) => _MergeSheet(
      title: l.genreMergeTitle(name(id)),
      targets: [for (final t in targets) (id: t.id, name: name(t.id), count: t.count)],
      note: (to) => l.genreMergeNote(songs, name(to)),
    ),
  );
  if (to == null || !context.mounted) return;
  if (!await _run(context, () => ops.merge(id, to)) || !context.mounted) return;
  showUndoSnack(context, l.genreMerged(name(id), name(to)), () => fireAndLog(ops.unmerge(id), 'genre merge undo'));
}

class _MergeSheet extends StatefulWidget {
  const _MergeSheet({required this.title, required this.targets, required this.note});

  final String title;
  final List<({String id, String name, int count})> targets;
  final String Function(String to) note;

  @override
  State<_MergeSheet> createState() => _MergeSheetState();
}

class _MergeSheetState extends State<_MergeSheet> {
  String? _to;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context).textTheme;
    final to = _to;
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.85),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(CcDims.margin, CcDims.gap16, CcDims.margin, CcDims.gap8),
                child: Text(widget.title, style: theme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
              ),
            ),
            Flexible(
              child: RadioGroup<String>(
                groupValue: to,
                onChanged: (v) => setState(() => _to = v),
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    for (final t in widget.targets)
                      RadioListTile<String>(
                        key: ValueKey('merge-${t.id}'),
                        value: t.id,
                        title: Text(t.name),
                        subtitle: Text(l.tracksCount(t.count)),
                      ),
                  ],
                ),
              ),
            ),
            if (to != null)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: CcDims.margin, vertical: CcDims.gap4),
                child: Text(widget.note(to), style: theme.bodySmall?.copyWith(color: context.cc.textMuted)),
              ),
            Padding(
              padding: const EdgeInsets.all(CcDims.gap16),
              child: OverflowBar(
                alignment: MainAxisAlignment.end,
                spacing: CcDims.gap8,
                children: [
                  TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(l.cancel)),
                  FilledButton(
                    onPressed: to == null ? null : () => Navigator.of(context).pop(to),
                    child: Text(l.genreMergeAction),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
