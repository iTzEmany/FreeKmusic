import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/app_log.dart';
import '../../../core/text/format_utils.dart';
import '../../../data/db/app_database.dart';
import '../../../data/repositories/import_repository.dart';
import '../../../l10n/l10n_ext.dart';
import '../../../providers/import_labels.dart';
import '../../../providers/import_providers.dart';
import '../../../services/export/save_file.dart';
import '../../../services/import/import_candidate.dart';
import '../../../services/import/import_options.dart' show ImportNote;
import '../../../services/import/import_outcome.dart';
import '../../theme/tokens.dart';
import '../../widgets/action_catalog.dart';
import '../../widgets/async_body.dart';
import '../../widgets/cc_app_bar.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/net_thumbnail.dart';
import '../../widgets/page_frame.dart';
import '../../widgets/show_msg.dart';
import 'import_manual_search_sheet.dart';
import 'import_match.dart';

/// «Da sistemare»: the songs of an import that need the user, one card each
/// (to choose, not found, errors), over all its blocks.
class ImportReviewScreen extends ConsumerWidget {
  const ImportReviewScreen({super.key, required this.importId});

  /// Any block of the import.
  final int importId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final found = ref.watch(importItemsProvider(importId));
    final items = ref.watch(importChainItemsProvider(importId)) ?? found.value ?? const [];
    List<PlaylistImportItem> of(ImportItemStatus s) => [
      for (final i in items)
        if (i.state == s) i,
    ];
    final review = of(ImportItemStatus.review);
    final missing = of(ImportItemStatus.notFound);
    final failed = of(ImportItemStatus.failed);
    final rows = [...review, ...missing, ...failed];
    // A cancelled block is never searched again.
    final retriable = {
      for (final id in {for (final i in [...missing, ...failed]) i.importId})
        if (ref.watch(importByIdProvider(id)).value case final b? when b.state != ImportStatus.cancelled) id,
    };
    final status = '${l.importReviewStatus(rows.length)}: ${[
      if (review.isNotEmpty) l.importReviewChoose(review.length),
      if (missing.isNotEmpty) l.importReviewMissing(missing.length),
      if (failed.isNotEmpty) l.importReviewErrors(failed.length),
    ].join(', ')}';

    return Scaffold(
      appBar: CcAppBar(
        contentWidth: CcDims.listWidth,
        title: l.csvImportReviewTitle,
        actions: [
          IconButton(
            tooltip: l.csvImportExport,
            icon: Icon(CatalogAction.export.icon),
            onPressed: items.isEmpty ? null : () => _exportOutcome(context, items),
          ),
        ],
      ),
      body: AsyncBody(
        value: found,
        onRetry: () => ref.invalidate(importItemsProvider(importId)),
        data: (_) => rows.isEmpty
          ? EmptyState(
              icon: Icons.check_circle_outline_rounded,
              message: l.csvImportNothing,
            )
          : PageFrame.list(
            child: ListView.builder(
              // One lazy entry per song: only visible cards are built (F-401).
              itemCount: rows.length + 1,
              padding: const EdgeInsets.only(bottom: CcDims.gap24).withDock(context),
              itemBuilder: (_, n) {
                if (n > 0) {
                  final it = rows[n - 1];
                  return _SongCard(it, key: ValueKey((it.importId, it.rowIndex)));
                }
                return Padding(
                  padding: const EdgeInsets.fromLTRB(CcDims.margin, CcDims.gap4, CcDims.margin, CcDims.gap8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Semantics(
                        liveRegion: true,
                        child: Text(status, style: Theme.of(context).textTheme.titleMedium),
                      ),
                      if (retriable.isNotEmpty) ...[
                        const SizedBox(height: CcDims.gap8),
                        _RetryAll(retriable),
                      ],
                    ],
                  ),
                );
              },
            ),
          ),
      ),
    );
  }
}

class _RetryAll extends ConsumerStatefulWidget {
  const _RetryAll(this.blocks);

  final Set<int> blocks;

  @override
  ConsumerState<_RetryAll> createState() => _RetryAllState();
}

class _RetryAllState extends ConsumerState<_RetryAll> {
  bool _busy = false;

