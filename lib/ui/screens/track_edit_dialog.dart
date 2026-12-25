import 'dart:math' as math;

import '../../core/app_log.dart';
import 'package:material_ui/material_ui.dart';
import '../theme/tokens.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/text/format_utils.dart';
import '../../core/text/trim_time.dart';
import 'package:drift/drift.dart' show Value;
import '../../data/db/app_database.dart';
import '../../data/repositories/track_kinds.dart' show kEpisodeKind;
import '../../data/repositories/track_trim.dart';
import '../../l10n/app_localizations.dart';
import '../../l10n/l10n_ext.dart';
import '../../providers/library_providers.dart';
import '../../providers/settings_providers.dart';
import '../../providers/track_ops.dart';
import '../../services/library/track_editor.dart';
import '../../services/library/track_file_sync.dart';
import '../../providers/tag_backup_providers.dart';
import '../widgets/confirm.dart';
import '../widgets/trim_sheet.dart';
import '../widgets/tag_write_ui.dart';
import '../widgets/cc_app_bar.dart';

/// A dialog on wide screens, a full page under 600 px.
Future<void> showTrackEditDialog(BuildContext context, Track track) {
  if (MediaQuery.sizeOf(context).width < 600) {
    return Navigator.of(context, rootNavigator: true).push(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) => _TrackEditDialog(track: track, page: true),
      ),
    );
  }
  return showDialog<void>(
    context: context,
    builder: (_) => _TrackEditDialog(track: track),
  );
}

class _TrackEditDialog extends ConsumerStatefulWidget {
  const _TrackEditDialog({required this.track, this.page = false});

  final Track track;
  final bool page;

  @override
  ConsumerState<_TrackEditDialog> createState() => _TrackEditDialogState();
}

class _TrackEditDialogState extends ConsumerState<_TrackEditDialog> {
  late final _title = TextEditingController(text: widget.track.title);
  late final _artist = TextEditingController(text: widget.track.artist ?? '');
  late final _album = TextEditingController(text: widget.track.album ?? '');
  late final _albumArtist = TextEditingController(
    text: widget.track.albumArtist ?? '',
  );
  late final _year = TextEditingController(text: '${widget.track.year ?? ''}');
  late final _number = TextEditingController(
    text: '${widget.track.trackNumber ?? ''}',
  );
  late final _genre = TextEditingController(text: widget.track.genre ?? '');
  late final _start = TextEditingController(text: _trimText(widget.track.trimStartMs));
  late final _end = TextEditingController(text: _trimText(widget.track.trimEndMs));
  bool _titleEmpty = false;
  // What the row holds now (the widget's snapshot goes stale after «Ripristina intero»).
  late int? _savedStart = widget.track.trimStartMs, _savedEnd = widget.track.trimEndMs;
  String? _startError, _endError;

  static String _trimText(int? ms) => ms == null ? '' : formatTrimTime(ms);

  /// Episodes and not-yet-saved online songs have no trim (R-384).
  bool get _trimmable => widget.track.kind != kEpisodeKind && widget.track.id > 0;

