import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/audio/queue_id.dart';
import '../../core/fire_and_log.dart';
import '../../data/db/app_database.dart' show Track;
import '../../data/repositories/track_kinds.dart' show TrackQueueId;
import '../../l10n/l10n_ext.dart';
import '../../providers/library_mark_providers.dart';
import '../../providers/player_streams.dart' show onlineEntriesProvider;
import '../../providers/youtube_providers.dart' show downloadsProvider;
import '../../services/online/ytdlp/download_queue.dart';
import '../theme/tokens.dart';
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
  });

  final List<MarkSubject> subjects;

  /// The cover under the badge.
  final Widget? child;
  final MarkLook look;

  /// Library lists, where every row is saved: a smaller, muted check.
  final bool quiet;

  /// A mark without action (mini player).
  final bool readOnly;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (subjects.isEmpty) return child ?? const SizedBox.shrink();
    final l = context.l10n;
    final states = [for (final s in subjects) watchMarkState(ref, s)];
    final have = states.where((s) => s == MarkState.saved || s == MarkState.downloaded || s == MarkState.userFile).length;
    final state = states.contains(MarkState.saving)
        ? MarkState.saving
        : have < states.length
        ? (states.contains(MarkState.error) ? MarkState.error : MarkState.add)
        : states.every((s) => s == MarkState.userFile)
        ? MarkState.userFile
        : states.contains(MarkState.saved)
        ? MarkState.saved
        : MarkState.downloaded;
    final partial = state == MarkState.add && have > 0;
    // A download says how far it is.
    final percent = state != MarkState.saving
        ? null
        : ref.watch(downloadsProvider.select((d) => _progress(d, [for (final s in subjects) ...s.keys])));
    final label = switch (state) {
      MarkState.add => partial ? l.markAddRest(states.length - have) : l.addToLibrary,
      MarkState.saving => percent == null ? l.markSaving : l.downloadBarProgress((percent * 100).round()),
      MarkState.saved => l.markSaved,
      MarkState.downloaded => l.markOnDevice,
      MarkState.userFile => l.markUserFile,
      MarkState.error => l.markError,
    };
    final VoidCallback? onTap = readOnly || state == MarkState.saving || state == MarkState.userFile
        ? null
        : () {
            if (state == MarkState.add || state == MarkState.error) {
              fireAndLog(
                saveToLibraryMark(context, [
                  for (var i = 0; i < states.length; i++)
                    if (states[i] == MarkState.add || states[i] == MarkState.error) subjects[i],
                ]),
                'library mark save',
              );
            } else {
              fireAndLog(
                removeFromLibraryMark(context, [
                  for (var i = 0; i < states.length; i++)
                    if (states[i] != MarkState.userFile) subjects[i],
                ]),
                'library mark remove',
              );
            }
          };
    final muted = quiet && (state == MarkState.saved || state == MarkState.downloaded || state == MarkState.userFile);
    final size = switch (look) {
      MarkLook.cover => muted ? CcDims.gap18 : CcDims.gap20,
      MarkLook.header => CcDims.gap32,
      MarkLook.button => CcDims.gap24,
    };
    final glyph = _Glyph(state: state, size: size, muted: muted, progress: partial ? have / states.length : percent);


    Widget node({Widget? child}) => Semantics(
      container: true,
      button: onTap != null,
      label: label,
      onTap: onTap,
      excludeSemantics: true,
      child: child,
    );
    // Tap only: a long press stays with the cover (preview) and the row (selection).
    Widget tappable(Widget child) => onTap == null
        ? child
        : GestureDetector(behavior: HitTestBehavior.opaque, excludeFromSemantics: true, onTap: onTap, child: child);
    Widget hint(Widget child) => Tooltip(message: label, child: tappable(child));

    Widget badge(double box) => Container(
      width: box,
      height: box,
      decoration: BoxDecoration(shape: BoxShape.circle, color: context.cc.bg),
      alignment: Alignment.center,
      child: glyph,
    );

    final cover = child;
    switch (look) {
      case MarkLook.button:
        return node(child: hint(SizedBox.square(dimension: CcDims.gap48, child: Center(child: glyph))));
      case MarkLook.header:
        return Stack(
          children: [
            ?cover,
            Positioned(right: 0, bottom: 0, child: node(child: hint(badge(CcDims.gap48)))),
          ],
        );
      case MarkLook.cover:
        final stack = Stack(
          clipBehavior: Clip.none,
          children: [
            ?cover,
            PositionedDirectional(
              end: -CcDims.gap4,
              bottom: -CcDims.gap4,
              child: IgnorePointer(child: badge(muted ? CcDims.gap20 : CcDims.gap24)),
            ),
            // A node of its own over the cover, which keeps what it says itself («In riproduzione»).
            Positioned.fill(child: node()),
          ],
        );
        return tappable(stack);
    }
  }
}

double? _progress(List<DownloadItem> all, List<String> keys) {
  final item = all.where((d) => keys.contains(d.result.indexKey)).lastOrNull;
  return item?.status == DownloadStatus.downloading ? item!.progress : null;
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
  });

  final Track track;
  final Widget? child;
  final MarkLook look;
  final bool quiet, readOnly;
  final Future<bool?> Function()? add;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final entry = track.queueId.isOnline
        ? ref.watch(onlineEntriesProvider.select((e) => e?[QueueId(track.id)]?.result))
        : null;
    final subject = MarkSubject.of(track, entry: entry, add: add);
    if (subject == null) return child ?? const SizedBox.shrink();
    return LibraryMark(subjects: [subject], look: look, quiet: quiet, readOnly: readOnly, child: child);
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
    return Icon(
      switch (state) {
        MarkState.add => Icons.add_circle_outline_rounded,
        MarkState.saving => Icons.hourglass_empty_rounded,
        MarkState.saved => Icons.check_circle_outline_rounded,
        MarkState.downloaded || MarkState.userFile => Icons.check_circle_rounded,
        MarkState.error => Icons.error_rounded,
      },
      size: size,
      color: state == MarkState.error ? cc.error : color,
    );
  }
}