  Future<void> _retry() async {
    if (_busy) return;
    _busy = true;
    final svc = ref.read(playlistImportServiceProvider);
    final ids = widget.blocks.toList();
    try {
      // Read again: a block may have been cancelled since the page was drawn.
      for (final b in await svc.chainOf(ids.first)) {
        if (ids.contains(b.id) && b.state != ImportStatus.cancelled) await svc.retry(b.id);
      }
    } on Object catch (e, st) {
      AppLog.w('import retry all failed', e, st);
      if (mounted) showMsg(context, context.l10n.csvImportStartFailed);
    } finally {
      _busy = false;
    }
  }

  @override
  Widget build(BuildContext context) => FilledButton.icon(
    onPressed: _retry,
    icon: const Icon(Icons.sync_rounded),
    label: Text(context.l10n.csvImportRetryAll),
  );
}

Future<void> _exportOutcome(
  BuildContext context,
  List<PlaylistImportItem> items,
) async {
  final l = context.l10n;
  final csv = importOutcomeCsv(
    items,
    status: (s) => importStatusLabel(l, s),
    note: (c) => importNoteLabel(l, c),
    header: [
      l.csvOutHeaderRow,
      l.csvOutHeaderTitle,
      l.csvOutHeaderArtists,
      l.csvOutHeaderAlbum,
      l.csvOutHeaderDuration,
      l.csvOutHeaderIsrc,
      l.csvOutHeaderStatus,
      l.csvOutHeaderNote,
      l.csvOutHeaderVideo,
      l.csvOutHeaderScore,
    ],
  );
  final saved = await saveBytes(
    'import-result.csv',
    Uint8List.fromList(utf8.encode('\uFEFF$csv')),
    mimeType: 'text/csv',
  );
  if (saved) {
    if (!context.mounted) return;
    showMsg(context, l.csvImportExported);
  }
}

/// Two candidates side by side from this card width.
const _sideBySide = 600.0;

/// One searched song: what the file asked for, what was found, what to do.
class _SongCard extends ConsumerStatefulWidget {
  const _SongCard(this.it, {super.key});

  final PlaylistImportItem it;

  @override
  ConsumerState<_SongCard> createState() => _State();
}

class _State extends ConsumerState<_SongCard> {
  /// A download was asked for: a second tap does nothing.
  bool _going = false;

