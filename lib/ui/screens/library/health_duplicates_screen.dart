import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

import '../../../data/db/app_database.dart';
import '../../../l10n/l10n_ext.dart';
import '../../../providers/library_health_ops.dart';
import '../../../providers/library_health_providers.dart';
import '../../theme/tokens.dart';
import '../../widgets/async_body.dart';
import '../../widgets/cc_app_bar.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/format_utils.dart';
import '../../widgets/show_msg.dart';
import 'health_common.dart';

/// The duplicate groups, one at a time with its copies side by side (R-351, R-352); «Tieni questo» merges
/// the others into that copy (`DuplicateRepository.merge`: the user's data moves, their rows are hidden,
/// no file is touched).
class HealthDuplicatesScreen extends ConsumerStatefulWidget {
  const HealthDuplicatesScreen({super.key});

  @override
  ConsumerState<HealthDuplicatesScreen> createState() => _HealthDuplicatesScreenState();
}

class _HealthDuplicatesScreenState extends ConsumerState<HealthDuplicatesScreen> {
  int _index = 0;
  bool _busy = false;

  Future<void> _keep(List<Track> group, Track keep) async {
    if (_busy) return;
    setState(() => _busy = true);
    final l = context.l10n;
    final ops = ref.read(libraryHealthOpsProvider);
    try {
      await ops.keepOne(keep.id, [
        for (final t in group)
          if (t.id != keep.id) t.id,
      ]);
      ops.refresh();
      if (mounted) showMsg(context, l.duplicatesMerged(group.length - 1));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cc = context.cc;
    final small = Theme.of(context).textTheme.bodySmall?.copyWith(color: cc.textMuted);
    return Scaffold(
      appBar: CcAppBar(title: l.healthCatDuplicates),
      body: AsyncBody<List<List<Track>>>(
        value: ref.watch(libraryHealthDuplicatesProvider),
        onRetry: () => ref.invalidate(libraryHealthDuplicatesProvider),
        isEmpty: (g) => g.isEmpty,
        empty: EmptyState(icon: Icons.check_circle_outline_rounded, message: l.healthEmpty),
        loading: const Center(child: CircularProgressIndicator(key: ValueKey('health-dup-loading'))),
        data: (groups) {
          final i = _index.clamp(0, groups.length - 1);
          final group = groups[i];
          return Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 960),
              child: ListView(
                padding: const EdgeInsets.all(CcDims.margin).withDock(context),
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(healthNum(context, groups.length), style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w700)),
                      const SizedBox(width: CcDims.gap8),
                      Text(l.healthDupUnit, style: small),
                      const SizedBox(width: CcDims.gap12),
                      Flexible(
                        child: Text(l.healthDupGroup(i + 1, groups.length), style: small, overflow: TextOverflow.ellipsis),
                      ),
                    ],
                  ),
                  const SizedBox(height: CcDims.gap12),
                  Text(group.first.title, style: Theme.of(context).textTheme.titleMedium),
                  if (group.first.artist != null) Text(group.first.artist!, style: small),
                  const SizedBox(height: CcDims.gap4),
                  Text(l.healthDupHint, style: small),
                  const SizedBox(height: CcDims.gap12),
                  LayoutBuilder(
                    builder: (_, c) {
                      final w = (c.maxWidth - CcDims.gap8) / 2;
                      return Wrap(
                        spacing: CcDims.gap8,
                        runSpacing: CcDims.gap8,
                        children: [
                          for (final t in group)
                            SizedBox(
                              width: w,
                              child: _Copy(track: t, busy: _busy, onKeep: () => _keep(group, t)),
                            ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: CcDims.gap12),
                  Text(l.healthDupNote, style: small),
                  if (groups.length > 1) ...[
                    const SizedBox(height: CcDims.gap16),
                    Text(l.healthOtherGroups, style: Theme.of(context).textTheme.titleSmall),
                    for (var g = 0; g < groups.length; g++)
                      if (g != i)
                        ListTile(
                          key: ValueKey('health-group-$g'),
                          contentPadding: EdgeInsets.zero,
                          title: Text(groups[g].first.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                          subtitle: Text(groups[g].first.artist ?? l.unknownArtist, maxLines: 1, overflow: TextOverflow.ellipsis),
                          trailing: Text(l.healthCopies(groups[g].length), style: small),
                          onTap: () => setState(() => _index = g),
                        ),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// One copy: length, quality, folder and what the user has done with it, then «Tieni questo».
class _Copy extends StatelessWidget {
  const _Copy({required this.track, required this.busy, required this.onKeep});

  final Track track;
  final bool busy;
  final VoidCallback onKeep;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cc = context.cc;
    final small = Theme.of(context).textTheme.bodySmall?.copyWith(color: cc.textMuted);
    return Container(
      padding: const EdgeInsets.all(CcDims.gap12),
      decoration: BoxDecoration(color: cc.surface1, borderRadius: BorderRadius.circular(CcDims.rCard)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(formatDuration(track.durationMs), style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
          Text(qualityLabel(track), style: small),
          Text(p.basename(p.dirname(track.path)), style: small, maxLines: 2, overflow: TextOverflow.ellipsis),
          Text(l.healthPlays(track.playCount), style: small),
          const SizedBox(height: CcDims.gap12),
          Semantics(
            label: l.healthKeepThisLabel('${formatDuration(track.durationMs)}, ${qualityLabel(track)}'),
            excludeSemantics: true,
            button: true,
            onTap: busy ? null : onKeep,
            child: OutlinedButton(
              key: ValueKey('health-keep-${track.id}'),
              style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(44)),
              onPressed: busy ? null : onKeep,
              child: Text(l.healthKeepThis),
            ),
          ),
        ],
      ),
    );
  }
}
