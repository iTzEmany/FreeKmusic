/// Our own table of genres (phase 273): big genres, styles inside them and the names that mean them.
/// Written for this app; no list copied. The only place that knows them.
library;

import '../text_utils.dart';

/// Bump on every change of the table or of the rule in `genre_pick.dart`: all songs are computed again.
const kGenreTableVersion = 2;

/// Genre of a label nothing here knows.
const kOtherGenre = 'other';

/// Big genre ids, in the written order that breaks ties. Stored in the database and in backups: never rename one.
/// Each value lists the names that mean it, `|` separated; the shown name is localised (`genre_names.dart`).
const kBigGenres = <String, String>{
  'pop': 'pop|popular|popmusik|popular music|musica pop',
  'hiphop': 'hip hop|hiphop|rap|hip hop rap|rap hip hop|rap and hip hop',
  'rock': 'rock|rock music|rockmusik|rocknroll',
  'metal': 'metal|heavy metal|metallo',
  'electronic': 'electronic|electronica|elettronica|electronique|electronic music|musica elettronica|elektronisch|'
      'elektronische musik|electro|uk garage|dance|dance electronic|baile|tanzmusik|danse|musica dance|edm|club|dance music',
  'rnb': 'rnb|r&b|r and b|rhythm and blues|r&b soul|soul r&b|soul and r&b|contemporary r&b|soul|soul funk|soul and funk|funk soul',
  'cantautori': 'cantautori|cantautore|cantautorato|cantautorato italiano|canzone d autore|musica d autore|'
      'singer songwriter|cantautor|cantautora|cantautores|liedermacher|auteur compositeur interprete|chanteur auteur',
  'italian': 'musica italiana|italian music|canzone italiana|italienische musik|musique italienne',
  'latin': 'latin|latino|latina|latin music|musica latina|musique latine|latin urban|latino urbano|urbano latino',
  'reggae': 'reggae',
  'jazz': 'jazz',
  'blues': 'blues',
  'classical': 'classical|classica|klassik|clasica|classique|classical music|musica classica|musica clasica|'
      'musique classique|chamber music|symphony|orchestral',
  'soundtrack': 'soundtrack|soundtracks|colonna sonora|colonne sonore|filmmusik|banda sonora|bandas sonoras|'
      'bande originale|bande originale de film|film soundtrack|original soundtrack|ost|film|film music|original motion picture soundtrack|film score|film scores|score|stage and screen|original score|'
      'trilha sonora|films games|films and games|films',
  'folk': 'folk|country|folk country|country folk|folk music|country music|folk and country|folk world and country',
  'religious': 'religious|musica religiosa|religious music|christian|christian and gospel|christian music|'
      'musica cristiana|christliche musik|musique chretienne|inspirational|religiosa|sacred|religion',
  'kids': 'children|childrens music|children s music|kids|bambini|musica per bambini|canzoni per bambini|'
      'kindermusik|infantil|musica infantil|enfants|musique pour enfants|kinder',
  kOtherGenre: '',
};

