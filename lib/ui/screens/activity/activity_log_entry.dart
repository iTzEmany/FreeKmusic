
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/log_export.dart' show logHome, redactLog;
import '../../../core/platform.dart';
import '../../../l10n/app_localizations.dart';
import '../../../l10n/l10n_ext.dart';
import '../../../providers/activity_log_providers.dart';
import '../../../providers/activity_providers.dart';
import 'download_fail_text.dart';
import '../../../providers/online_providers.dart' show trackCorrectionsProvider;
import '../../../providers/share_providers.dart' show deviceNameProvider;
import '../../../services/audio/codecore_audio_handler.dart' show PlaybackFailureReason;
import '../../../services/import/playlist_import_service.dart';
import '../../../services/tags/tag_writer.dart' show TagWriteReason;
import '../../theme/tokens.dart';
import '../../widgets/tag_write_ui.dart' show tagReasonText;
import '../../widgets/playback_reason_text.dart';
import '../../../providers/import_labels.dart' show importStopText;
import '../settings/registry/settings_entry.dart' show SettingsAdvanced;
import '../settings/registry/settings_titles.dart' show settingsAdvancedTitle;
import '../../widgets/action_button.dart';
import '../now_playing/proposal_card.dart' show identLabel, recogSourceLabel;
import '../../../data/repositories/track_identity.dart' show RecogSource;

/// What a line of the Registro says, in words for a person: a short title, one
/// line of detail, numbers as chips and, for a failure, the steps to take.
class LogText {
  const LogText(
    this.title,
    this.detail, {
    this.chips = const [],
    this.how = const [],
    this.tech,
    this.cause,
    this.why,
    this.outcome = LogOutcome.done,
  });

  final String title, detail;
  final List<String> chips;
  final List<String> how;

  /// The exact message (it may name a command), only in the detail.
  final String? tech;

  /// A failed download: the short cause of the row and the sentence of the detail.
  final String? cause, why;

  /// How the line ended ([outcomeOf]).
  final LogOutcome outcome;

  LogText _ended(LogOutcome o) =>
      LogText(title, detail, chips: chips, how: how, tech: tech, cause: cause, why: why, outcome: o);
}

LogText logText(AppLocalizations l, LogEntry e) => _logText(l, e)._ended(outcomeOf(e));

/// The steps that bring yt-dlp up to date; the button exists on desktop only (Android does it itself).
List<String> _ytDlpSteps(AppLocalizations l) => [
  if (isDesktop) ...[l.logHowSettings(l.navSettings, '${l.settingsPageOnline}, ${settingsAdvancedTitle(l, SettingsAdvanced.av8)}'), l.logHowUpdate(l.ytDlpUpdate)],
];

LogText _downloadFailed(AppLocalizations l, LogEntry e, String name) {
  final fail = downloadFailText(l, e.detail, update: _ytDlpSteps(l));
  return LogText(
    l.logDlFailed,
    name,
    how: fail?.how ?? const [],
    tech: fail == null ? null : ['${e.detail!['reason']}', if (e.detail!['error'] is String) e.detail!['error'] as String].join('\n'),
    cause: fail?.cause ?? l.logNoCauseShort,
    why: fail?.cause ?? l.logNoCause,
  );
}

