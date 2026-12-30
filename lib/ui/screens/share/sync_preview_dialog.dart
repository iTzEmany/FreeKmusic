import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/fire_and_log.dart';
import '../../../data/db/app_database.dart' show Track;
import '../../../data/db/tables.dart' show TombstoneKind;
import '../../../core/theme/cc_colors.dart';
import '../../../l10n/app_localizations.dart';
import '../../../l10n/l10n_ext.dart';
import '../../../data/settings/pref_keys.dart';
import '../../../data/sync/settings_sync.dart';
import '../../../data/repositories/playlist_repository.dart' show PlaylistSummary;
import '../../../providers/playlist_delete_providers.dart' show playlistsProvider;
import '../../../providers/settings_providers.dart';
import '../../../providers/track_ops.dart';
import '../../../data/sync/playlist_sync.dart';
import 'sync_setting_labels.dart';
import '../../theme/tokens.dart';
import '../../widgets/cc_sheet.dart';

enum SyncDecision { apply, applyAndAsk }

/// What the user chose: the decision and the keys of the settings they ticked (none by default).
typedef SyncChoice = ({SyncDecision decision, Set<String> settings});

/// Shows what a sync with [name] would do and waits for the user. Null = closed: nothing is applied.
/// [mine]: the peer is one of the user's own devices.
Future<SyncChoice?> showSyncPreview(BuildContext context, SyncPlan plan,
    {required String name, bool canAsk = false, bool mine = false}) {
  return showCcSheet<SyncChoice>(
    context: context,
    isScrollControlled: true,
    builder: (sheet) => ConstrainedBox(
      constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(sheet).height * 0.85),
      child: SyncPreviewSheet(plan: plan, name: name, canAsk: canAsk, mine: mine),
    ),
  );
}

/// What leaves this device first, in the error colour, then the list behind it. Nothing is written before the
/// confirm button, which says how many songs and items it removes (D-1464).
class SyncPreviewSheet extends ConsumerStatefulWidget {
  const SyncPreviewSheet({super.key, required this.plan, required this.name, this.canAsk = false, this.mine = false});

  final SyncPlan plan;
  final String name;

  /// Offer «ask for the missing tracks» (the device can receive an offer).
  final bool canAsk;

  final bool mine;

  @override
  ConsumerState<SyncPreviewSheet> createState() => _SyncPreviewSheetState();
}

const _pairKeys = {PrefKeys.librarySort, PrefKeys.librarySortAscending};
const _downloadKeys = {PrefKeys.downloadFormat, PrefKeys.downloadQuality};

class _SyncPreviewSheetState extends ConsumerState<SyncPreviewSheet> {
  final _picked = <String>{};

  /// The songs that leave a playlist, by local id.
  Map<int, Track> _gone = const {};

  Iterable<int> _goneOf(SyncEntry e) =>
      e.action == SyncAction.replace ? e.local!.trackIds.toSet().difference(e.trackIds.toSet()) : const [];

  @override
  void initState() {
    super.initState();
    final ids = [for (final e in widget.plan.toWrite) ..._goneOf(e)];
    if (ids.isNotEmpty) fireAndLog(_loadNames(ids), 'sync removed names');
  }

  Future<void> _loadNames(List<int> ids) async {
    final tracks = await ref.read(trackOpsProvider).byIds(ids);
    if (mounted) setState(() => _gone = {for (final t in tracks) t.id: t});
  }

  /// A second tap would close the page under the sheet.
  void _close([SyncDecision? d]) {
    if (!(ModalRoute.of(context)?.isCurrent ?? true)) return;
    Navigator.of(context).pop(d == null ? null : _choice(d));
  }

  SyncChoice _choice(SyncDecision d) => (decision: d, settings: {..._picked});

  Widget _settingRow(Set<String> keys, String title, String values) => CheckboxListTile(
    dense: true,
    contentPadding: EdgeInsets.zero,
    controlAffinity: ListTileControlAffinity.leading,
    value: _picked.containsAll(keys),
    onChanged: (v) => setState(() => v == true ? _picked.addAll(keys) : _picked.removeAll(keys)),
    title: Text(title),
    subtitle: Text(values),
  );

  /// A key that does not differ, or that the other device did not send, is the local one.
  Widget _downloadRow(AppLocalizations l, List<SettingChange> changes) {
    final here = syncedSettings(ref.read(settingsProvider));
    final there = {...here, for (final s in changes) s.key: s.remote};
    String label(Map<String, Object> m) =>
        syncDownloadLabel(l, m[PrefKeys.downloadFormat]!, m[PrefKeys.downloadQuality]!);
    return _settingRow(
      {for (final s in changes) s.key},
      syncSettingLabel(l, PrefKeys.downloadQuality),
      l.syncSettingValues(label(here), label(there)),
    );
  }

