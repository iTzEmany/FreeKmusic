// Saved audio choices (stored in the settings): kept in core so data/ can read them.

/// How one track gives way to the next: as today (a new load), joined with no
/// pause, or overlapped with a fade.
enum TransitionMode { normal, gapless, crossfade }

/// Saved BY NAME (`eqPreset.<output>`): these names are permanent, never rename
/// or remove one. A name not listed reads back as `flat`.
enum EqPreset {
  flat,
  bass,
  voice,
  treble,
  rock,
  pop,
  jazz,
  classical,
  electronic,
  hiphop,
  dance,
  acoustic,
  podcast,
  bassBoost,
  custom,
}
