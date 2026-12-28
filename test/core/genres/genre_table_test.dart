import 'package:codecore/core/genres/genre_table.dart';
import 'package:flutter_test/flutter_test.dart';

/// Real labels and what they mean: `label > expected`, `-` = not a genre, a bare id = big genre without style.
const _labels = '''
Pop>pop; Hip-Hop/Rap>hiphop; Rock>rock; Alternative>rock.alternative; Dance>electronic; Electronic>electronic;
R&B/Soul>rnb; Latin>latin; Pop Latino>latin.pop; Jazz>jazz; Classical>classical; Metal>metal; Country>folk;
Singer/Songwriter>cantautori; Soundtrack>soundtrack; Reggae>reggae; Blues>blues; Folk>folk;
Christian & Gospel>religious; Children's Music>kids; Holiday>pop.christmas; K-Pop>pop.kpop; J-Pop>pop.jpop;
World>folk.world; Easy Listening>pop.easy; Hard Rock>rock.hard; Indie Rock>rock.indie; Indie Pop>pop.indie;
Electronica>electronic; House>electronic.house; Techno>electronic.techno; Funk>rnb.funk; Disco>electronic.disco;
Música>-; Music>-;
Elettronica>electronic; Colonna sonora>soundtrack; Musica per bambini>kids; Cantautori>cantautori;
Musica classica>classical; Alternativa>rock.alternative; Musica latina>latin; Natale>pop.christmas;
Musica cristiana>religious; Musica del mondo>folk.world; Musica leggera>italian.leggera;
Alternative und Indie>other; Klassik>classical; Filmmusik>soundtrack; Kindermusik>kids; Weihnachten>pop.christmas;
Elektronisch>electronic; Weltmusik>folk.world; Deutschrap>other; Volksmusik Schlager>pop.schlager;
Alternativo>rock.alternative; Electrónica>electronic; Banda sonora>soundtrack; Clásica>classical; Navidad>pop.christmas;
Música cristiana>religious; Infantil>kids; Cantautor>cantautori; Urbano latino>latin;
Alternatif>rock.alternative; Électronique>electronic; Bande originale>soundtrack; Classique>classical;
Musique pour enfants>kids; Musiques du monde>folk.world; Chanson française>pop.french; Rap français>hiphop.french;
Rap/Hip Hop>hiphop; Pop/Rock>pop.rock; Pop, Trap>pop+hiphop.trap; Rock & Roll/Rockabilly>rock.rocknroll;
Electro>electronic; Films/Games>soundtrack; Country & Folk>folk; Latin Urban>latin; Salsa>latin.salsa;
Bachata>latin.bachata; Reggaeton>latin.reggaeton; Dancehall/Ragga>reggae.dancehall; Ska>reggae.ska;
Film Scores>soundtrack; Musicals>soundtrack.musical; Opera>classical.opera; Baroque>classical.baroque;
(17)>rock; 17>rock; (7)>hiphop; (13)>pop; (13)Pop>pop; (80)>folk; (20)>rock.alternative; (27)>electronic.downtempo;
(52)>electronic; (97)>classical.choral; (101)>other; (255)>-; (8)>jazz; (24)>soundtrack; (12)>-;
Hip-Hop>hiphop; Hip Hop>hiphop; hiphop>hiphop; HIP HOP>hiphop; R and B>rnb; RnB>rnb; R'n'B>rnb; Drum'n'Bass>electronic.dnb;
Drum & Bass>electronic.dnb; Rock'n'Roll>rock.rocknroll; Synthpop>pop.synth; Synth-Pop>pop.synth; Lo-Fi>electronic.lofi;
hip hop>hiphop; trap>hiphop.trap; trap music>hiphop.trap; italian hip hop>hiphop.italian_rap;
italian rap>hiphop.italian_rap; italian trap>hiphop.trap; drill>hiphop.drill; uk drill>hiphop.drill;
italian pop>pop.italian; italian indie>pop.itpop; indie italiano>pop.itpop; itpop>pop.itpop; indie>rock.indie;
cantautorato>cantautori; canzone d'autore>cantautori; neomelodico>italian.neomelodico;
canzone napoletana>italian.napoletana; liscio>italian.liscio; musica leggera italiana>italian.leggera;
alternative r&b>rnb.alternative; neo soul>rnb.neosoul; synth-pop>pop.synth; electropop>pop.electro;
pop rap>hiphop.pop; conscious hip hop>hiphop.conscious; cloud rap>hiphop.cloud; phonk>hiphop.phonk;
grunge>rock.grunge; punk rock>rock.punk; pop punk>rock.punk; post-punk>rock.new_wave; progressive rock>rock.progressive;
classic rock>rock.classic; thrash metal>metal.thrash; nu metal>metal.nu; metalcore>metal.metalcore;
symphonic metal>metal.symphonic; deep house>electronic.house; tech house>electronic.house; trip hop>electronic.downtempo;
ambient>electronic.ambient; dubstep>electronic.dubstep; italo disco>electronic.italodisco; eurodance>electronic.eurodance;
bossa nova>latin.bossa; smooth jazz>jazz.smooth; vocal jazz>jazz.vocal; delta blues>blues.delta; afrobeats>folk.world;
italian>-; italiano>-; seen live>-; 80s>-; 2000s>-; anni 80>-; worldwide>-; female vocalists>-; british>-;
80s pop>pop; italian rock>rock.italian; modern hard rock>rock; melodic hardcore punk>rock.punk; bubblegum pop>pop;
chill-out>electronic.downtempo; musica da camera>other; zydeco stomp>other;
Pop Rock>pop.rock; Hip Hop/RnB>hiphop+rnb; Funk / Soul>rnb; Folk, World, & Country>folk;
Stage & Screen>soundtrack; Classical Crossover>classical.opera; Trap>hiphop.trap; Gangsta>other;
Neo-Classical>classical.contemporary; Europop>other; Eurobeat>other; Schlager>pop.schlager; Vocal>-;
east coast hip hop>hiphop; alternative hip hop>hiphop; underground hip hop>hiphop; hardcore hip hop>hiphop;
Rock alternativo>rock.alternative; Rock progressivo>rock.progressive; Rock psichedelico>rock.psychedelic;
Rock sinfonico>rock; Pop español>pop; Rap conscious>hiphop.conscious; Rap romano>hiphop;
Original Soundtrack>soundtrack; OST>soundtrack; Film>soundtrack; Original Motion Picture Soundtrack>soundtrack;
Funk and Soul>rnb; Musica romantica>other; Música romántica>other; romantic classical>classical.romantic;
Roots music>other; roots reggae>reggae.roots; Chamber music>classical; Symphony>classical; Orchestral>classical;
UK garage>electronic; Minimal>electronic.techno; Jazz+Funk>jazz.fusion;
''';

