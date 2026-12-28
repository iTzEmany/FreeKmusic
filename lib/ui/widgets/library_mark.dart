import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/audio/queue_id.dart';
import '../../core/fire_and_log.dart';
import '../../data/db/app_database.dart' show Track;
import '../../data/repositories/track_kinds.dart' show TrackQueueId;
import '../../l10n/l10n_ext.dart';
import '../../providers/library_mark_providers.dart';
import '../../providers/player_streams.dart' show onlineEntriesProvider;
import '../../services/online/ytdlp/download_queue.dart';
import '../theme/tokens.dart';
import 'cover_badge.dart';
import 'library_mark_actions.dart';

enum MarkLook {
  /// On a row cover: the whole cover is the 48 dp target.
  cover,

  /// On the big cover of an album or playlist page: the badge is the target.
  header,

  /// A button of its own (the player).
  button,
}

/// The one «+»/check mark (270.11): outline «+», saving, outline check (streaming), filled check (on the
/// device), error. [subjects] is one song, or every song of a collection.
class LibraryMark extends ConsumerWidget {
  const LibraryMark({
    super.key,
    required this.subjects,
    this.child,
    this.look = MarkLook.cover,
    this.quiet = false,
    this.readOnly = false,
    this.matching,
    this.coverMargin = 0,
  });

  final List<MarkSubject> subjects;

  /// Songs of the collection are still being looked up: the «+» waits for them ([toggle] starts and stops the
  /// wait); [done] is the part looked up while waiting, null while not.
  final ({double? done, VoidCallback toggle})? matching;

  /// The cover under the badge.
  final Widget? child;

  /// [MarkLook.cover]: the space between [child]'s edge and the picture in it; the badge sits on the picture.
  final double coverMargin;
  final MarkLook look;

  /// Library lists, where every row is saved: a smaller, muted check.
  final bool quiet;

  /// A mark without action (mini player).
  final bool readOnly;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // The same song twice in a playlist is one song.
    final subjects = {for (final s in this.subjects) s.id: s}.values.toList();
    final matching = this.matching;
    if (subjects.isEmpty && matching == null) return child ?? const SizedBox.shrink();
    final l = context.l10n;
    final (:state, :have, :progress) = matching == null
        ? ref.watch(markSourcesProvider.select((m) => _collectionState(m, subjects)))
        : (state: matching.done == null ? MarkState.add : MarkState.saving, have: 0, progress: matching.done);
    final partial = state == MarkState.add && have > 0;
    // A download says how far it is.
    final percent = state == MarkState.saving ? progress : null;
    final label = matching?.done != null ? l.markWaitingStop((percent! * 100).round()) : switch (state) {
      MarkState.add => partial ? l.markAddRest(subjects.length - have) : l.addToLibrary,
      MarkState.saving => percent == null ? l.markSaving : l.downloadBarProgress((percent * 100).round()),
      MarkState.saved => l.markSaved,
      MarkState.downloaded => l.markOnDevice,
      MarkState.userFile => l.markUserFile,
      MarkState.error => l.markError,
    };
    void tap() {
      final m = ref.read(markSourcesProvider);
      final states = [for (final s in subjects) (s, markStateOf(m, s))];
      if (state == MarkState.add || state == MarkState.error) {
        fireAndLog(
          saveToLibraryMark(
            context,
            [for (final (s, st) in states) if (st == MarkState.add || st == MarkState.error) s],
            collection: look == MarkLook.header || subjects.length > 1,
          ),
          'library mark save',
        );
      } else {
        fireAndLog(
          removeFromLibraryMark(context, [for (final (s, st) in states) if (st != MarkState.userFile) s]),
          'library mark remove',
        );
      }
    }

    final VoidCallback? onTap =
        matching?.toggle ?? (readOnly || state == MarkState.saving || state == MarkState.userFile ? null : tap);
    // While it works a tap does nothing: it must not reach the cover or the row under the mark.
    final VoidCallback? absorbed = onTap ?? (!readOnly && state == MarkState.saving ? () {} : null);
    final muted = quiet && (state == MarkState.saved || state == MarkState.downloaded || state == MarkState.userFile);
    final size = switch (look) {
      MarkLook.cover => muted ? CcDims.gap18 : CcDims.gap20,
      MarkLook.header => CcDims.gap32,
      MarkLook.button => CcDims.gap24,
    };
    final glyph = _Glyph(state: state, size: size, muted: muted, progress: partial ? have / subjects.length : percent);

    Widget node({Widget? child}) => Semantics(
      container: true,
      button: onTap != null,
      label: label,
      onTap: onTap,
      excludeSemantics: true,
      child: child,
    );
    // Tap only: a long press stays with the cover (preview) and the row (selection).
    // Always there: a changing tree would remount the cover under it.
    Widget tappable(Widget child) => GestureDetector(
      behavior: absorbed == null ? HitTestBehavior.deferToChild : HitTestBehavior.opaque,
      excludeFromSemantics: true,
      onTap: absorbed,
      child: child,
    );
    Widget hint(Widget child) => Tooltip(message: label, child: tappable(child));