  @override
  void dispose() {
    for (final c in [
      _title,
      _artist,
      _album,
      _albumArtist,
      _year,
      _number,
      _genre,
      _start,
      _end,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  /// Saves Inizio/Fine; false (errors shown on the fields, nothing written) when they are refused (R-383, R-384).
  Future<bool> _saveTrim() async {
    final l = context.l10n;
    final t = widget.track;
    int? parse(String text) => text.trim().isEmpty ? null : parseTrimTime(text);
    var s = parse(_start.text), e = parse(_end.text);
    final badS = _start.text.trim().isNotEmpty && s == null, badE = _end.text.trim().isNotEmpty && e == null;
    if (badS || badE) {
      setState(() {
        _startError = badS ? l.trimErrFormat : null;
        _endError = badE ? l.trimErrFormat : null;
      });
      return false;
    }
    // Start 0 and an end at the file's length trim nothing.
    if (s == 0) s = null;
    if (e != null && e == t.durationMs) e = null;
    if (s == _savedStart && e == _savedEnd) return true;
    final err = await ref.read(trackOpsProvider).setTrim(t.id, s, e);
    if (err == null) {
      _savedStart = s;
      _savedEnd = e;
    }
    if (err == TrimError.notFound) AppLog.w('trim: track ${t.id} is gone'); // nothing left to trim
    if (err == null || err == TrimError.notFound || !mounted) return true;
    final msg = switch (err) {
      TrimError.negative => l.trimErrNegative,
      TrimError.pastEnd => l.trimErrPastEnd(formatDuration(t.durationMs)),
      TrimError.tooShort => l.trimErrTooShort,
      TrimError.episode => l.trimErrEpisode,
      TrimError.notFound => '',
    };
    // The error goes on the field that causes it: a point past the end, else the end (or the start when it is alone).
    final onStart = err == TrimError.pastEnd ? (s ?? 0) > t.durationMs : e == null;
    setState(() {
      _startError = onStart ? msg : null;
      _endError = onStart ? null : msg;
    });
    return false;
  }

  /// The sheet starts from what is typed (a field that is not a time keeps the saved point) and saves on its own:
  /// the fields take what it stored, and stay as typed when it saved nothing.
  Future<void> _openEditor() async {
    final id = widget.track.id;
    final dur = widget.track.durationMs;
    int? typed(TextEditingController c, int? saved) {
      if (c.text.trim().isEmpty) return null;
      final ms = parseTrimTime(c.text);
      return ms == null ? saved : math.min(ms, dur);
    }

    await showTrimSheet(
      context,
      widget.track.copyWith(trimStartMs: Value(typed(_start, _savedStart)), trimEndMs: Value(typed(_end, _savedEnd))),
    );
    if (!mounted) return;
    final rows = await ref.read(trackOpsProvider).byIds([id]);
    if (rows.isEmpty || !mounted) return;
    final t = rows.first;
    if (t.trimStartMs == _savedStart && t.trimEndMs == _savedEnd) return;
    _savedStart = t.trimStartMs;
    _savedEnd = t.trimEndMs;
    setState(() {
      _start.text = _trimText(t.trimStartMs);
      _end.text = _trimText(t.trimEndMs);
      _startError = _endError = null;
    });
  }

  Future<void> _restoreWhole() async {
    await ref.read(trackOpsProvider).clearTrim([widget.track.id]);
    _savedStart = _savedEnd = null;
    if (!mounted) return;
    setState(() {
      _start.clear();
      _end.clear();
      _startError = _endError = null;
    });
  }

  Future<void> _save() async {
    if (_title.text.trim().isEmpty) {
      setState(() => _titleEmpty = true);
      return;
    }
    if (_trimmable && !await _saveTrim() || !mounted) return;
    final editor = ref.read(trackEditorProvider);
    final messenger = ScaffoldMessenger.of(context);
    final l = context.l10n;
    final edit = TrackEdit(
      title: _title.text,
      artist: _artist.text,
      album: _album.text,
      albumArtist: _albumArtist.text,
      year: int.tryParse(_year.text.trim()),
      trackNumber: int.tryParse(_number.text.trim()),
      genre: _genre.text,
    );
    await editor.save(widget.track, edit);
    // A file that cannot be rewritten is skipped; the library edit stands.
    final blocked = await ref.read(
      tagWritableProvider(widget.track.path).future,
    );
    final outcome = blocked != null
        ? TagFileOutcome.none
        : await editor.writeToFiles([widget.track], (_) => edit.toChanges());
    showTagFileOutcome(messenger, l, outcome);
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _restore() async {
    final l = context.l10n;
    final ok = await showConfirm(
      context,
      title: l.confirmRestoreTitle,
      body: l.confirmRestoreBody,
      confirmLabel: l.restoreFromFile,
    );
    if (!ok || !mounted) return;
    await ref.read(trackEditorProvider).restoreFromFile(widget.track);
    if (mounted) Navigator.of(context).pop();
  }

  Widget _field(
    TextEditingController c,
    String label, {
    bool number = false,
    String? error,
    ValueChanged<String>? onChanged,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: CcDims.gap12),
    child: TextField(
      controller: c,
      onChanged: onChanged,
      keyboardType: number ? TextInputType.number : null,
      // 56 dp fields whose floating label clears the border (F-1418).
      decoration: InputDecoration(
        labelText: label,
        errorText: error,
        isDense: false,
        constraints: const BoxConstraints(minHeight: 56),
        contentPadding: const EdgeInsets.symmetric(horizontal: CcDims.gap16, vertical: CcDims.gap16),
      ),
    ),
  );

  /// Inizio/Fine (m:ss, tenths optional), the played length and «Ripristina intero».
  List<Widget> _trimSection(AppLocalizations l) {
    int? parse(String text) => parseTrimTime(text);
    final s = _start.text.trim().isEmpty ? 0 : parse(_start.text);
    final e = _end.text.trim().isEmpty ? widget.track.durationMs : parse(_end.text);
    final played = s == null || e == null || e <= s ? null : formatDuration(e - s);
    final hasTrim = _start.text.trim().isNotEmpty || _end.text.trim().isNotEmpty;
    void changed(String _) => setState(() => _startError = _endError = null);
    return [
      Padding(
        padding: const EdgeInsets.only(top: CcDims.gap8, bottom: CcDims.gap12),
        child: Align(
          alignment: Alignment.centerLeft,
          child: Semantics(
            header: true,
            child: Text(l.trimSection, style: Theme.of(context).textTheme.titleSmall?.copyWith(color: context.cc.accentText)),
          ),
        ),
      ),
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: _field(_start, l.trimStart, error: _startError, onChanged: changed)),
          const SizedBox(width: CcDims.gap12),
          Expanded(child: _field(_end, l.trimEnd, error: _endError, onChanged: changed)),
        ],
      ),
      if (played != null)
        Align(
          alignment: Alignment.centerLeft,
          child: Text(
            l.trimHelp(played),
            style: Theme.of(context).textTheme.bodySmall?.copyWith(color: context.cc.textMuted),
          ),
        ),
      Wrap(
        children: [
          if (widget.track.durationMs > 0)
            TextButton.icon(
              onPressed: _openEditor,
              icon: const Icon(Icons.content_cut_rounded),
              label: Text(l.trimOpenEditor),
            ),
          if (hasTrim) TextButton(onPressed: _restoreWhole, child: Text(l.trimRestoreWhole)),
        ],
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final form = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _field(
          _title,
          l.fieldTitle,
          error: _titleEmpty ? l.titleRequired : null,
        ),
        _field(_artist, l.fieldArtist),
        _field(_album, l.fieldAlbum),
        _field(_albumArtist, l.fieldAlbumArtist),
        Row(
          children: [
            Expanded(child: _field(_year, l.fieldYear, number: true)),
            const SizedBox(width: CcDims.gap12),
            Expanded(child: _field(_number, l.fieldTrackNumber, number: true)),
          ],
        ),
        _field(_genre, l.fieldGenre),
        if (_trimmable) ..._trimSection(l),
        if (!ref.watch(settingsProvider.select((s) => s.writeTagsToFiles)))
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              l.tagsLibraryOnly,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(color: context.cc.textMuted),
            ),
          ),
        AlsoInFileTile(path: widget.track.path),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton(
            onPressed: _restore,
            child: Text(l.restoreFromFile),
          ),
        ),
      ],
    );
    if (widget.page) {
      return Scaffold(
        appBar: CcAppBar(
          title: l.editInfo,
          actions: [TextButton(onPressed: _save, child: Text(l.save))],
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(CcDims.gap16),
          child: form,
        ),
      );
    }
    return AlertDialog(
      title: Text(l.editInfo),
      insetPadding: const EdgeInsets.symmetric(horizontal: CcDims.gap16, vertical: CcDims.gap24),
      content: SizedBox(width: double.maxFinite, child: SingleChildScrollView(child: form)),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l.cancel),
        ),
        FilledButton(onPressed: _save, child: Text(l.save)),
      ],
    );
  }
}