LogText _logText(AppLocalizations l, LogEntry e) {
  if (e.unknownKind) return LogText(l.logUnknownTitle, l.logUnknownSub);
  final i = e.item;
  if (e.revertible) return LogText(l.logCorrectionTitle, '');
  if (e.correction != null) {
    final why = TagWriteReason.values.asNameMap()[e.file];
    return LogText(
      l.logFileTitle,
      e.correction!.name,
      how: switch (why) {
        TagWriteReason.unsupported => const [],
        TagWriteReason.notFound => [l.logHowFileMissing],
        TagWriteReason.readOnly => [l.logHowFileReadOnly],
        _ => [l.logHowFileRetry],
      },
      tech: why == null ? null : tagReasonText(l, why),
    );
  }
  if (i == null) return _importText(l, e);
  final d = e.detail;
  int n(String k) => switch (d?[k]) { final int v => v, _ => 0 };
  final name = i.name ?? '';
  final songs = [if (i.total > 0) l.logChipSongs(i.total)];
  // A job with nothing special to say: its title and detail, or a plain failure.
  LogText plain(String title, String sub, [List<String> chips = const []]) =>
      e.failed
      ? LogText(l.logTaskFailed, title)
      : LogText(title, sub, chips: chips);
  if (e.progress) return LogText(l.activityImport(name, i.done, i.total), '');
  return switch (i.kind) {
    ActivityKind.download => e.failed ? _downloadFailed(l, e, name) : LogText(l.logDlDone, name),
    ActivityKind.transfer =>
      e.failed
          ? LogText(l.logTransferFailed, name)
          : LogText(l.logTransferDone, name, chips: songs),
    ActivityKind.scan =>
      e.failed
          ? LogText(l.logScanFailed, l.logFailedSub)
          : e.stopped
          ? LogText(l.logScanStopped, l.logStoppedSub, chips: [l.logChipSongsOf(i.done, i.total)])
          : LogText(l.logScanDone, i.total > 0 ? l.logScanDoneSub : '', chips: songs),
    ActivityKind.enrich =>
      e.failed
          ? LogText(
              l.logEnrichInterrupted,
              l.logEnrichInterruptedSub,
              chips: [l.logChipUpdated(n('updated')), l.logChipNotFound(n('notFound'))],
            )
          : LogText(
              e.stopped ? l.logEnrichStopped : l.logEnrichDone,
              e.stopped ? l.logStoppedSub : '',
              chips: [if (i.done > 0) l.logChipSongs(i.done)],
            ),
    ActivityKind.enrichBackground =>
      e.noAnswer
          ? LogText(l.logBgStopped, l.logBgStoppedSub)
          : e.failed && i.done == 0 && i.total == 0
          ? LogText(l.logBgFailed, l.logBgFailedSub)
          : LogText(
              l.logBgDone,
              l.logBgDoneSub,
              chips: [
                if (i.done > 0) l.logChipSongs(i.done),
                if (i.total > 0) l.logChipNoResult(i.total), // total counts the songs asked in vain
              ],
            ),
    ActivityKind.secondOpinion =>
      e.failed
          ? LogText(l.logSecondOpinionFailed, l.logWhyRate)
          : LogText(l.logSecondOpinion, l.logSecondOpinionSub, chips: songs),
    ActivityKind.cleanup => plain(l.logCleanup, l.logCleanupSub, songs),
    ActivityKind.genreReread => e.stopped
        ? LogText(l.logGenres, l.logStoppedSub, chips: songs)
        : plain(l.logGenres, l.logGenresSub, songs),
    ActivityKind.artistCountries => plain(
      l.logCountries,
      e.stopped ? l.logStoppedSub : l.logCountriesSub,
      [
        if (i.total > 0) l.logChipArtists(i.total),
        if (i.total > i.done) l.logChipNotFound(i.total - i.done),
      ],
    ),
    ActivityKind.releases => plain(l.logReleases, l.logReleasesSub),
    ActivityKind.podcastRefresh => plain(l.logPodcasts, ''),
    ActivityKind.radio => plain(l.logRadio, ''),
    ActivityKind.offline => plain(l.offlineSection, ''),
    ActivityKind.ytDlp => plain(l.activityYtDlp, ''),
    ActivityKind.backup =>
      e.failed ? LogText(l.logBackupFailed, _backupError(l, '${e.detail?['error'] ?? ''}')) : LogText(l.logBackup, l.logBackupSub),
    ActivityKind.vanished => LogText(e.failed ? l.logVanishedGone(name) : l.logVanishedReplaced(name), ''),
    ActivityKind.playbackFailed => LogText(l.logPlayFailed, l.logPlayFailedSub(name, playbackReasonText(l, PlaybackFailureReason.values.asNameMap()[e.detail?['reason']]))),
    ActivityKind.import =>
      e.failed
          ? LogText(l.logImportFailed, name)
          : LogText(l.logImportDone(name), '', chips: songs),
  };
}

/// «No folder» is ours, not the system's: said in the app language (older entries too).
String _backupError(AppLocalizations l, String error) =>
    error.contains('no writable backup folder') ? l.autoBackupChooseFolder : error;