String _show(List<GenreRef> refs) => refs.isEmpty ? '-' : [for (final r in refs) r.style ?? r.genre].join('+');

void main() {
  test('real labels give what they mean', () {
    final cases = [
      for (final c in _labels.split(';'))
        if (c.trim().isNotEmpty) c.trim().split('>'),
    ];
    expect(cases.length, greaterThanOrEqualTo(150));
    final wrong = [
      for (final [label, want] in cases)
        if (!want.split('|').contains(_show(lookupGenre(label)))) '$label: ${_show(lookupGenre(label))}, not $want',
    ];
    expect(wrong, isEmpty);
  });

  test('a label is read once', () {
    expect(identical(lookupGenre('Pop, Trap'), lookupGenre('Pop, Trap')), isTrue);
  });

  test('no name is in two places', () {
    final seen = <String, GenreRef>{};
    final twice = <String>[];
    for (final (name, ref) in genreAliases()) {
      final old = seen[genreKey(name)];
      if (old != null && old != ref) twice.add('$name: $old and $ref');
      seen[genreKey(name)] = ref;
      expect(genreKey(name), isNotEmpty, reason: name);
    }
    expect(twice, isEmpty);
  });

  test('every style has a parent, at most 18 big genres, ids have one level', () {
    expect(kBigGenres.length, lessThanOrEqualTo(18));
    expect(kBigGenres.keys.where((g) => g.contains('.')), isEmpty);
    for (final s in kStyles.keys) {
      expect(kBigGenres.keys, contains(genreOfStyle(s)), reason: s);
      expect(styleName(s), isNotEmpty);
    }
    final own = customStyleId('rock', ' Stoner di casa ');
    expect((genreOfStyle(own), styleName(own)), ('rock', 'Stoner di casa'));
  });
}
