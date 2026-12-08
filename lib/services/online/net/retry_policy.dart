
import '../../../core/online/yt_types.dart';
export '../../net/retry_policy.dart';

/// Only transient download errors are retried: a rate limit needs the user to wait, an
/// unavailable video never comes back.
bool isTransientYtError(YtErrorKind k) => k == YtErrorKind.network || k == YtErrorKind.changed; // not internal
