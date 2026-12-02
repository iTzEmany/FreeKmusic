import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/db/app_database.dart';
import '../../../l10n/l10n_ext.dart';
import '../../../providers/better_version_providers.dart';
import '../../../providers/library_health_ops.dart';
import '../../../providers/library_health_providers.dart';
import '../../theme/tokens.dart';
import '../../widgets/async_body.dart';
import '../../widgets/cc_app_bar.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/format_utils.dart';
import '../../widgets/track_art.dart';
import 'better_version_sheet.dart';
import 'health_action_bar.dart';
import 'health_common.dart';

/// The tracks of one category (R-349): a count, rows to pick, and the actions in bulk for the pick.
/// Low quality is a plain list: its action is the better version of each row.
class HealthCategoryScreen extends ConsumerStatefulWidget {
  const HealthCategoryScreen({super.key, required this.category});

  final HealthCategory category;

  @override
  ConsumerState<HealthCategoryScreen> createState() => _HealthCategoryScreenState();
}

class _HealthCategoryScreenState extends ConsumerState<HealthCategoryScreen> {
  final _picked = <int>{};

  bool get _pickable => widget.category != HealthCategory.lowQuality;

  void _toggle(int id) => setState(() => _picked.contains(id) ? _picked.remove(id) : _picked.add(id));

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cc = context.cc;
    final c = widget.category;
    final rows = ref.watch(healthListProvider(c));
    final tracks = rows.value ?? const <Track>[];
    // A row that left the category (hidden, removed) leaves the pick too.
    final ids = {for (final t in tracks) t.id};
    final picked = [for (final t in tracks) if (_picked.contains(t.id)) t];
    final small = Theme.of(context).textTheme.bodySmall?.copyWith(color: cc.textMuted);
    return Scaffold(
      appBar: CcAppBar(title: healthLabel(l, c)),
      body: AsyncBody<List<Track>>(
        value: rows,
        onRetry: () => ref.invalidate(healthListProvider(c)),
        isEmpty: (t) => t.isEmpty,
        empty: EmptyState(icon: Icons.check_circle_outline_rounded, message: l.healthEmpty),
        data: (list) => Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(CcDims.margin, CcDims.gap4, CcDims.margin, CcDims.gap8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(
                    healthNum(context, list.length),
                    key: const ValueKey('health-list-count'),
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(width: CcDims.gap8),
                  Text(l.healthTracksUnit(list.length).trim(), style: small),
                  if (picked.isNotEmpty) ...[const SizedBox(width: CcDims.gap12), Flexible(child: Text(l.selectedCount(picked.length), style: small, overflow: TextOverflow.ellipsis))],
                ],
              ),
            ),
            Expanded(
              child: ListView.builder(
                padding: EdgeInsets.zero.withDock(context),
                itemCount: list.length,
                itemBuilder: (_, i) => _Row(
                  track: list[i],
                  picked: _picked.contains(list[i].id) && ids.contains(list[i].id),
                  pickable: _pickable,
                  onTap: _pickable ? () => _toggle(list[i].id) : null,
                ),
              ),
            ),
            if (picked.isNotEmpty)
              HealthActionBar(
                category: c,
                picked: picked,
                total: list.length,
                onSelectAll: () => setState(() {
                  _picked.length == list.length ? _picked.clear() : _picked.addAll(ids);
                }),
                onDone: () => setState(_picked.clear),
              ),
          ],
        ),
      ),
    );
  }
}

class _Row extends ConsumerWidget {
  const _Row({required this.track, required this.picked, required this.pickable, this.onTap});

  final Track track;
  final bool picked, pickable;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final cc = context.cc;
    final better = !pickable && ref.watch(betterVersionAvailableProvider);
    return Material(
      color: picked ? cc.surface2 : Colors.transparent,
      child: Semantics(
        checked: pickable ? picked : null,
        child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: CcDims.margin, vertical: CcDims.gap4),
            child: Row(
              children: [
                if (pickable) ...[
                  ExcludeSemantics(
                    child: Checkbox(
                      value: picked,
                      shape: const CircleBorder(),
                      activeColor: cc.accent,
                      checkColor: cc.onAccent,
                      onChanged: (_) => onTap?.call(),
                    ),
                  ),
                  const SizedBox(width: CcDims.gap4),
                ],
                TrackArt(track: track, size: 40),
                const SizedBox(width: CcDims.gap12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(track.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.titleSmall),
                      Text(
                        track.artist ?? l.unknownArtist,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(color: cc.textMuted),
                      ),
                    ],
                  ),
                ),
                if (better)
                  Padding(
                    padding: const EdgeInsets.only(left: CcDims.gap8),
                    child: OutlinedButton(
                      key: ValueKey('health-better-${track.id}'),
                      style: OutlinedButton.styleFrom(minimumSize: const Size(44, 40)),
                      onPressed: () => showBetterVersionSheet(context, track),
                      child: Text(l.healthBetterVersion),
                    ),
                  )
                else
                  Text(formatDuration(track.durationMs), style: Theme.of(context).textTheme.bodySmall?.copyWith(color: cc.textMuted)),
              ],
            ),
          ),
        ),
        ),
      ),
    );
  }
}
