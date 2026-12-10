import 'package:flutter/foundation.dart' show setEquals;

/// The user's choices (settings, phase 31.12).
class ShufflePlusConfig {
  const ShufflePlusConfig({
    this.enabled = false,
    this.every = 4,
    this.unmeteredOnly = true,
  });

  final bool enabled;

  /// One suggestion every [every] songs (3 to 10).
  final int every;
  final bool unmeteredOnly;
}

/// Told to the user once.
enum ShufflePlusNotice { rateLimited, tooManyErrors }

/// What Shuffle+ is still preparing: [incoming] suggestions not queued yet and
/// the queue ids of the block being enriched.
class ShufflePlusPending {
  const ShufflePlusPending({this.incoming = 0, this.enriching = const {}});

  static const none = ShufflePlusPending();

  final int incoming;
  final Set<int> enriching;

  @override
  bool operator ==(Object other) =>
      other is ShufflePlusPending &&
      other.incoming == incoming &&
      setEquals(other.enriching, enriching);

  @override
  int get hashCode => Object.hash(incoming, Object.hashAllUnordered(enriching));
}

/// The one rule for «Shuffle+ is on»: chosen, shuffle running and no Jam. The
/// engine adds its own stops (session, source, tool, network) on top; the
/// placeholder-row provider uses this for UI immediacy only.
bool plusOn({
  required bool enabled,
  required bool shuffle,
  required bool jam,
}) => enabled && shuffle && !jam;
