/// What narrows a daylist slot beyond its genres. Pure: the song's data comes in as [SongSound].
library;

enum DaylistFilter { tempo, intensity, era, voice, language }

/// What is known of a song; null (or no language) = not known. [level] is 0-2, [sung] false = instrumental.
typedef SongSound = ({double? bpm, int? level, int? year, bool? sung, List<String> langs});

/// [out]: a known value breaks an active filter. [missing]: active filters with no value and no «include».
typedef FilterMatch = ({bool out, Set<DaylistFilter> missing});

/// Tempo slider and its three buttons; a null bound = no limit on that side.
const kDaylistBpmMin = 60, kDaylistBpmMax = 200, kDaylistBpmStep = 5;
const ({int? min, int? max}) kDaylistBpmSlow = (min: null, max: 90),
    kDaylistBpmMedium = (min: 90, max: 120),
    kDaylistBpmFast = (min: 120, max: null);

class DaylistFilters {
  const DaylistFilters({
    this.bpmMin,
    this.bpmMax,
    this.levels = const {},
    this.decades = const {},
    this.sung,
    this.langs = const {},
    this.includeUnknown = const {},
  });

  final int? bpmMin, bpmMax;

  /// Intensity levels, 0-2.
  final Set<int> levels;

  /// First year of each decade: 1970 = 1970-1979.
  final Set<int> decades;
  final bool? sung;
  final Set<String> langs;

  /// Filters that keep the songs without their value.
  final Set<DaylistFilter> includeUnknown;

  bool isActive(DaylistFilter f) => switch (f) {
    DaylistFilter.tempo => bpmMin != null || bpmMax != null,
    DaylistFilter.intensity => levels.isNotEmpty,
    DaylistFilter.era => decades.isNotEmpty,
    DaylistFilter.voice => sung != null,
    DaylistFilter.language => langs.isNotEmpty,
  };

  Set<DaylistFilter> get active => {
    for (final f in DaylistFilter.values)
      if (isActive(f)) f,
  };

  /// Every active filter must pass; inside one, one of the choices is enough.
  FilterMatch match(SongSound s) {
    var out = false;
    final missing = <DaylistFilter>{};
    for (final f in active) {
      final bool? ok = switch (f) {
        // The rounded BPM, the one the user reads.
        DaylistFilter.tempo => switch (s.bpm?.round()) {
          null => null,
          final b => (bpmMin == null || b >= bpmMin!) && (bpmMax == null || b <= bpmMax!),
        },
        DaylistFilter.intensity => s.level == null ? null : levels.contains(s.level),
        // A year of 0 or less is no year.
        DaylistFilter.era => switch (s.year) {
          final y? when y > 0 => decades.contains(y ~/ 10 * 10),
          _ => null,
        },
        DaylistFilter.voice => s.sung == null ? null : s.sung == sung,
        DaylistFilter.language => s.langs.isEmpty ? null : s.langs.any(langs.contains),
      };
      if (ok == false) out = true;
      if (ok == null && !includeUnknown.contains(f)) missing.add(f);
    }
    return (out: out, missing: missing);
  }

  /// [f] switched off, its «include» too.
  DaylistFilters without(DaylistFilter f) => switch (f) {
    DaylistFilter.tempo => copyWith(bpmMin: () => null, bpmMax: () => null),
    DaylistFilter.intensity => copyWith(levels: const {}),
    DaylistFilter.era => copyWith(decades: const {}),
    DaylistFilter.voice => copyWith(sung: () => null),
    DaylistFilter.language => copyWith(langs: const {}),
  }.copyWith(includeUnknown: {...includeUnknown}..remove(f));

  /// The nullable fields take a function, so that they can be set back to null.
  DaylistFilters copyWith({
    int? Function()? bpmMin,
    int? Function()? bpmMax,
    Set<int>? levels,
    Set<int>? decades,
    bool? Function()? sung,
    Set<String>? langs,
    Set<DaylistFilter>? includeUnknown,
  }) => DaylistFilters(
    bpmMin: bpmMin == null ? this.bpmMin : bpmMin(),
    bpmMax: bpmMax == null ? this.bpmMax : bpmMax(),
    levels: levels ?? this.levels,
    decades: decades ?? this.decades,
    sung: sung == null ? this.sung : sung(),
    langs: langs ?? this.langs,
    includeUnknown: includeUnknown ?? this.includeUnknown,
  );

  /// Lists are sorted: the text is part of the daylist's cache key.
  Map<String, Object?> toJson() => {
    'bpmMin': ?bpmMin,
    'bpmMax': ?bpmMax,
    if (levels.isNotEmpty) 'levels': levels.toList()..sort(),
    if (decades.isNotEmpty) 'decades': decades.toList()..sort(),
    if (sung != null) 'voice': sung! ? 'sung' : 'instrumental',
    if (langs.isNotEmpty) 'langs': langs.toList()..sort(),
    if (includeUnknown.isNotEmpty) 'includeUnknown': [for (final f in includeUnknown) f.name]..sort(),
  };

  /// A wrong field (or a wrong entry of a list) is empty, the others stay.
  factory DaylistFilters.fromJson(Object? j) {
    if (j is! Map) return const DaylistFilters();
    // Outside the slider there is no bound.
    int? bound(Object? v) => v is int && v >= kDaylistBpmMin && v <= kDaylistBpmMax ? v : null;
    Iterable<Object?> list(Object? v) => v is List ? v : const [];
    final voice = j['voice'];
    var (min, max) = (bound(j['bpmMin']), bound(j['bpmMax']));
    if (min != null && max != null && min > max) (min, max) = (null, null);
    return DaylistFilters(
      bpmMin: min,
      bpmMax: max,
      levels: {for (final v in list(j['levels']).whereType<int>()) if (v >= 0 && v <= 2) v},
      decades: {for (final v in list(j['decades']).whereType<int>()) if (v % 10 == 0) v},
      sung: voice == 'sung' ? true : (voice == 'instrumental' ? false : null),
      langs: {for (final v in list(j['langs']).whereType<String>()) if (v.isNotEmpty) v},
      includeUnknown: {
        for (final v in list(j['includeUnknown']))
          for (final f in DaylistFilter.values)
            if (f.name == v) f,
      },
    );
  }

  @override
  bool operator ==(Object other) =>
      other is DaylistFilters &&
      other.bpmMin == bpmMin &&
      other.bpmMax == bpmMax &&
      other.sung == sung &&
      sameSet(other.levels, levels) &&
      sameSet(other.decades, decades) &&
      sameSet(other.langs, langs) &&
      sameSet(other.includeUnknown, includeUnknown);

  @override
  int get hashCode => Object.hash(
    bpmMin,
    bpmMax,
    sung,
    Object.hashAllUnordered(levels),
    Object.hashAllUnordered(decades),
    Object.hashAllUnordered(langs),
    Object.hashAllUnordered(includeUnknown),
  );
}

bool sameSet<T>(Set<T> a, Set<T> b) => a.length == b.length && a.containsAll(b);
