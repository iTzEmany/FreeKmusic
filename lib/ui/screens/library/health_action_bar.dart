import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/app_log.dart';
import '../../../data/db/app_database.dart';
import '../../../l10n/l10n_ext.dart';
import '../../../providers/library_health_ops.dart';
import '../../../providers/library_health_providers.dart';
import '../../theme/tokens.dart';
import '../../widgets/confirm.dart';
import '../../widgets/cover_picker_sheet.dart';
import '../../widgets/show_msg.dart';
import 'health_common.dart';

/// The bar under a category's list while rows are picked (R-349): one wide main action, the others as chips.
/// «Togli dalla libreria» exists only for rows with no file or no stream (R-349); the tags go into the files
/// only with the writing on.
class HealthActionBar extends ConsumerWidget {
  const HealthActionBar({
    super.key,
    required this.category,
    required this.picked,
    required this.total,
    required this.onSelectAll,
    required this.onDone,
  });

  final HealthCategory category;
  final List<Track> picked;
  final int total;
  final VoidCallback onSelectAll, onDone;

  Future<void> _enrich(BuildContext context, WidgetRef ref) async {
    final l = context.l10n;
    final ops = ref.read(libraryHealthOpsProvider);
    final started = ops.enrich([for (final t in picked) t.id], onFinished: ops.refresh);
    showMsg(context, started ? l.reviewRetryStarted(picked.length) : l.enrichBusy);
    if (started) onDone();
  }

  Future<void> _hide(BuildContext context, WidgetRef ref) async {
    final l = context.l10n;
    final ops = ref.read(libraryHealthOpsProvider);
    await ops.hide({for (final t in picked) t.id});
    ops.refresh();
    onDone();
    if (context.mounted) showMsg(context, l.healthHidden(picked.length));
  }

  Future<void> _remove(BuildContext context, WidgetRef ref) async {
    final l = context.l10n;
    final streams = category == HealthCategory.unavailable;
    final ok = await showConfirm(
      context,
      title: l.healthRemoveTitle(picked.length),
      body: streams ? l.healthRemoveBodyStreams : l.healthRemoveBodyFiles,
      confirmLabel: l.removeFromLibrary,
      destructive: true,
    );
    if (!ok || !context.mounted) return;
    final ops = ref.read(libraryHealthOpsProvider);
    final n = await ops.remove(picked);
    ops.refresh();
    onDone();
    if (context.mounted) showMsg(context, l.healthRemoved(n));
  }

  Future<void> _writeTags(BuildContext context, WidgetRef ref) async {
    final l = context.l10n;
    final ops = ref.read(libraryHealthOpsProvider);
    final out = await ops.writeTags(picked);
    if (out.attempted == 0) return;
    AppLog.i('health: tags written to ${out.attempted - out.failures.length} of ${out.attempted} files');
    ops.refresh();
    if (context.mounted) showMsg(context, l.healthTagsWritten(out.attempted - out.failures.length, out.attempted));
  }

  Future<void> _cover(BuildContext context, WidgetRef ref) async {
    final t = picked.single;
    final ops = ref.read(libraryHealthOpsProvider);
    await showCoverPicker(
      context,
      save: (covers, bytes, mime) => covers.setTrackCover(t.id, bytes, mime),
      online: (t.album ?? '').trim().isEmpty ? null : (album: t.album!, artist: t.artist ?? ''),
    );
    ops.refresh();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final cc = context.cc;
    final ops = ref.read(libraryHealthOpsProvider);
    final removable = healthRemovable.contains(category);
    final enrichable = healthEnrichable.contains(category);
    final files = category != HealthCategory.unavailable;
    Widget chip(String label, VoidCallback? onTap, {Key? key}) => OutlinedButton(
      key: key,
      style: OutlinedButton.styleFrom(minimumSize: const Size(44, 40), shape: const StadiumBorder()),
      onPressed: onTap,
      child: Text(label),
    );
    return Material(
      color: cc.surface2,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.all(CcDims.margin),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (enrichable)
                FilledButton(key: const ValueKey('health-enrich'), onPressed: () => _enrich(context, ref), child: Text(l.healthEnrich(picked.length)))
              else if (removable)
                FilledButton(
                  key: const ValueKey('health-remove'),
                  style: FilledButton.styleFrom(backgroundColor: cc.error, foregroundColor: cc.bg),
                  onPressed: () => _remove(context, ref),
                  child: Text(l.removeFromLibrary),
                )
              else
                FilledButton(key: const ValueKey('health-hide'), onPressed: () => _hide(context, ref), child: Text(l.healthHide)),
              const SizedBox(height: CcDims.gap8),
              Wrap(
                spacing: CcDims.gap8,
                runSpacing: CcDims.gap8,
                children: [
                  if (category == HealthCategory.noCover)
                    chip(l.healthCoverSearch, picked.length == 1 ? () => _cover(context, ref) : null, key: const ValueKey('health-cover')),
                  if (files && (enrichable || removable)) chip(l.healthHide, () => _hide(context, ref), key: const ValueKey('health-hide')),
                  if (enrichable && category != HealthCategory.noLyrics && ops.writesTags)
                    chip(l.healthWriteTags, () => _writeTags(context, ref), key: const ValueKey('health-write-tags')),
                  chip(l.healthSelectAll(healthNum(context, total)), onSelectAll, key: const ValueKey('health-all')),
                ],
              ),
              if (enrichable) ...[
                const SizedBox(height: CcDims.gap8),
                Text(l.healthBarNote, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: cc.textMuted)),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