/// Styles: `genre.style` → shown name, then the other names. The written order breaks ties.
/// Shown names are international and not translated (but `genre_names.dart` translates a few).
const kStyles = <String, String>{
  'pop.indie': 'Indie pop|indiepop|bedroom pop|twee pop',
  'pop.itpop': 'Itpop|it pop|indie italiano|italian indie|indie italiana|indie italia|italian indie pop',
  'pop.italian': 'Pop italiano|italian pop|pop italiana|italo pop',
  'pop.synth': 'Synth-pop|synthpop|synth wave pop|technopop',
  'pop.electro': 'Electropop|electro pop|elettropop',
  'pop.dance': 'Dance pop|eurodance pop',
  'pop.rock': 'Pop rock|pop/rock|rock/pop|poprock|rock pop',
  'pop.art': 'Art pop|baroque pop',
  'pop.dream': 'Dream pop|shoegaze pop',
  'pop.teen': 'Teen pop|boy band|girl group',
  'pop.kpop': 'K-pop|kpop|korean pop|k pop girl group',
  'pop.jpop': 'J-pop|jpop|japanese pop',
  'pop.schlager': 'Schlager|volksmusik schlager',
  'pop.french': 'Chanson française|chanson|french pop|variete francaise',
  'pop.easy': 'Easy listening|adult contemporary|lounge|soft pop',
  'pop.christmas': 'Natale|christmas|christmas music|holiday|holiday music|xmas|weihnachten|weihnachtsmusik|navidad|'
      'noel|musique de noel|canzoni di natale|festive',
  'hiphop.trap': 'Trap|trap music|italian trap|trap italiana|trap italiano|trap rap|trap hip hop',
  'hiphop.italian_rap': 'Rap italiano|italian rap|italian hip hop|hip hop italiano|rap italiana',
  'hiphop.drill': 'Drill|uk drill|italian drill|drill italiana|brooklyn drill',
  'hiphop.boombap': 'Boom bap|golden age hip hop',
  'hiphop.gangsta': 'Gangsta rap|gangster rap',
  'hiphop.conscious': 'Conscious hip hop|conscious rap|rap conscious|political hip hop',
  'hiphop.pop': 'Pop rap|melodic rap',
  'hiphop.cloud': 'Cloud rap|emo rap',
  'hiphop.french': 'Rap français|french rap|french hip hop',
  'hiphop.phonk': 'Phonk|drift phonk',
  'rock.classic': 'Classic rock',
  'rock.alternative': 'Alternative|rock alternativo|alternative rock|alternativa|alternativo|alternatif|alt rock|musica alternativa',
  'rock.indie': 'Indie rock|indie',
  'rock.hard': 'Hard rock',
  'rock.punk': 'Punk|punk rock|pop punk|hardcore punk',
  'rock.grunge': 'Grunge',
  'rock.progressive': 'Progressive rock|rock progressivo|rock progresivo|prog rock|prog',
  'rock.psychedelic': 'Psychedelic rock|rock psichedelico|psychedelia|psychedelic',
  'rock.new_wave': 'New wave|post punk',
  'rock.soft': 'Soft rock|aor',
  'rock.rocknroll': 'Rock and roll|rock & roll|rock n roll|rockabilly',
  'rock.italian': 'Rock italiano|italian rock',
  'rock.emo': 'Emo|post hardcore|screamo',
  'rock.post': 'Post rock',
  'rock.blues': 'Blues rock',
  'metal.thrash': 'Thrash metal|thrash',
  'metal.death': 'Death metal|melodic death metal',
  'metal.black': 'Black metal',
  'metal.power': 'Power metal',
  'metal.doom': 'Doom metal|stoner metal|doom',
  'metal.nu': 'Nu metal|rap metal',
  'metal.progressive': 'Progressive metal|prog metal',
  'metal.symphonic': 'Symphonic metal|gothic metal',
  'metal.metalcore': 'Metalcore|deathcore',
  'metal.glam': 'Glam metal|hair metal',
  'electronic.house': 'House|deep house|tech house|progressive house|electro house|french house',
  'electronic.techno': 'Techno|minimal techno|minimal|hard techno',
  'electronic.trance': 'Trance|psytrance|progressive trance',
  'electronic.dnb': 'Drum and bass|drum & bass|drum n bass|dnb|jungle|liquid drum and bass',
  'electronic.dubstep': 'Dubstep|brostep',
  'electronic.ambient': 'Ambient|drone|new age',
  'electronic.downtempo': 'Downtempo|chillout|chill out|trip hop|chillwave',
  'electronic.lofi': 'Lo-fi|lofi|lofi hip hop|lo fi beats|chillhop',
  'electronic.disco': 'Disco|nu disco',
  'electronic.italodisco': 'Italo disco|italodisco|italo dance',
  'electronic.eurodance': 'Eurodance|euro dance|euro house|europop dance',
  'electronic.hardstyle': 'Hardstyle|hardcore techno|gabber',
  'electronic.synthwave': 'Synthwave|retrowave|vaporwave',
  'electronic.breakbeat': 'Breakbeat|breaks|big beat',
  'electronic.idm': 'IDM|glitch',
  'electronic.bigroom': 'Big room|future bass|electro dance',
  'rnb.alternative': 'Alternative R&B|alternative rnb|alt r&b|pbr&b',
  'rnb.neosoul': 'Neo soul|neosoul|nu soul',
  'rnb.funk': 'Funk|p funk',
  'rnb.motown': 'Motown|northern soul|classic soul',
  'rnb.newjack': 'New jack swing',
  'italian.leggera': 'Musica leggera|musica leggera italiana|leggera|italian light music',
  'italian.napoletana': 'Canzone napoletana|napoletana|canzone napoletana classica|musica napoletana|neapolitan music|neapolitan song',
  'italian.neomelodico': 'Neomelodico|neomelodica|musica neomelodica|neomelodici',
  'italian.liscio': 'Liscio|ballo liscio|liscio romagnolo|musica da ballo',
  'italian.popolare': 'Musica popolare italiana|italian folk|folk italiano|pizzica|tarantella',
  'latin.reggaeton': 'Reggaeton|reggaetón|regueton|latin trap|dembow',
  'latin.salsa': 'Salsa',
  'latin.bachata': 'Bachata',
  'latin.merengue': 'Merengue',
  'latin.cumbia': 'Cumbia',
  'latin.bossa': 'Bossa nova|bossanova',
  'latin.mpb': 'MPB|samba|sertanejo|brazilian',
  'latin.tango': 'Tango',
  'latin.pop': 'Latin pop|pop latino|latin pop music',
  'latin.regional': 'Regional mexicano|regional mexican|mariachi|corrido|corridos tumbados',
  'reggae.dub': 'Dub',
  'reggae.dancehall': 'Dancehall|ragga',
  'reggae.ska': 'Ska|ska punk|rocksteady',
  'reggae.roots': 'Roots reggae',
  'jazz.swing': 'Swing|big band',
  'jazz.bebop': 'Bebop|hard bop|bop',
  'jazz.smooth': 'Smooth jazz',
  'jazz.fusion': 'Jazz fusion|fusion|jazz funk|jazz+funk',
  'jazz.vocal': 'Vocal jazz|jazz vocals',
  'jazz.cool': 'Cool jazz|modal jazz',
  'jazz.acid': 'Acid jazz|nu jazz',
  'jazz.latin': 'Latin jazz',
  'blues.delta': 'Delta blues|country blues|acoustic blues',
  'blues.chicago': 'Chicago blues|electric blues',
  'classical.baroque': 'Barocca|baroque|baroque music',
  'classical.romantic': 'Romantic classical|romantic era|classica romantica',
  'classical.opera': 'Opera|lirica|opera lirica|operatic pop|classical crossover',
  'classical.contemporary': 'Contemporary classical|modern classical|neoclassical|neoclassic|minimalism',
  'classical.piano': 'Piano classico|classical piano|solo piano',
  'classical.choral': 'Choral|corale|chorus',
  'soundtrack.games': 'Videogame music|video game music|vgm|game soundtrack',
  'soundtrack.anime': 'Anime|anime music',
  'soundtrack.musical': 'Musical|musicals|broadway|show tunes',
  'soundtrack.tv': 'TV|tv soundtrack|television music|sigle tv|sigle cartoni',
  'folk.americana': 'Americana|bluegrass|alt country',
  'folk.indie': 'Indie folk|folk rock|folk pop',
  'folk.celtic': 'Celtica|celtic',
  'folk.world': 'World|world music|musica del mondo|weltmusik|musicas del mundo|musiques du monde|worldbeat|'
      'afrobeat|afrobeats|afropop',
  'religious.gospel': 'Gospel',
  'religious.worship': 'Christian worship|worship|praise and worship|ccm',
  'religious.liturgical': 'Liturgica|liturgical|sacra|musica sacra|gregorian chant|gregoriano',
  'kids.lullaby': 'Ninne nanne|lullaby|lullabies|ninna nanna',
};