    final cover = child;
    switch (look) {
      case MarkLook.button:
        return node(child: hint(SizedBox.square(dimension: CcDims.gap48, child: Center(child: glyph))));
      case MarkLook.header:
        return Stack(
          children: [
            ?cover,
            Positioned(right: 0, bottom: 0, child: node(child: hint(HeaderBadge(child: glyph)))),
          ],
        );
      case MarkLook.cover:
        final box = muted ? CcDims.gap20 : CcDims.gap24;
        // A ring in progress is the only badge that needs widgets.
        final still = glyph.progress == null && (state != MarkState.saving || MediaQuery.disableAnimationsOf(context));
        final painter = !still
            ? null
            : CoverBadgePainter(
                icon: _icon(state),
                color: state == MarkState.error ? context.cc.error : muted ? context.cc.textMuted : context.cc.text,
                fill: context.cc.bg,
                size: size,
                box: box,
                direction: Directionality.of(context),
                margin: coverMargin,
              );
        final stack = Stack(
          clipBehavior: Clip.none,
          children: [
            // Always there: a changing tree would remount the cover under it.
            CustomPaint(foregroundPainter: painter, child: cover ?? const SizedBox.expand()),
            if (!still)
              PositionedDirectional(
                end: coverMargin - CcDims.gap4,
                bottom: coverMargin - CcDims.gap4,
                child: IgnorePointer(
                  child: Container(
                    width: box,
                    height: box,
                    decoration: BoxDecoration(shape: BoxShape.circle, color: context.cc.bg),
                    alignment: Alignment.center,
                    child: glyph,
                  ),
                ),
              ),
            // A node of its own over the cover, which keeps what it says itself («In riproduzione»).
            Positioned.fill(child: node()),
          ],
        );
        return tappable(stack);
    }
  }
}

/// The one state a whole collection shows, how many of its songs are in, and how far a download is.
({MarkState state, int have, double? progress}) _collectionState(MarkSources m, List<MarkSubject> subjects) {
  var have = 0, saving = false, error = false, saved = false, allUserFiles = true;
  double? progress;
  for (final s in subjects) {
    final st = markStateOf(m, s);
    if (st == MarkState.saved || st == MarkState.downloaded || st == MarkState.userFile) have++;
    if (st != MarkState.userFile) allUserFiles = false;
    saved = saved || st == MarkState.saved;
    error = error || st == MarkState.error;
    if (st != MarkState.saving) continue;
    saving = true;
    for (final k in s.keys) {
      final d = m.downloads[k];
      if (d?.status == DownloadStatus.downloading) progress ??= d!.progress;
    }
  }
  final state = saving
      ? MarkState.saving
      : have < subjects.length
      ? (error ? MarkState.error : MarkState.add)
      : allUserFiles
      ? MarkState.userFile
      : saved
      ? MarkState.saved
      : MarkState.downloaded;
  return (state: state, have: have, progress: progress);
}

/// The mark of a library or queue row: [child] alone for what has none (episodes, radios).
class TrackMark extends ConsumerWidget {
  const TrackMark({
    super.key,
    required this.track,
    this.child,
    this.look = MarkLook.cover,
    this.quiet = false,
    this.readOnly = false,
    this.add,
    this.coverMargin = 0,
  });

  final Track track;
  final Widget? child;
  final MarkLook look;
  final bool quiet, readOnly;
  final Future<bool?> Function()? add;
  final double coverMargin;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final entry = track.queueId.isOnline
        ? ref.watch(onlineEntriesProvider.select((e) => e?[QueueId(track.id)]?.result))
        : null;
    final subject = MarkSubject.of(track, entry: entry, add: add);
    if (subject == null) return child ?? const SizedBox.shrink();
    return LibraryMark(subjects: [subject], look: look, quiet: quiet, readOnly: readOnly, coverMargin: coverMargin, child: child);
  }
}

class _Glyph extends StatelessWidget {
  const _Glyph({required this.state, required this.size, required this.muted, this.progress});

  final MarkState state;
  final double size;
  final bool muted;

  /// Part of a collection already saved.
  final double? progress;

  @override
  Widget build(BuildContext context) {
    final cc = context.cc;
    final color = muted ? cc.textMuted : cc.text;
    if (progress case final p?) {
      final saving = state == MarkState.saving;
      return SizedBox.square(
        dimension: size,
        child: Stack(
          alignment: Alignment.center,
          children: [
            SizedBox.square(
              dimension: size - CcDims.gap4,
              child: CircularProgressIndicator(value: p, strokeWidth: 2.5, color: color, backgroundColor: cc.surface3),
            ),
            if (!saving) Icon(Icons.add_rounded, size: size - CcDims.gap8, color: color),
          ],
        ),
      );
    }
    if (state == MarkState.saving && !MediaQuery.disableAnimationsOf(context)) {
      return SizedBox.square(
        dimension: size - CcDims.gap4,
        child: CircularProgressIndicator(strokeWidth: 2.5, color: color),
      );
    }
    return Icon(_icon(state), size: size, color: state == MarkState.error ? cc.error : color);
  }
}

IconData _icon(MarkState state) => switch (state) {
  MarkState.add => Icons.add_circle_outline_rounded,
  MarkState.saving => Icons.hourglass_empty_rounded,
  MarkState.saved => Icons.check_circle_outline_rounded,
  MarkState.downloaded || MarkState.userFile => Icons.check_circle_rounded,
  MarkState.error => Icons.error_rounded,
};