  /// The old pair of a 1.9.x: criterion and direction, one tick.
  Widget _pairRow(AppLocalizations l, List<SettingChange> changes) {
    String side(Object? Function(SettingChange) of) =>
        [for (final s in changes) syncSettingValue(l, s.key, of(s))].join(', ');
    return _settingRow(
      {for (final s in changes) s.key},
      syncSettingLabel(l, PrefKeys.librarySort),
      l.syncSettingValues(side((s) => s.local), side((s) => s.remote)),
    );
  }

  Widget _buttons(AppLocalizations l, CcColors cc, {required int removals, required int missing}) {
    final plan = widget.plan;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox(height: CcDims.gap8),
        if (!plan.isEmpty)
          FilledButton(
            style: removals > 0 ? FilledButton.styleFrom(backgroundColor: cc.danger, foregroundColor: cc.bg) : null,
            onPressed: () => _close(SyncDecision.apply),
            child: Text(removals > 0 ? l.syncApplyRemoving(removals) : l.apply),
          ),
        if (widget.canAsk && missing > 0)
          OutlinedButton(
            // It applies too: with removals it says so, like the button above (D-1464).
            style: removals > 0
                ? OutlinedButton.styleFrom(foregroundColor: cc.danger, side: BorderSide(color: cc.danger))
                : null,
            onPressed: () => _close(SyncDecision.applyAndAsk),
            child: Text(removals > 0 ? l.syncAskRemoving(removals) : l.syncAskMissing, textAlign: TextAlign.center),
          ),
        TextButton(onPressed: _close, child: Text(plan.isEmpty ? l.close : l.cancel)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cc = context.cc;
    final theme = Theme.of(context).textTheme;
    final plan = widget.plan;
    final c = plan.collections;
    int gone(String kind) => c.deletes.where((t) => t.kind == kind).length;
    final missing = plan.missing.length;
    final losing = [for (final e in plan.toWrite) if (e.removed > 0) e];
    final songs = losing.fold(0, (n, e) => n + e.removed);
    final dropped = {for (final d in c.deletes) if (d.kind == TombstoneKind.playlist) d.key};
    // Watched only when a whole playlist goes: its name is not in the plan.
    final droppedNames = [
      if (dropped.isNotEmpty)
        for (final s in ref.watch(playlistsProvider).value ?? const <PlaylistSummary>[])
          if (dropped.contains(s.playlist.uuid)) s.playlist.name,
    ];
    final shownNames = [...droppedNames.take(3), if (dropped.length > 3) '…'].join(', ');
    final removals = songs + c.deletes.length;
    final playlists = [
      if (plan.toAdd.isNotEmpty) l.syncAdded(plan.toAdd.length),
      if (plan.toReplace.isNotEmpty) l.syncUpdated(plan.toReplace.length),
      if (missing > 0) l.syncMissing(missing),
    ];
    final favGone = gone(TombstoneKind.favoriteAlbum) + gone(TombstoneKind.favoritePlaylist);
    final t = c.tables;
    final incoming = [
      if (t.texts.isNotEmpty) l.syncTexts(t.texts.length),
      if (t.plays.isNotEmpty) l.syncPlays(t.plays.length),
      if (t.excluded.isNotEmpty) l.syncExcluded(t.excluded.length),
      if (t.trims.isNotEmpty) l.syncTrims(t.trims.length),
      if (t.traits.isNotEmpty) l.syncTraits(t.traits.length),
    ];
    final removed = [
      if (dropped.isNotEmpty)
        droppedNames.isEmpty ? l.syncRemoved(dropped.length) : l.syncRemovedList(l.syncRemoved(dropped.length), shownNames),
      if (favGone > 0) l.syncFavRemoved(favGone),
      if (gone(TombstoneKind.savedStream) > 0) l.syncSavedRemoved(gone(TombstoneKind.savedStream)),
      if (gone(TombstoneKind.favoriteStream) > 0) l.syncHeartRemoved(gone(TombstoneKind.favoriteStream)),
    ];
    final added = [
      if (playlists.isNotEmpty) playlists.join(', '),
      if (c.favoriteAdds.isNotEmpty) l.syncFavAdded(c.favoriteAdds.length),
      if (c.saves.isNotEmpty) l.syncSavedAdded(c.saves.length),
      if (c.hearts.isNotEmpty) l.syncHeartAdded(c.hearts.length),
      if (incoming.isNotEmpty) l.syncIncoming(incoming.join(', ')),
    ];
    // F-1627: the two download keys are one choice, so one row and one tick.
    final download = [for (final s in c.settings) if (_downloadKeys.contains(s.key)) s];
    final pair = [for (final s in c.settings) if (_pairKeys.contains(s.key)) s];
    final muted = theme.bodySmall?.copyWith(color: cc.textMuted);
    final danger = theme.bodyMedium?.copyWith(color: cc.danger, fontWeight: FontWeight.w700);
    final body = <Widget>[
      if (songs > 0 || droppedNames.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(bottom: CcDims.gap8),
          child: Semantics(
            liveRegion: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (songs > 0)
                  Text(
                    losing.length == 1 ? l.syncHeadFrom(songs, losing.single.remote.name) : l.syncHeadMany(songs),
                    style: theme.titleMedium,
                  ),
                if (droppedNames.isNotEmpty) Text(l.syncHeadPlaylists(dropped.length, shownNames), style: theme.titleMedium),
              ],
            ),
          ),
        ),
      if (added.isEmpty && removed.isEmpty && c.settings.isEmpty && plan.toWrite.isEmpty) Text(l.syncUpToDate),
      for (final line in added) Text(line),
      for (final line in removed) Text(line, style: danger),
      if (c.deletes.isNotEmpty) ...[
        const SizedBox(height: CcDims.gap8),
        Text(l.syncRemovalNote, style: muted),
      ],
      const SizedBox(height: CcDims.gap8),
      for (final e in plan.toWrite)
        _EntryTile(entry: e, removedNames: [
          for (final id in _goneOf(e))
            if (_gone[id] case final t?) t.artist == null ? t.title : l.syncNamedTrack(t.title, t.artist!),
        ]),
      if (plan.toReplace.isNotEmpty) ...[
        const SizedBox(height: CcDims.gap8),
        Text(l.syncReplaceNote, style: muted),
      ],
      if (plan.keptCount > 0) ...[
        const SizedBox(height: CcDims.gap4),
        Text(l.syncKept(plan.keptCount), style: muted),
      ],
      if (widget.mine && c.isEmpty && plan.toWrite.isNotEmpty) ...[
        const SizedBox(height: CcDims.gap8),
        Text(l.syncNotMineNote, style: muted),
      ],
      if (c.settings.isNotEmpty) ...[
        const SizedBox(height: CcDims.gap12),
        Semantics(header: true, child: Text(l.syncSettingsTitle, style: theme.titleSmall)),
        for (final s in c.settings)
          if (!_downloadKeys.contains(s.key) && !_pairKeys.contains(s.key))
            _settingRow(
              {s.key},
              syncSettingLabel(l, s.key),
              s.key == PrefKeys.listSorts
                  ? syncListSortsValue(l, s.local, s.remote)
                  : l.syncSettingValues(syncSettingValue(l, s.key, s.local), syncSettingValue(l, s.key, s.remote)),
            ),
        if (pair.isNotEmpty) _pairRow(l, pair),
        if (download.isNotEmpty) _downloadRow(l, download),
      ],
    ];
    final buttons = _buttons(l, cc, removals: removals, missing: missing);
    const side = EdgeInsets.symmetric(horizontal: CcDims.margin);
    return SafeArea(
      child: LayoutBuilder(
        builder: (context, box) {
          // On a short screen or at large text the buttons scroll with the list instead of covering it.
          final pinned = box.maxHeight >= CcDims.shortViewport * 2 * MediaQuery.textScalerOf(context).scale(1);
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Flexible(
                child: SingleChildScrollView(
                  padding: side,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(bottom: CcDims.gap12),
                        child: Semantics(header: true, child: Text(l.devicesSyncWith(widget.name), style: theme.titleLarge)),
                      ),
                      ...body,
                      if (!pinned) buttons,
                    ],
                  ),
                ),
              ),
              if (pinned) Padding(padding: side, child: buttons),
              const SizedBox(height: CcDims.gap12),
            ],
          );
        },
      ),
    );
  }
}

class _EntryTile extends StatelessWidget {
  const _EntryTile({required this.entry, required this.removedNames});

  final SyncEntry entry;

  /// Empty until the library answered.
  final List<String> removedNames;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cc = context.cc;
    final isNew = entry.action == SyncAction.add;
    final details = [
      isNew ? l.syncTagNew : l.syncTagUpdated,
      l.tracksCount(entry.trackIds.length),
      if (entry.renamed) l.syncDetailRenamed,
      if (entry.reordered) l.syncDetailReordered,
      if (entry.missing.isNotEmpty) l.syncMissing(entry.missing.length),
    ];
    final count = l.syncDetailRemoved(entry.removed);
    final names = removedNames.length > 3 ? [...removedNames.take(3), '…'] : removedNames;
    return ListTile(
      dense: true,
      contentPadding: EdgeInsets.zero,
      leading: Icon(isNew ? Icons.playlist_add : Icons.sync),
      title: Text(entry.remote.name, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(details.join(', ')),
          if (entry.removed > 0)
            Text(
              names.isEmpty ? count : l.syncRemovedList(count, names.join('; ')),
              style: TextStyle(color: cc.danger, fontWeight: FontWeight.w700),
            ),
        ],
      ),
    );
  }
}