/// The ID3v1 genre numbers with the Winamp extensions, in order.
const _id3 = 'Blues|Classic Rock|Country|Dance|Disco|Funk|Grunge|Hip-Hop|Jazz|Metal|New Age|Oldies|Other|Pop|R&B|Rap|'
    'Reggae|Rock|Techno|Industrial|Alternative|Ska|Death Metal|Pranks|Soundtrack|Euro-Techno|Ambient|Trip-Hop|Vocal|'
    'Jazz+Funk|Fusion|Trance|Classical|Instrumental|Acid|House|Game|Sound Clip|Gospel|Noise|Alternative Rock|Bass|Soul|'
    'Punk|Space|Meditative|Instrumental Pop|Instrumental Rock|Ethnic|Gothic|Darkwave|Techno-Industrial|Electronic|'
    'Pop-Folk|Eurodance|Dream|Southern Rock|Comedy|Cult|Gangsta Rap|Top 40|Christian Rap|Pop/Funk|Jungle|'
    'Native American|Cabaret|New Wave|Psychedelic|Rave|Showtunes|Trailer|Lo-Fi|Tribal|Acid Punk|Acid Jazz|Polka|Retro|'
    'Musical|Rock & Roll|Hard Rock|Folk|Folk-Rock|National Folk|Swing|Fast Fusion|Bebop|Latin|Revival|Celtic|Bluegrass|'
    'Avantgarde|Gothic Rock|Progressive Rock|Psychedelic Rock|Symphonic Rock|Slow Rock|Big Band|Chorus|Easy Listening|'
    'Acoustic|Humour|Speech|Chanson|Opera|Chamber Music|Sonata|Symphony|Booty Bass|Primus|Porn Groove|Satire|Slow Jam|'
    'Club|Tango|Samba|Folklore|Ballad|Power Ballad|Rhythmic Soul|Freestyle|Duet|Punk Rock|Drum Solo|A Cappella|'
    'Euro-House|Dance Hall';

