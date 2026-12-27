part of '../track_actions.dart';

var _opening = false;

/// Lives for the whole app, inside the root navigator: the menu takes its context and ref from here, so
/// they outlast the row that opened it (a dialog or a delete after the confirm, when the list changed).
class TrackMenuHost extends ConsumerStatefulWidget {
  const TrackMenuHost({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<TrackMenuHost> createState() => _TrackMenuHostState();
}

_TrackMenuHostState? _host;

class _TrackMenuHostState extends ConsumerState<TrackMenuHost> {
  @override
  void initState() {
    super.initState();
    _host = this;
  }

  @override
  void dispose() {
    if (_host == this) _host = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// The track sheet; [lead] goes first (e.g. «Rimuovi dalla playlist»), [extra] after the first group. Also the
/// desktop right click, and the ⋮ of a selection through [showTrackActionGroups].
/// [context] is the row: its rectangle anchors a share sheet (iPad, desktop); the rest runs on [TrackMenuHost].
///
/// With [at] (a global point: right click, or the ⋮) a desktop shows the same entries as a menu there
/// ([showContextMenu]); a phone keeps the sheet.
Future<void> showTrackActions(
  BuildContext context,
  Track track, {
  TrackAction? lead,
  List<TrackAction> extra = const [],
  Offset? at,
}) async {
  final host = _host;
  assert(host != null, 'showTrackActions needs a TrackMenuHost above the app');
  if (host == null || !host.mounted) {
    AppLog.w('track menu: no TrackMenuHost mounted, menu not opened');
    return;
  }
  if (!context.mounted || _opening) return;
  final box = context.findRenderObject();
  final anchor = box is RenderBox && box.attached && box.hasSize ? box.localToGlobal(Offset.zero) & box.size : null;
  final container = ProviderScope.containerOf(host.context, listen: false);
  _opening = true;
  var isDownloadedFile = false;
  try {
    // «Libera spazio» needs the file to be the very one downloaded: checked (a stat) before the sheet
    // opens, so it does not appear under an open menu and push the entries down.
    if (track.kind == kMusicKind) {
      // The whole check under one timeout: a slow index or stat must not hold the menu back.
      isDownloadedFile = await (() async {
        final index = await container.read(downloadIndexProvider.future);
        return index.signatureMatchesPath(track.path);
      })().timeout(const Duration(milliseconds: 500));
    }
  } on TimeoutException {
    AppLog.d('track menu: download check too slow, opening without it');
  } on Object catch (e, st) {
    AppLog.w('track menu: download check failed', e, st);
  } finally {
    _opening = false;
  }
  // The row that was tapped may be gone by now (its list changed): the host stands in.
  if (!host.mounted) return;
  final sheetContext = context.mounted ? context : host.context;

  // The menu follows the state of the song, not the Track it was opened with: a download
  // or a save swaps it for the library row and the groups are rebuilt (D-697).
  final entryKey = container.read(onlineEntriesProvider)?[QueueId(track.id)]?.result.indexKey;
  final key = trackStateKey(track, streamKey: entryKey);

  var live = track;
  Track? liveRow; // the library row behind an online entry (negative id), once saved or downloaded
  // «Libera spazio» needs the file to be the very one downloaded: checked off the UI thread, not while building.
  Future<bool> pristine() async =>
      (await container.read(downloadIndexProvider.future)).signatureMatchesPath(live.path);
  List<TrackActionGroup> build() => [
    if (lead != null) TrackActionGroup('', [lead]),
    ...trackActions(host.context, host.ref, live, row: liveRow, isDownloadedFile: isDownloadedFile, anchor: anchor),
  ];
  // [extra] sits under the first group (play and queue), not below a long menu.
  List<TrackActionGroup> withExtra(List<TrackActionGroup> groups) => extra.isEmpty
      ? groups
      : [...groups.take(1), TrackActionGroup('', extra), ...groups.skip(1)];

  if (at != null && isDesktop && sheetContext.mounted) {
    // shortcut: the pointer menu does not follow a download that finishes while it is open.
    return showContextMenu(sheetContext, at, menuGroups(withExtra(build())));
  }

  final changed = ValueNotifier(0);
  var closed = false;
  var calls = 0; // only the last call counts: an older lookup finishing late must not undo a newer one
  Future<void> follow() async {
    final n = ++calls;
    try {
      final row = await container.read(trackRowLookupProvider)(track, key);
      if (n != calls) return;
      // An online entry (negative id) stays itself: the library row is another thing to act on.
      if (row != null) {
        if (track.queueId.isOnline) {
          liveRow = row;
        } else {
          live = row;
        }
      }
      final ok = await pristine();
      if (n != calls) return;
      isDownloadedFile = ok;
    } on Object catch (e, st) {
      AppLog.w('track menu: row of $key not reloaded', e, st);
    }
    if (!closed) changed.value++;
  }

  // Listeners before the first build: an autoDispose provider read with none would build twice (a flicker).
  // A `#<id>` key with a negative id (a radio) has no row to follow.
  ProviderSubscription<dynamic>? sub;
  ProviderSubscription<dynamic>? indexSub;
  try {
    if (!(key.startsWith('#') && track.queueId.isOnline)) {
      sub = container.listen(trackStateProvider(key), (_, _) => follow());
    }
    // «Libera spazio» reads the download index (a user's file is not in it): keep it loaded and follow it.
    indexSub = container.listen(downloadIndexProvider, (_, _) => follow());
    // The row of an entry saved before the sheet opened, and a later change of «Libera spazio».
    if (track.kind == kMusicKind || container.read(onlineEntriesProvider)?[QueueId(track.id)]?.trackId != null) unawaited(follow());
    if (!sheetContext.mounted) return;
    await showTrackActionGroups(
      sheetContext,
      withExtra(build()),
      header: _TrackHeader(
        track: track,
        downloadKey: key.startsWith('#') ? null : key,
        line: _stationLine(container.read(onlineEntriesProvider)?.radioOf(QueueId(track.id))?.station),
      ),
      refresh: changed,
      regroup: () => withExtra(build()),
    );
  } on Object catch (e, st) {
    AppLog.w('track menu: sheet failed', e, st);
    rethrow;
  } finally {
    closed = true;
    sub?.close();
    indexSub?.close();
    changed.dispose();
  }
}

/// «Liguria, AAC, 128 kbps», or null for what is not a station (or says nothing of itself).
String? _stationLine(RadioStation? s) {
  if (s == null) return null;
  final line = [s.state, radioQualityLine(s)].where((e) => e.isNotEmpty).join(', ');
  return line.isEmpty ? null : line;
}

/// The head of a track sheet, for a menu with entries of its own (the episode's).
Widget trackMenuHeader(Track track, {String? line}) => _TrackHeader(track: track, line: line);

/// [groups] as the entries of a pointer menu.
List<List<MenuAction>> menuGroups(List<TrackActionGroup> groups) => [
  for (final g in groups)
    [for (final a in g.actions) MenuAction(a.icon, a.label, a.run, destructive: a.destructive)],
];

/// «Scarica» of an online song: «already in the library», or [start] (null: no
/// such entry; true: joined the library at once) and the matching message.
Future<void> downloadOnline(
  BuildContext context, {
  required bool inLibrary,
  required Future<bool?> Function() start,
}) async {
  final l = context.l10n;
  if (inLibrary) return showMsg(context, l.ytAlreadyInLibrary);
  final now = await start();
  if (!context.mounted) return;
  showMsg(context, now == null ? l.libraryAddFailed : now ? l.addedToLibrary : l.suggestionDownloadStarted);
}

/// Shows [groups] as an action sheet; the chosen action runs once it is closed.
Future<TrackAction?> showTrackActionGroups(
  BuildContext context,
  List<TrackActionGroup> groups, {
  Widget? header,
  String? title,
  Listenable? refresh,
  List<TrackActionGroup> Function()? regroup,
}) {
  List<List<CcAction<TrackAction>>> rows(List<TrackActionGroup> gs) => [
    for (final g in gs)
      [
        for (final a in g.actions)
          CcAction<TrackAction>(
            icon: a.icon,
            label: a.label,
            value: a,
            note: a.note,
            destructive: a.destructive,
            onTap: () async {
              await a.run();
            },
          ),
      ],
  ];
  return showCcActionSheet<TrackAction>(
    context: context,
    header: header,
    title: title,
    groups: rows(groups),
    refresh: refresh,
    regroup: regroup == null ? null : () => rows(regroup()),
  );
}
