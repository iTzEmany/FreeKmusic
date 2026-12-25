part of 'jam_player.dart';

/// What the heart of [item] shows: our [row], and [offNote] when it cannot be used (somebody
/// else's file). Disabled with no note while the row is being looked up.
({Track? row, bool enabled, String? offNote}) jamHeartOf(BuildContext context, WidgetRef ref, JamItem item, AsyncValue<Track?> row) {
  final own = item.ownerDeviceId == (ref.read(shareHubProvider.notifier).deviceId ?? '');
  final can = row.value != null || item.selfFetchable;
  return (
    row: row.value,
    enabled: row.hasValue && can,
    offNote: can || own ? null : context.l10n.jamHeartFileOf(jamPersonName(context.l10n, ref, item.ownerDeviceId)),
  );
}

/// Our own track: the player's toggle. A YouTube track of somebody else that is not in the
/// library yet is saved as a streamed row first.
Future<void> toggleJamHeart(BuildContext context, WidgetRef ref, JamItem item) async {
  // Left open over a removed item, the menu would act without knowing its row.
  if (!(ref.read(jamProvider).jam?.items.any((i) => i.id == item.id) ?? false)) return;
  final busy = ref.read(jamHeartBusyProvider);
  if (!busy.add(item.id)) return;
  try {
    final own = item.ownerDeviceId == (ref.read(shareHubProvider.notifier).deviceId ?? '');
    final ops = ref.read(trackOpsProvider);
    final row = await ref.read(jamItemRowProvider(item.id).future);
    if (!context.mounted) return;
    // A shadow row nobody saved goes through the save: a favourite must be in the library.
    if (row != null && (own || row.isFavorite || row.saved || row.kind != kStreamKind)) {
      await toggleFavorite(context, ref, row);
    } else if (item.selfFetchable) {
      final r = await ops.favoriteOnline(jamYtResult(item));
      if (r != null && context.mounted) showFavoriteUndo(context, ref, r);
    }
  } on Object catch (e, st) {
    AppLog.e('jam: favourite failed', e, st);
  } finally {
    busy.remove(item.id);
  }
}

class JamHeart extends ConsumerWidget {
  const JamHeart({super.key, required this.item});

  final JamItem item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final cc = context.cc;
    final heart = jamHeartOf(context, ref, item, ref.watch(jamItemRowProvider(item.id)));
    final fav = heart.row?.isFavorite ?? false;
    return IconButton(
      tooltip: heart.offNote ?? (fav ? l.removeFromFavorites : l.bulkAddToFavorites),
      onPressed: heart.enabled ? () => toggleJamHeart(context, ref, item) : null,
      icon: HeartIcon(
        favorite: fav,
        color: !heart.enabled
            ? cc.textMuted.withValues(alpha: 0.4)
            : fav
            ? cc.accent
            : cc.text,
      ),
    );
  }
}
