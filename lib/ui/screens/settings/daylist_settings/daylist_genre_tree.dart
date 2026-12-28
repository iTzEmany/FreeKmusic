import 'package:material_ui/material_ui.dart';

import '../../../../core/genres/genre_pick.dart' show mergedGenre;
import '../../../../core/genres/genre_table.dart';
import '../../../../core/text_utils.dart';
import '../../../../data/db/app_database.dart' show GenreRule;
import '../../../../data/repositories/genre_pick_repository.dart' show GenreCount;
import '../../../../l10n/app_localizations.dart';
import '../../../../l10n/genre_names.dart';
import '../../../theme/tokens.dart';
import '../../../widgets/genre_sign.dart';

typedef DaylistGenre = ({String id, String name, List<({String id, String name})> styles});

/// The big genres with their styles, by name, as Libreria › Generi knows them: the user's renames and merges,
/// and the styles the user made ([library]). «Altri» is left out: it has no name to match.
List<DaylistGenre> daylistGenreTree(AppLocalizations l, Map<String, GenreRule> rules, List<GenreCount> library) {
  final into = {for (final r in rules.values) r.id: ?r.mergedInto};
  String name(String id) => genreLabelOf(l, id, rules[id]?.name);
  int byName(String a, String b) => searchFold(a).compareTo(searchFold(b));
  final styles = <String, List<({String id, String name})>>{};
  final all = {...kStyles.keys, for (final g in library) for (final s in g.styles) s.id};
  for (final s in all) {
    final shown = mergedGenre(genreOfStyle(s), s, into)!;
    if (shown.style == s) (styles[shown.genre] ??= []).add((id: s, name: name(s)));
  }
  return [
    for (final g in kBigGenres.keys)
      if (g != kOtherGenre && into[g] == null)
        (id: g, name: name(g), styles: (styles[g] ?? [])..sort((a, b) => byName(a.name, b.name))),
  ]..sort((a, b) => byName(a.name, b.name));
}

/// One big genre that opens on its styles, with the sign of its Libreria tile.
class DaylistGenreAccordion extends StatelessWidget {
  const DaylistGenreAccordion(this.genre, {super.key, required this.children, this.open = false});

  final DaylistGenre genre;
  final List<Widget> children;
  final bool open;

  @override
  Widget build(BuildContext context) => ExpansionTile(
    leading: GenreSignView(bigGenreSign(genre.id), size: CcDims.gap32, color: context.cc.accentSoft),
    title: Text(genre.name),
    subtitle: genre.styles.isEmpty
        ? null
        : Text(genre.styles.map((s) => s.name).join(', '), maxLines: 1, overflow: TextOverflow.ellipsis),
    initiallyExpanded: open,
    expandedCrossAxisAlignment: CrossAxisAlignment.start,
    children: children,
  );
}
