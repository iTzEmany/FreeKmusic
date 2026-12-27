import '../../../core/online/yt_types.dart';
import '../../../l10n/app_localizations.dart';

/// [ytErrorText] for code without a [BuildContext].
String ytErrorLabel(AppLocalizations l, YtErrorKind k) {
  return switch (k) {
    YtErrorKind.unavailable => l.ytErrUnavailable,
    YtErrorKind.network => l.ytErrNetwork,
    YtErrorKind.changed => l.ytErrChanged,
    YtErrorKind.toolMissing => l.ytErrToolMissing,
    YtErrorKind.rateLimited => l.ytErrRateLimited,
    YtErrorKind.internal => l.ytErrInternal,
    YtErrorKind.toolOutdated => l.ytErrToolOutdated,
  };
}