LogText _importText(AppLocalizations l, LogEntry e) {
  final name = e.importName ?? '';
  final kind = e.event!;
  final resume = l.logHowResume(l.csvImportResume);
  final update = _ytDlpSteps(l);
  LogText fail(String title, String why, List<String> how) =>
      LogText(title, why, how: how, tech: importStopText(l, kind));
  return switch (kind) {
    ImportEventKind.completed => LogText(l.logImportDone(name), ''),
    ImportEventKind.planned => LogText(l.logImportReady(name), l.csvImportPlanned),
    ImportEventKind.rateLimited => fail(l.logImportRate, l.logWhyRate, [l.logHowWait, resume]),
    ImportEventKind.network => fail(l.logImportFailed, l.logWhyNetwork, [l.logHowOnline, resume]),
    ImportEventKind.toolMissing => fail(l.logImportFailed, l.logWhyToolMissing, [...update, resume]),
    ImportEventKind.toolOutdated => fail(l.logImportFailed, l.logWhyToolOld, [...update, resume]),
    ImportEventKind.failing => fail(l.logImportPaused, l.logWhyFailing, [l.logHowOnline, ...update, resume]),
  };
}

/// «Recognized: AcoustID 3, text 5» from the `sources` of a round's `detail`.
String? recogSourcesLine(AppLocalizations l, Map<String, Object?>? detail) {
  final raw = detail?['sources'];
  if (raw is! Map) return null;
  final shown = [
    for (final s in RecogSource.values)
      if (raw[s.name] case final int n when n > 0)
        '${recogSourceLabel(l, s)} $n',
  ];
  return shown.isEmpty ? null : l.logRecogSources(shown.join(', '));
}

String logDayLabel(AppLocalizations l, String locale, DateTime day, DateTime now) {
  final today = DateTime(now.year, now.month, now.day);
  if (day == today) return l.logToday;
  if (day == DateTime(today.year, today.month, today.day - 1)) return l.logYesterday;
  return DateFormat.MMMEd(locale).format(day);
}

/// A small label: the number, the status.
class LogChip extends StatelessWidget {
  const LogChip(this.text, {super.key, this.icon, this.color});

  final String text;
  final IconData? icon;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final cc = context.cc;
    final c = color ?? cc.textMuted;
    return DecoratedBox(
      decoration: BoxDecoration(color: cc.surface2, borderRadius: BorderRadius.circular(CcDims.rPill)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: CcDims.gap8, vertical: 3),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[Icon(icon, size: 14, color: c), const SizedBox(width: CcDims.gap4)],
            Flexible(
              child: Text(text, style: Theme.of(context).textTheme.labelMedium?.copyWith(color: c)),
            ),
          ],
        ),
      ),
    );
  }
}

/// The old identity struck through, the new one under an arrow.
class CorrectionLines extends StatelessWidget {
  const CorrectionLines(this.entry, {super.key});

  final LogEntry entry;

  static String ident(AppLocalizations l, ({String title, String? artist})? m) =>
      m == null ? '' : identLabel(l, m.title, m.artist);

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          ident(l, entry.oldIdent),
          style: theme.bodyMedium?.copyWith(
            color: context.cc.textMuted,
            decoration: TextDecoration.lineThrough,
          ),
        ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: CcDims.gap2, right: CcDims.gap6),
              child: Icon(Icons.arrow_forward_rounded, size: 16, color: context.cc.accentSoft),
            ),
            Expanded(
              child: Text(ident(l, entry.newIdent), style: theme.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
            ),
          ],
        ),
      ],
    );
  }
}

/// «Ripristina» for a correction, with a 48 dp target.
class RevertButton extends ConsumerWidget {
  const RevertButton(this.entry, {super.key});

  final LogEntry entry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final from = CorrectionLines.ident(l, entry.oldIdent);
    return ActionButton(
      label: l.logRevert,
      semantics: '${l.logRevert}: $from',
      failed: l.logRevertFailed,
      action: () => ref.read(trackCorrectionsProvider).revert(entry.correction!),
      build: ({required onPressed, required child}) => OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(minimumSize: const Size(48, 48)),
        child: child,
      ),
    );
  }
}

/// Text of an entry for a report, redacted like «Esporta log».
String redactForReport(WidgetRef ref, String text) =>
    redactLog(text, home: logHome(), deviceName: ref.read(deviceNameProvider));
