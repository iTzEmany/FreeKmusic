import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

import '../../../core/app_log.dart';
import '../../../core/constants.dart';
import '../../../core/file_portal.dart';
import '../../../core/platform.dart';
import '../../../l10n/l10n_ext.dart';
import '../../../providers/exportify_providers.dart';
import '../../../services/import/exportify_reader.dart'
    show CsvTooLargeException;
import '../../../services/import/playlist_reader.dart'
    show supportedPlaylistExtensions;
import '../../../services/import/read_import_file.dart';
import '../../shell/shell_nav.dart';
import '../../theme/tokens.dart';
import '../../widgets/cc_app_bar.dart';
import '../../widgets/page_frame.dart';
import '../../widgets/section_header.dart';
import '../../widgets/show_msg.dart';

/// Lets the user pick a playlist file and explains where to get one
/// (exportify.net). Pops with the parsed playlist, an [ExportifyZipResult] for
/// a ZIP, or null on back.
class ImportIntroPage extends ConsumerStatefulWidget {
  const ImportIntroPage({super.key, this.portalMissing = filePortalMissing});

  /// Test seam: the real check runs a host process.
  final Future<bool> Function() portalMissing;

  static Future<Object?> show(BuildContext context, WidgetRef ref) =>
      ShellNav.openOnTop<Object>(context, ref, const ImportIntroPage());

  @override
  ConsumerState<ImportIntroPage> createState() => _ImportIntroPageState();
}

class _ImportIntroPageState extends ConsumerState<ImportIntroPage> {
  bool _busy = false;
  String? _error;

  /// Desktop pickers open in Downloads, where the browser leaves the CSV.
  Future<String?> _startDir() async {
    if (!isDesktop) return null;
    try {
      return (await getDownloadsDirectory())?.path;
    } on Object catch (e, st) {
      AppLog.w('downloads folder unknown', e, st);
      return null;
    }
  }

  Future<void> _pick() async {
    final l = context.l10n;
    setState(() {
      _busy = true;
      _error = null;
    });
    String? error;
    try {
      if (await widget.portalMissing()) {
        error = l.csvImportNoPortal;
      } else {
        // Some Android file pickers hide .csv behind a MIME filter, so there
        // the whole list is shown and the content is validated instead.
        final files = await FilePicker.pickFiles(
          dialogTitle: l.csvImportPick,
          initialDirectory: await _startDir(),
          type: isAndroid ? FileType.any : FileType.custom,
          allowedExtensions: isAndroid
              ? null
              : [...supportedPlaylistExtensions, 'zip'],
        );
        final path = files.isEmpty ? null : files.first.path;
        if (path == null) {
          if (files.isNotEmpty) error = l.csvImportReadFailed;
        } else {
          final picked = await readImportPath(path);
          // Back pressed while reading: the page is leaving, pop nothing else.
          if (!mounted || ModalRoute.of(context)?.isActive != true) return;
          Navigator.of(context).pop(picked);
          return;
        }
      }
    } on CsvTooLargeException catch (e, st) {
      AppLog.w('CSV too large', e, st);
      error = l.csvImportTooBig;
    } on FormatException catch (e, st) {
      AppLog.w('not an Exportify file', e, st);
      error = l.csvImportNotExportify;
    } on Object catch (e, st) {
      AppLog.w('could not read the CSV', e, st);
      error = l.csvImportReadFailed;
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = error;
    });
  }

  Future<void> _copy() async {
    final text = context.l10n.csvImportCopied;
    await Clipboard.setData(const ClipboardData(text: exportifyAddress));
    if (!mounted) return;
    showMsg(context, text);
  }

  Future<void> _openExportify() async {
    final failed = context.l10n.csvImportOpenFailed;
    if (await openExportify(ref)) return;
    if (!mounted) return;
    showMsg(context, failed);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context).textTheme;
    final muted = context.cc.textMuted;
    return Scaffold(
      appBar: CcAppBar(contentWidth: CcDims.listWidth, title: l.csvImportIntroTitle),
      body: SafeArea(
        child: PageFrame.list(
          child: ListView(
            padding: const EdgeInsets.symmetric(vertical: CcDims.gap8),
            children: [
              _fileCard(context),
              SectionHeader(l.importFromSpotify),
              _spotifyCard(context),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: CcDims.margin,
                  vertical: CcDims.gap8,
                ),
                child: Text(
                  kEnableYoutube ? l.csvImportNote : l.csvImportNoteOffline,
                  style: theme.bodySmall?.copyWith(color: muted),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _fileCard(BuildContext context) {
    final l = context.l10n;
    final cc = context.cc;
    final theme = Theme.of(context).textTheme;
    return _Card(
      children: [
        Semantics(
          header: true,
          child: Text(l.importHaveFile, style: theme.titleMedium),
        ),
        const SizedBox(height: CcDims.gap4),
        Text(
          l.importFormats,
          style: theme.bodyMedium?.copyWith(color: cc.textMuted),
        ),
        const SizedBox(height: CcDims.gap12),
        FilledButton.icon(
          style: FilledButton.styleFrom(minimumSize: const Size(0, 48)),
          onPressed: _busy ? null : _pick,
          icon: _busy
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.folder_open_rounded),
          label: Text(_busy ? l.importReading : l.csvImportPick),
        ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(top: CcDims.gap12),
            child: Semantics(
              liveRegion: true,
              container: true,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.error_outline_rounded, size: 18, color: cc.error),
                  const SizedBox(width: CcDims.gap8),
                  Expanded(
                    child: Text(
                      _error!,
                      style: theme.bodyMedium?.copyWith(color: cc.error),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _spotifyCard(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context).textTheme;
    final steps = [
      l.csvImportStep1,
      l.csvImportStep2,
      l.csvImportStepExport,
    ];
    return _Card(
      children: [
        for (var i = 0; i < steps.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: CcDims.gap12),
            child: MergeSemantics(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ConstrainedBox(
                    constraints: const BoxConstraints(minWidth: 24),
                    child: Text(
                      '${i + 1}',
                      style: theme.bodyMedium?.copyWith(
                        color: context.cc.accentSoft,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: CcDims.gap4),
                  Expanded(child: Text(steps[i], style: theme.bodyMedium)),
                ],
              ),
            ),
          ),
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(minimumSize: const Size(0, 48)),
          onPressed: _openExportify,
          icon: const Icon(Icons.open_in_new_rounded, size: 18),
          label: Text(l.csvImportOpenExportify),
        ),
        Center(
          child: TextButton(
            onPressed: _copy,
            child: Text(l.csvImportCopy),
          ),
        ),
      ],
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(
      horizontal: CcDims.margin,
      vertical: CcDims.gap4,
    ),
    child: Material(
      color: context.cc.surface1,
      borderRadius: BorderRadius.circular(CcDims.rCard),
      child: Padding(
        padding: const EdgeInsets.all(CcDims.gap16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: children,
        ),
      ),
    ),
  );
}
