import 'package:codecore/core/theme/cc_colors.dart';
import 'package:codecore/data/sort_spec.dart';
import 'package:codecore/l10n/app_localizations.dart';
import 'package:codecore/ui/theme/app_theme.dart';
import 'package:codecore/ui/theme/tokens.dart';
import 'package:codecore/ui/widgets/card_shelf.dart';
import 'package:codecore/ui/widgets/segmented_blocks.dart';
import 'package:codecore/ui/widgets/sort_bar.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> pump(WidgetTester t, Widget child) async {
    t.view.physicalSize = const Size(360, 800);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(
      theme: buildThemeFromColors(CcColors.notte, false),
      locale: const Locale('it'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(body: ListView(children: [child])),
    ));
  }

  testWidgets('on one line the unpicked blocks are filled, as tall as the picked one', (t) async {
    await pump(
      t,
      SegmentedBlocks<int>(
        items: const [BlockItem(value: 0, label: 'Uno'), BlockItem(value: 1, label: 'Due')],
        selected: 0,
        onChanged: (_) {},
      ),
    );
    final fill = find.byWidgetPredicate(
      (w) => w is DecoratedBox && (w.decoration as BoxDecoration).color == CcColors.notte.surface2,
    );
    expect(fill, findsNWidgets(2));
    expect(t.getSize(fill.first).height, greaterThanOrEqualTo(48));
  });

  testWidgets('on two lines the view switch stays on the sort line', (t) async {
    await pump(
      t,
      SortBar(
        countLabel: '320 brani in libreria',
        screen: ListScreen.albums,
        sort: const SortSpec(SortKey.year, true),
        onChanged: (_) {},
        trailing: const [SizedBox.square(key: ValueKey('view'), dimension: 48)],
      ),
    );
    final button = t.getRect(find.byKey(const ValueKey('sort-button')));
    expect(t.getTopLeft(find.text('320 brani in libreria')).dy, lessThan(button.top), reason: 'two lines');
    expect(t.getRect(find.byKey(const ValueKey('view'))).center.dy, button.center.dy);
  });

  testWidgets('a shelf of one-line titles keeps no room for a second line', (t) async {
    Future<double> height(List<String> titles) async {
      await pump(
        t,
        CardShelf(
          title: 'Scaffale',
          itemCount: titles.length,
          itemBuilder: (_, i) => ShelfCard(
            cover: const SizedBox.square(dimension: CcDims.shelfCard),
            title: titles[i],
            onTap: () {},
          ),
        ),
      );
      return t.getSize(find.byType(CardShelf)).height;
    }

    const long = 'Un titolo lungo che va su due righe';
    final one = await height(['Uno', 'Due']);
    // The longest title of the row counts, shown or not: no jumps while scrolling.
    final two = await height([...List.filled(20, 'Uno'), long]);
    expect(two - one, inInclusiveRange(10, 30));
    expect(t.takeException(), isNull);
  });
}