/// Words that say nothing about the genre (compared as [genreKey] gives them).
const _ignored = {
  'music', 'musica', 'musique', 'musik', 'italian', 'italiano', 'italiana', 'italia', 'italy', 'english', 'inglese',
  'american', 'british', 'usa', 'uk', 'worldwide', 'seenlive', 'favorites', 'favourites', 'preferiti', 'femalevocalists',
  'malevocalists', 'instrumental', 'strumentale', 'vocal', 'other', 'altro', 'unknown', 'sconosciuto', 'genre',
  'genere', 'default', 'misc', 'various', 'varie', 'podcast', 'audiobook', 'sanremo', 'compilation', 'oldies', 'anni',
};

/// A last or first word of an unknown compound that still names its big genre («modern hard bop rock»).
const _lastWords = {'rock', 'metal', 'pop', 'jazz', 'blues', 'rap', 'folk', 'reggae', 'soul', 'punk', 'house', 'techno'};

final _number = RegExp(r'^(\d{2}|\d{4})s?$');
final _join = {'and', 'e', 'n', 'und', 'y', 'et'};
final _notWord = RegExp(r'[^\p{L}\p{N}]+', unicode: true);

List<String> _words(String s) => [
  for (final w in normalize(s).split(_notWord))
    if (w.isNotEmpty && !_join.contains(w)) w,
];

/// How two names are compared: no case, accents, dashes, spaces, «&», «and», «e».
String genreKey(String s) => _words(s).join();

/// A genre, or a style inside one.
typedef GenreRef = ({String genre, String? style});

/// The big genre of a style id (`hiphop.trap` → `hiphop`).
String genreOfStyle(String id) => id.split('.').first;

/// A style the user made up («Nuovo stile»): its name travels in the id.
String customStyleId(String genre, String name) => '$genre.u:${name.trim().replaceAll(RegExp(r'\s+'), ' ')}';

/// The shown name of a style id, custom ones included.
String styleName(String id) {
  final i = id.indexOf('.u:');
  if (i >= 0) return id.substring(i + 3);
  return kStyles[id]?.split('|').first ?? id;
}

/// Every name the table knows, with what it means. A test keeps each name in one place only.
Iterable<(String, GenreRef)> genreAliases() sync* {
  for (final e in kBigGenres.entries) {
    for (final a in e.value.split('|')) {
      if (a.isNotEmpty) yield (a, (genre: e.key, style: null));
    }
  }
  for (final e in kStyles.entries) {
    for (final a in e.value.split('|')) {
      yield (a, (genre: genreOfStyle(e.key), style: e.key));
    }
  }
}

final _byKey = {for (final (a, ref) in genreAliases()) genreKey(a): ref};

/// The lowest written order wins a tie.
final genreOrder = {for (final (i, g) in kBigGenres.keys.indexed) g: i};
final styleOrder = {for (final (i, s) in kStyles.keys.indexed) s: i};

final _looked = <String, List<GenreRef>>{};

/// What [label] means: nothing (not a genre), one ref, or several («Pop, Trap»). Unknown names give «other».
/// Kept by label: the same few are read for thousands of songs.
List<GenreRef> lookupGenre(String label) => _looked[label] ??= List.unmodifiable(_lookup(label));

List<GenreRef> _lookup(String label) {
  var s = label.trim();
  // ID3v1 numbers: «17», «(17)», «(17)Rock» (the text wins).
  final id3 = RegExp(r'^\((\d{1,3})\)\s*(.*)$').firstMatch(s) ?? RegExp(r'^(\d{1,3})()$').firstMatch(s);
  if (id3 != null) {
    final names = _id3.split('|');
    final n = int.parse(id3[1]!);
    s = id3[2]!.isNotEmpty ? id3[2]! : (n < names.length ? names[n] : '');
  }
  final words = _words(s);
  final key = words.join();
  if (key.isEmpty) return const [];
  final whole = _byKey[key];
  if (whole != null) return [whole];
  if (_ignored.contains(key)) return const [];
  final parts = s.split(RegExp(r'[/,;|]'));
  if (parts.length > 1) {
    final found = {for (final p in parts) ...lookupGenre(p)};
    final known = found.where((r) => r.genre != kOtherGenre).toList();
    return known.isEmpty ? found.take(1).toList() : known;
  }
  final rest = [
    for (final w in words)
      if (!_ignored.contains(w) && !_number.hasMatch(w)) w,
  ];
  if (rest.isEmpty) return const [];
  final stripped = _byKey[rest.join()];
  if (stripped != null) return [stripped];
  // «east coast hip hop»: a big genre of two words.
  if (rest.length > 2) {
    final two = _byKey[rest.sublist(rest.length - 2).join()];
    if (two != null && two.style == null) return [two];
  }
  if (_lastWords.contains(rest.last)) return [_byKey[rest.last]!];
  // Italian and Spanish put the genre first: «rock sinfonico».
  if (_lastWords.contains(rest.first)) return [_byKey[rest.first]!];
  return const [(genre: kOtherGenre, style: null)];
}
