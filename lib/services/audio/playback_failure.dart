enum PlaybackFailureReason {
  fileMissing,
  unplayable,
  notInLibrary,
  onlineUnavailable,
  episodeUnavailable,
  ageRestricted,
  networkUnavailable,
  radioUnavailable,
  permissionDenied,
}

class PlaybackFailure {
  const PlaybackFailure(this.title, this.reason, [this.streak = 1]);

  final String? title;
  final PlaybackFailureReason reason;

  /// Failures in a row so far (D-679): the UI shows one «N tracks cannot play» message, not one per track.
  final int streak;
}
