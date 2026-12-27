import '../core/genres/genre_table.dart';
import 'app_localizations.dart';
import 'l10n_for.dart';

/// The shown name of a genre or style id; [renamed] is the user's own name for it.
String genreLabelOf(AppLocalizations l, String id, [String? renamed]) =>
    renamed ??
    switch (id) {
      'pop' => l.genreBigPop,
      'hiphop' => l.genreBigHipHop,
      'rock' => l.genreBigRock,
      'metal' => l.genreBigMetal,
      'electronic' => l.genreBigElectronic,
      'rnb' => l.genreBigRnb,
      'cantautori' => l.genreBigSongwriters,
      'italian' => l.genreBigItalian,
      'latin' => l.genreBigLatin,
      'reggae' => l.genreBigReggae,
      'jazz' => l.genreBigJazz,
      'blues' => l.genreBigBlues,
      'classical' => l.genreBigClassical,
      'soundtrack' => l.genreBigSoundtrack,
      'folk' => l.genreBigFolk,
      'religious' => l.genreBigReligious,
      'kids' => l.genreBigKids,
      kOtherGenre => l.genreBigOther,
      'hiphop.italian_rap' => l.genreStyleItalianRap,
      'pop.christmas' => l.genreStyleChristmas,
      // Only the styles with a name of their own in each language; the others are international.
      'pop.italian' => l.genreStylePopItalian,
      'hiphop.french' => l.genreStyleFrenchRap,
      'rock.italian' => l.genreStyleItalianRock,
      'classical.baroque' => l.genreStyleBaroque,
      'classical.romantic' => l.genreStyleRomantic,
      'classical.opera' => l.genreStyleOpera,
      'classical.contemporary' => l.genreStyleContemporaryClassical,
      'classical.piano' => l.genreStyleClassicalPiano,
      'classical.choral' => l.genreStyleChoral,
      'soundtrack.games' => l.genreStyleGames,
      'folk.celtic' => l.genreStyleCeltic,
      'religious.liturgical' => l.genreStyleLiturgical,
      'kids.lullaby' => l.genreStyleLullabies,
      'italian.napoletana' => l.genreStyleNeapolitan,
      'italian.popolare' => l.genreStyleItalianFolk,
      'italian.leggera' => l.genreStyleItalianLight,
      _ => styleName(id),
    };

/// Every name a genre or style is shown with, in every language of the app, by id.
final Map<String, Set<String>> _shownNames = () {
  final languages = [for (final l in AppLocalizations.supportedLocales) l10nFor(l.languageCode)];
  return {
    for (final id in [...kBigGenres.keys, ...kStyles.keys])
      // The table's own name too: a rule saved with it keeps matching where the shown one is translated.
      id: {if (kStyles.containsKey(id)) genreKey(styleName(id)), for (final l in languages) genreKey(genreLabelOf(l, id))},
  };
}();

/// The ids shown with the name [value] (with [contains], with a name that holds it) in any language; case, accents
/// and dashes aside. The user's own names are in the database, not here.
Set<String> genreIdsNamed(String value, {bool contains = false}) {
  final key = genreKey(value);
  if (key.isEmpty) return const {};
  return {
    for (final e in _shownNames.entries)
      if (e.value.any((n) => contains ? n.contains(key) : n == key)) e.key,
  };
}

/// Whether [name] is already another genre's (for [id] a big genre) or another style's of the same genre, so that
/// renaming [id] to it would make two that look alike. [others]: the ids in the library, own styles included.
bool genreNameTaken(AppLocalizations l, String id, String name, Map<String, String?> renamed, Iterable<String> others) {
  final key = genreKey(name);
  final style = id.contains('.');
  return {...(style ? kStyles : kBigGenres).keys, ...others}.any(
    (o) =>
        o != id &&
        o.contains('.') == style &&
        (!style || genreOfStyle(o) == genreOfStyle(id)) &&
        genreKey(genreLabelOf(l, o, renamed[o])) == key,
  );
}
