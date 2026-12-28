import 'dart:math';

import 'package:codecore/core/daylist/daylist_slots.dart';
import 'package:codecore/core/daylist/mood_table.dart';
import 'package:codecore/data/db/app_database.dart' show GenreRule;
import 'package:codecore/data/repositories/genre_pick_repository.dart' show ShownGenre;
import 'package:codecore/l10n/l10n_for.dart';
import 'package:codecore/services/daylist/daylist_builder.dart';
import 'package:codecore/services/daylist/daylist_genres.dart';
import 'package:codecore/services/daylist/daylist_taste.dart';
import 'package:codecore/ui/screens/daylist/daylist_labels.dart';
import 'package:flutter_test/flutter_test.dart';

import 'daylist_builder_test.dart' show track;

GenreShown s(String g, [String? style]) => (genre: 'g:$g', style: style == null ? null : 'g:$g.$style');

ShownGenre pick(String g, {String? style, String? genreName}) =>
    (genre: g, style: style == null ? null : '$g.$style', genreName: genreName, styleName: null);

/// A slot without taste, so every song passes.
DaylistConfig _open() {
  final d = DaylistConfig.defaults();
  return d.withSlot(5, d.slots[5].copyWith(prefer: {}, avoid: {}, moods: {}, sharePercent: 0));
}

Future<DaylistResult> _build(int songs, Map<int, ShownGenre> picks) => DaylistBuilder().build(
  DaylistInputs(
    config: _open(),
    moods: MoodTable.defaults(),
    now: () => DateTime(2026, 11, 9, 22, 30),
    random: Random(1),
    library: [for (var i = 1; i <= songs; i++) track(i, 'Raw tag')],
    plays: const [],
    picks: picks,
  ),
);

void main() {
  test('the style names a genre from two thirds of its songs, else the genre; never both', () {
    final dominant = [[s('rock', 'punk')], [s('rock', 'punk')], [s('rock')]];
    expect(daylistNameGenres(dominant), ['g:rock.punk']);
    final half = [[s('rock', 'punk')], [s('rock', 'grunge')]];
    expect(daylistNameGenres(half), ['g:rock']);
  });

  test('up to 3 labels, the most present genre first', () {
    final songs = [
      [s('pop')],
      for (var i = 0; i < 3; i++) [s('jazz')],
      for (var i = 0; i < 2; i++) [s('rock')],
      [s('latin')],
    ];
    expect(daylistNameGenres(songs), ['g:jazz', 'g:rock', 'g:pop']);
  });

  test('a song without a pick uses its tag; a tag naming a computed genre or style counts with it', () {
    final canonical = canonicalGenreKeys([pick('rock', style: 'grunge')]);
    expect(shownGenresOf(null, ['rock', 'sanremo'], canonical), [s('rock'), (genre: 'sanremo', style: null)]);
    expect(shownGenresOf(null, ['grunge'], canonical), [s('rock', 'grunge')]);
  });

  test('the name comes from the computed genre, not the file tag', () async {
    final r = await _build(20, {for (var i = 1; i <= 20; i++) i: pick('jazz', style: 'cool')});
    expect(r.genres, ['g:jazz.cool']);
    final l = l10nFor('it');
    expect(daylistName(l, 5, r.genres), 'Tarda sera, Cool jazz');
  });

  test('rename and merge: the label is the Library one', () async {
    // A merge arrives already applied in the pick (shown genre); a rename travels in the rules.
    final r = await _build(20, {for (var i = 1; i <= 20; i++) i: pick('rock', genreName: 'Chitarre')});
    final rules = {'rock': const GenreRule(id: 'rock', name: 'Chitarre')};
    expect(daylistName(l10nFor('it'), 5, r.genres, rules), 'Tarda sera, Chitarre');
    expect(daylistGenreLabel(l10nFor('it'), 'g:classical'), l10nFor('it').genreBigClassical);
  });

  test('a saved daylist from before keeps its tag names', () {
    expect(daylistName(l10nFor('it'), 5, ['lo-fi', 'Jazz']), 'Tarda sera, Lo-Fi, Jazz');
  });

  test('variety counts computed genres, though every file tag is the same', () async {
    // 60 rock songs first, then a few of two other genres.
    final picks = {for (var i = 1; i <= 66; i++) i: pick(i <= 60 ? 'rock' : i <= 63 ? 'jazz' : 'latin')};
    final r = await _build(66, picks);
    final genres = {for (final i in r.items) picks[i.track!.id]!.genre};
    expect(genres, {'rock', 'jazz', 'latin'});
  });

  test('a style with its own moods ignores its genre\'s; without, it takes the genre\'s', () {
    final table = MoodTable.defaults().withMoods('rock', {Mood.calm});
    final punk = pick('rock', style: 'punk');
    expect(tasteOf(const [], punk, table).moods, {Mood.calm});
    final own = table.withMoods('punk', {Mood.focus});
    expect(tasteOf(const ['rock'], punk, own).moods, {Mood.focus});
  });

  test('a style can be given its shipped moods while its genre has its own', () {
    final rock = genreNames('rock', null, MoodTable.defaults());
    var table = MoodTable.defaults().withMoods('rock', {Mood.calm});
    // As the settings do: add energetic to the inherited calm, then take calm off.
    for (final chosen in [{Mood.calm, Mood.energetic}, {Mood.energetic}]) {
      final punk = genreNames('rock.punk', null, table);
      table = table.withMoods(punk.known ?? punk.all.first, chosen);
    }
    table = MoodTable.fromJsonString(table.toJsonString());
    final punk = genreNames('rock.punk', null, table);
    final shown = moodsShown(table, rock, punk);
    expect(shown.moods, {Mood.energetic});
    expect(shown.inherited, isFalse);
    expect(tasteOf(const [], pick('rock', style: 'punk'), table).moods, {Mood.energetic});
  });

  test('moods and choices saved before the update still apply', () {
    final table = MoodTable.fromJsonString('{"classica":["cheerful"],"soul":["energetic"]}');
    expect(tasteOf(const [], pick('classical'), table).moods, {Mood.cheerful});
    expect(tasteOf(const [], pick('rnb'), table).moods, {Mood.energetic});
    expect(tasteOf(const [], pick('classical'), table).genres, contains('classica'));
    final l = l10nFor('it');
    expect(daylistChoiceLabel(l, 'classica', table, const {}), l.genreBigClassical);
    expect(daylistChoiceLabel(l, 'cantautorato', table, const {}), l.genreBigSongwriters);
    expect(daylistChoiceLabel(l, 'soul', table, const {}), 'Soul');
  });
}
