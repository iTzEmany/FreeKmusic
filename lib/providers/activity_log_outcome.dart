part of 'activity_log_providers.dart';

/// How a line ended. «Da guardare» is [failed], [stopped] and [warning].
enum LogOutcome { done, failed, stopped, warning, running }

/// The only place that reads `failed`, `stopped`, `noAnswer`, the import event and `progress`.
/// Keep in step with the query of `ActivityLogRepository.attention`.
LogOutcome outcomeOf(LogEntry e) {
  if (e.progress) return LogOutcome.running;
  switch (e.event) {
    case ImportEventKind.completed || ImportEventKind.planned:
      return LogOutcome.done;
    case ImportEventKind.rateLimited || ImportEventKind.failing:
      return LogOutcome.stopped;
    case ImportEventKind.network || ImportEventKind.toolMissing || ImportEventKind.toolOutdated:
      return LogOutcome.failed;
    case null:
  }
  if (e.noAnswer) return LogOutcome.stopped;
  if (e.failed) {
    // Saved, but the file was not written; a radio that did not answer.
    return e.correction != null || e.item?.kind == ActivityKind.radio ? LogOutcome.warning : LogOutcome.failed;
  }
  if (e.stopped) return LogOutcome.stopped;
  final notFound = e.detail?['notFound'];
  if (e.item?.kind == ActivityKind.enrich && notFound is int && notFound > 0) return LogOutcome.warning;
  return LogOutcome.done;
}
