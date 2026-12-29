import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

import '../../../core/platform.dart';
import '../../../data/db/app_database.dart';
import '../../../data/repositories/memory_queries.dart';
import '../../../l10n/l10n_ext.dart';
import '../../../providers/library_providers.dart';
import '../../../providers/second_opinion_providers.dart';
import '../../widgets/cover_image.dart';
import '../../../data/library/duplicate_finder.dart';
import '../../theme/tokens.dart';
import '../../../core/text/format_utils.dart';
import '../../../services/files/reveal_in_folder.dart';
import '../memory/folder_labels.dart';
import '../../widgets/show_msg.dart';

/// «Music › Pink Floyd › The Wall»: the folder of [path] relative to the
/// library root that contains it, the root named like Memoria names it. With
/// no matching root the whole absolute folder is shown.
String dupFolderLabel(String path, List<Folder> roots) {
  final dir = p.dirname(path);
  Folder? root;
  for (final r in roots) {
    final inside = p.equals(r.path, dir) || p.isWithin(r.path, dir);
    if (inside && (root == null || r.path.length > root.path.length)) root = r;
  }
  if (root == null) return dir;
  final labels = folderLabels([
    for (final r in roots)
      SizeGroup(
        name: r.label ?? p.basename(r.path),
        path: r.path,
        totals: const SizeTotals(),
      ),
  ]);
  final head = labels[root.path] ?? p.basename(root.path);
  final rest = p.split(p.relative(dir, from: root.path))
    ..removeWhere((s) => s == '.' || s.isEmpty);
  return [head, ...rest].join(' › ');
}

/// One copy in a duplicate group: cover, what happens to it, full file name, folder, details;
/// a long press (or the info button) opens the absolute path.
class DuplicateMemberRow extends ConsumerStatefulWidget {
  const DuplicateMemberRow({
    super.key,
    required this.entry,
    required this.keep,
    required this.onTap,
  });

  final DupEntry entry;
  final bool keep;
  final VoidCallback onTap;

  @override
  ConsumerState<DuplicateMemberRow> createState() => _DuplicateMemberRowState();
}

class _DuplicateMemberRowState extends ConsumerState<DuplicateMemberRow> {
  /// «Keep this» leaves the screen when used: the focus goes to the card.
  final _focus = FocusNode();

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  String _meta(BuildContext context, DupEntry e) => [
    e.format.toUpperCase(),
    if (e.bitrateKbps != null) '${e.bitrateKbps} kbps',
    if (e.bitDepth != null) '${e.bitDepth} bit',
    if (e.sampleRateHz != null) '${(e.sampleRateHz! / 1000).toStringAsFixed(1)} kHz',
    formatBytes(e.sizeBytes, Localizations.localeOf(context).toString()),
    formatDuration(e.durationMs),
  ].join(', ');

  @override
  Widget build(BuildContext context) {
    final entry = widget.entry;
    final keep = widget.keep;
    final onTap = widget.onTap;
    final l = context.l10n;
    final cc = context.cc;
    final theme = Theme.of(context).textTheme;
    final roots = ref.watch(foldersProvider).value ?? const <Folder>[];
    final muted = theme.labelSmall?.copyWith(color: cc.textMuted);
    final name = p.basename(entry.path);
    // Copies can share a file name: the folder tells the buttons apart.
    final spoken = l.dupNameIn(name, dupFolderLabel(entry.path, roots));
    final coverKey = entry.hasCover ? ref.watch(trackCoverKeyProvider(entry.id)).value : null;
    return Semantics(
      container: true,
      selected: keep,
      inMutuallyExclusiveGroup: true,
      child: Material(
        color: keep ? cc.accentSoft.withValues(alpha: 0.14) : cc.surface2,
        borderRadius: BorderRadius.circular(CcDims.rCard),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: ValueKey('dup-member-${entry.id}'),
          focusNode: _focus,
          onTap: onTap,
          onLongPress: () => showDupPathDialog(context, entry.path),
          child: Padding(
            padding: const EdgeInsets.all(CcDims.gap8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                LayoutBuilder(
                  builder: (_, c) => CoverImage(coverKey: coverKey, size: math.min(c.maxWidth, _coverSide)),
                ),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        keep ? l.dupKeeps : l.dupHides,
                        style: theme.labelMedium?.copyWith(
                          color: keep ? cc.accentText : cc.textMuted,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    IconButton(
                      key: ValueKey('dup-info-${entry.id}'),
                      tooltip: l.detailsOf(spoken),
                      icon: const Icon(Icons.info_outline_rounded, size: 20),
                      onPressed: () => showDupPathDialog(context, entry.path),
                    ),
                  ],
                ),
                Text(
                  name,
                  key: ValueKey('dup-name-${entry.id}'),
                  style: theme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                ),
                Text(
                  dupFolderLabel(entry.path, roots),
                  key: ValueKey('dup-folder-${entry.id}'),
                  style: theme.bodySmall?.copyWith(color: cc.textMuted),
                ),
                Text(_meta(context, entry), style: muted),
                if (!keep) ...[
                  const SizedBox(height: CcDims.gap8),
                  OutlinedButton(
                    key: ValueKey('dup-keep-${entry.id}'),
                    onPressed: () {
                      onTap();
                      _focus.requestFocus();
                      SemanticsService.sendAnnouncement(View.of(context), '${l.dupKeeps}: $spoken', Directionality.of(context));
                    },
                    child: Text(l.dupKeepThis, semanticsLabel: l.dupKeepThisName(spoken)),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

const _coverSide = 160.0;

Future<void> showDupPathDialog(BuildContext context, String path) {
  final l = context.l10n;
  return showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(l.details),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l.detailPath, style: Theme.of(ctx).textTheme.labelMedium),
            const SizedBox(height: CcDims.gap4),
            SelectableText(path, key: const ValueKey('dup-full-path')),
          ],
        ),
      ),
      actions: [
        if (isDesktop)
          TextButton(
            onPressed: () => revealInFolder(path),
            child: Text(l.showInFolder),
          ),
        TextButton(
          key: const ValueKey('dup-copy-path'),
          onPressed: () async {
            await Clipboard.setData(ClipboardData(text: path));
            if (!ctx.mounted) return;
            showMsg(context, l.copied);
          },
          child: Text(l.copy),
        ),
        TextButton(onPressed: () => Navigator.pop(ctx), child: Text(l.close)),
      ],
    ),
  );
}
