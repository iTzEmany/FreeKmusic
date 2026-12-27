import '../core/genres/genre_table.dart';
import 'app_localizations.dart';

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
      _ => styleName(id),
    };