  Future<void> _download(ImportCandidate c) async {
    if (_going) return;
    _going = true;
    try {
      await ref
          .read(playlistImportServiceProvider)
          .download(widget.it.importId, widget.it.rowIndex, c.toYtResult());
    } on Object catch (e, st) {
      AppLog.w('import candidate download failed', e, st);
      _going = false;
      if (mounted) showMsg(context, context.l10n.csvImportStartFailed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cc = context.cc;
    final theme = Theme.of(context).textTheme;
    final it = widget.it;
    final review = it.state == ImportItemStatus.review;
    final candidates = review ? decodeCandidates(it.candidates) : const <ImportCandidate>[];
    // «Unsure match» is what the whole page is about: only other notes are said.
    final note = it.note != null && it.note != ImportNote.lowScore
        ? importNoteLabel(l, it.note!)
        : switch (it.state) {
            ImportItemStatus.notFound => l.importNoteNoResults,
            ImportItemStatus.failed => l.importCardProblem,
            _ => null,
          };
    return MatchCard(
      padding: CcDims.gap12,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            container: true,
            header: true,
            child: Row(
              children: [
                const NetThumbnail(url: null, width: CcDims.rowCover, height: CcDims.rowCover, icon: Icons.music_note_rounded),
                const SizedBox(width: CcDims.gap12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(l.importWantedLabel, style: theme.bodySmall?.copyWith(color: cc.textMuted)),
                      Text(it.title, style: theme.titleSmall),
                      Text(
                        [it.artistList.join(', '), if (it.durationMs != null) formatDuration(it.durationMs!)].join(', '),
                        style: theme.bodySmall?.copyWith(color: cc.textMuted),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (review && it.trackId != null) _LengthNote(it),
          if (note != null)
            Padding(
              padding: const EdgeInsets.only(top: CcDims.gap8),
              child: Text(note, style: theme.bodyMedium?.copyWith(color: cc.error, fontWeight: FontWeight.w700)),
            ),
          if (candidates.isNotEmpty)
            LayoutBuilder(
              builder: (context, box) {
                final two = box.maxWidth >= _sideBySide;
                return Wrap(
                  spacing: CcDims.gap8,
                  children: [
                    for (final c in candidates)
                      SizedBox(
                        width: two ? (box.maxWidth - CcDims.gap8) / 2 : box.maxWidth,
                        child: _Candidate(it, c, () => _download(c)),
                      ),
                  ],
                );
              },
            ),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            children: [
              TextButton.icon(
                onPressed: () => ImportManualSearchSheet.show(context, importId: it.importId, row: it.toRow()),
                icon: const Icon(Icons.search_rounded),
                label: Text(l.csvImportManual, semanticsLabel: l.importManualNamed(it.title)),
              ),
              TextButton(
                onPressed: () => ref.read(playlistImportServiceProvider).skip(it.importId, it.rowIndex),
                child: Text(l.csvImportSkip, semanticsLabel: l.importSkipNamed(it.title)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Candidate extends StatelessWidget {
  const _Candidate(this.it, this.c, this.download);

  final PlaylistImportItem it;
  final ImportCandidate c;
  final VoidCallback download;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cc = context.cc;
    final theme = Theme.of(context).textTheme;
    final length = candidateLength(c);
    // At large text the button goes under the words instead of squeezing them.
    final stacked = MediaQuery.textScalerOf(context).scale(1) >= 1.3;
    final button = FilledButton.icon(
      style: FilledButton.styleFrom(
        backgroundColor: cc.surface3,
        foregroundColor: cc.text,
        padding: const EdgeInsets.symmetric(horizontal: CcDims.gap12),
      ),
      onPressed: download,
      icon: const Icon(Icons.download_rounded),
      label: Text(l.csvImportDownload, semanticsLabel: l.importDownloadNamed(c.title, length)),
    );
    final words = Row(
      children: [
        NetThumbnail(url: c.thumbnailUrl, width: CcDims.rowCover, height: CcDims.rowCover, icon: Icons.music_note_rounded),
        const SizedBox(width: CcDims.gap8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(c.title, style: theme.titleSmall),
              Text(
                [candidateChannel(l, c), if (length.isNotEmpty) length].join(', '),
                style: theme.bodySmall?.copyWith(color: cc.textMuted),
              ),
              if (matchDiff(l, it, c) case final d when d.text.isNotEmpty) MatchDiffText(d),
            ],
          ),
        ),
      ],
    );
    return Padding(
      padding: const EdgeInsets.only(top: CcDims.gap8),
      child: Material(
        color: cc.surface2,
        borderRadius: BorderRadius.circular(CcDims.rGrid),
        child: InkWell(
          borderRadius: BorderRadius.circular(CcDims.rGrid),
          // The button is the named control; the tile is a larger target for the finger.
          excludeFromSemantics: true,
          onTap: download,
          child: Padding(
            padding: const EdgeInsets.all(CcDims.gap8),
            child: stacked
                ? Column(crossAxisAlignment: CrossAxisAlignment.end, children: [words, button])
                : Row(children: [Expanded(child: words), const SizedBox(width: CcDims.gap8), button]),
          ),
        ),
      ),
    );
  }
}

/// The downloaded file is not as long as the song of the file.
class _LengthNote extends ConsumerWidget {
  const _LengthNote(this.it);

  final PlaylistImportItem it;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final t = ref.watch(importedTrackProvider(it.trackId!)).value;
    if (t == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: CcDims.gap8),
      child: Wrap(
        spacing: CcDims.gap8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Icon(Icons.warning_amber_rounded, color: context.cc.error),
          Text(l.csvImportLengthOff(formatDuration(t.durationMs), formatDuration(it.durationMs ?? 0))),
          TextButton(
            onPressed: () => ref.read(playlistImportServiceProvider).keepDownloaded(it.importId, it.rowIndex),
            child: Text(l.csvImportKeep),
          ),
        ],
      ),
    );
  }
}
