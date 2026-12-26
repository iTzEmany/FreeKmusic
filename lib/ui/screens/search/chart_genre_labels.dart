import '../../../l10n/app_localizations.dart';
import '../../../services/online/catalog/chart_genres.dart';
import '../../../services/radio/country_names.dart' show countryNameIn;

/// Title of a chart page; only the Top 100 names its [country].
String chartTitleOf(AppLocalizations l, String lang, ChartGenre g, String country) => g.id == top100Chart.id
    ? l.searchTop100Title(countryNameIn(country, lang, country))
    : l.chartTitle(chartGenreLabel(l, g.id));

/// Name of a macro-genre in the app's language (D-591).
String chartGenreLabel(AppLocalizations l, String id) => switch (id) {
      'pop' => l.chartGenrePop,
      'rap' => l.chartGenreRap,
      'rock' => l.chartGenreRock,
      'dance' => l.chartGenreDance,
      'rnb' => l.chartGenreRnb,
      'latin' => l.chartGenreLatin,
      'italian' => l.chartGenreItalian,
      'indie' => l.chartGenreIndie,
      'jazz' => l.chartGenreJazz,
      'classical' => l.chartGenreClassical,
      'metal' => l.chartGenreMetal,
      _ => l.chartGenreCountry,
    };
