// Saved audio choices (stored in the settings): kept in core so data/ can read them.

/// How one track gives way to the next: as today (a new load), joined with no
/// pause, or overlapped with a fade.
enum TransitionMode { normal, gapless, crossfade }

enum EqPreset { flat, bass, voice, treble, custom }
