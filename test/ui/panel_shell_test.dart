import 'package:flutter/rendering.dart';
import 'package:codecore/ui/theme/cover_tint.dart';
import 'dart:math' as math;
import 'package:codecore/core/theme/cc_colors.dart';
import 'package:codecore/l10n/app_localizations.dart';
import 'package:codecore/ui/theme/app_theme.dart';
import 'package:codecore/ui/widgets/panel_shell.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const _tabs = [
  PanelTab(icon: Icons.lyrics_rounded, label: 'Testo'),
  PanelTab(icon: Icons.lightbulb_rounded, label: 'Curiosità'),
  PanelTab(icon: Icons.people_rounded, label: 'Crediti'),
  PanelTab(icon: Icons.queue_music_rounded, label: 'Coda'),
];

Future<void> _pump(
  WidgetTester t,
  Widget child, {
  double scale = 1,
  bool still = false,
  VisualDensity? density,
}) async {
  t.view.physicalSize = const Size(360, 640);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final theme = buildThemeFromColors(CcColors.notte, false);
  await t.pumpWidget(
    MaterialApp(
      theme: theme.copyWith(visualDensity: density),
      locale: const Locale('it'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      builder: (c, app) => MediaQuery(
        data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(scale), disableAnimations: still),
        child: app!,
      ),
      home: Scaffold(body: child),
    ),
  );
}

PanelShell _shell({bool docked = false, VoidCallback? onClose, ValueChanged<int>? onTab, Widget? body}) => PanelShell(
  tabs: _tabs,
  selected: 1,
  docked: docked,
  onClose: onClose,
  onTab: onTab,
  child: PanelPage(
    title: 'Curiosità',
    subtitle: 'Wikipedia',
    actions: const [PanelAction(icon: Icons.refresh_rounded, label: 'Aggiorna')],
    body: body ?? const SizedBox(),
  ),
);

final _handle = find.byWidgetPredicate((w) => w is Container && w.constraints?.maxWidth == 40);

class _Stateful extends StatefulWidget {
  const _Stateful();

  @override
  State<_Stateful> createState() => _StatefulState();
}

class _StatefulState extends State<_Stateful> {
  @override
  Widget build(BuildContext context) => const SizedBox.square(dimension: 48);
}

void main() {
  testWidgets('actions keep their State across the compact flip, both ways', (t) async {
    await _pump(t, const PanelShell(child: PanelPage(title: 'Testo', actions: [_Stateful()], body: SizedBox())));
    t.view.physicalSize = const Size(360, 800);
    await t.pump();
    final state = t.state(find.byType(_Stateful));
    for (final size in const [Size(800, 360), Size(360, 800)]) {
      t.view.physicalSize = size;
      await t.pump();
      expect(t.state(find.byType(_Stateful)), same(state), reason: '$size');
    }
  });

  testWidgets('title, first action and close edge: 16 dp; same title height with or without subtitle', (t) async {
    Future<Offset> title(String? subtitle) async {
      await _pump(
        t,
        PanelShell(
          onClose: () {},
          child: PanelPage(
            title: 'Coda',
            subtitle: subtitle,
            actions: const [PanelAction(icon: Icons.refresh_rounded, label: 'Aggiorna')],
            body: const SizedBox(),
          ),
        ),
      );
      return t.getTopLeft(find.text('Coda'));
    }

    final withSubtitle = await title('7 brani');
    expect(withSubtitle.dx, 16);
    expect(t.getTopLeft(find.byIcon(Icons.refresh_rounded)).dx, 16);
    expect(await title(null), withSubtitle);
  });

  // The test font is as wide as it is tall: 145 % is checked on the phone.
  testWidgets('a long tab label goes on two lines and the tabs stay level', (t) async {
    await _pump(
      t,
      const PanelShell(
        tabs: [
          PanelTab(icon: Icons.history_rounded, label: 'Appena passati'),
          PanelTab(icon: Icons.radio_rounded, label: 'Radio salvate'),
          PanelTab(icon: Icons.bar_chart_rounded, label: 'Simili'),
          PanelTab(icon: Icons.queue_music_rounded, label: 'Coda'),
        ],
        child: SizedBox(),
      ),
    );
    t.view.physicalSize = const Size(420, 800); // the test font's letters are as wide as they are tall
    await t.pump();
    for (final label in ['Appena passati', 'Radio salvate']) {
      expect(t.renderObject<RenderParagraph>(find.text(label)).didExceedMaxLines, isFalse, reason: label);
    }
    final heights = [
      for (final label in ['Appena passati', 'Coda'])
        t.getSize(find.ancestor(of: find.text(label), matching: find.byType(InkWell))).height,
    ];
    expect(heights.first, heights.last);
    expect(t.getSize(find.text('Appena passati')).height, greaterThan(t.getSize(find.text('Coda')).height));
  });

  testWidgets('header, selected tab, 48 dp targets, tab and close callbacks', (t) async {
    final semantics = t.ensureSemantics();
    var closed = 0;
    final tapped = <int>[];
    await _pump(t, _shell(onClose: () => closed++, onTab: tapped.add));

    expect(t.getSemantics(find.text('Curiosità').first), isSemantics(isHeader: true));
    expect(t.getSemantics(find.text('Curiosità').last), isSemantics(isButton: true, isSelected: true));
    expect(t.getSemantics(find.text('Testo')), isSemantics(isButton: true, isSelected: false, hasTapAction: true));
    expect(find.bySemanticsLabel('Pannelli'), findsOneWidget);
    for (final tab in _tabs) {
      final size = t.getSize(find.ancestor(of: find.text(tab.label).last, matching: find.byType(InkWell)));
      expect(size.width, greaterThanOrEqualTo(48));
      expect(size.height, greaterThanOrEqualTo(56));
    }
    expect(_handle, findsOneWidget);
    await t.tap(find.text('Coda'));
    await t.tap(find.byTooltip('Chiudi'));
    expect(tapped, [3]);
    expect(closed, 1);
    semantics.dispose();
  });

  testWidgets('docked has no handle; no onClose, no «Chiudi»; no tabs, no bar', (t) async {
    await _pump(t, _shell(docked: true));
    expect(_handle, findsNothing);
    expect(find.byTooltip('Chiudi'), findsNothing);
    await _pump(t, const PanelShell(child: PanelPage(subtitle: 'solo', body: SizedBox())));
    expect(find.text('solo'), findsOneWidget);
    expect(find.byType(InkWell), findsNothing);
  });

  testWidgets('compact density keeps the action at 48x48', (t) async {
    await _pump(
      t,
      const Align(child: PanelAction(icon: Icons.add, label: 'x')),
      density: VisualDensity.compact,
    );
    final size = t.getSize(find.byType(TextButton));
    expect(size.width, greaterThanOrEqualTo(48));
    expect(size.height, greaterThanOrEqualTo(48));
  });

  testWidgets('states: live region for loading and error, buttons call back', (t) async {
    final semantics = t.ensureSemantics();
    var n = 0;
    await _pump(t, PanelState.loading(title: 'Cerco', actionLabel: 'Annulla', onAction: () => n++));
    expect(t.getSemantics(find.text('Cerco')), isSemantics(isLiveRegion: true));
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await t.tap(find.text('Annulla'));

    await _pump(t, const PanelState.loading(title: 'Cerco'), still: true);
    expect(find.byType(CircularProgressIndicator), findsNothing);

    await _pump(t, PanelState.error(title: 'Errore', retryLabel: 'Riprova', onRetry: () => n++));
    expect(t.getSemantics(find.text('Errore')), isSemantics(isLiveRegion: true));
    await t.tap(find.text('Riprova'));

    await _pump(
      t,
      PanelState.empty(icon: Icons.info, title: 'Vuoto', secondaryLabel: 'Ancora', onSecondary: () => n++),
    );
    expect(t.getSemantics(find.text('Vuoto')), isSemantics(isLiveRegion: false));
    await t.tap(find.text('Ancora'));
    expect(n, 3);
    semantics.dispose();
  });

  testWidgets('text 200 % at 360x640: no overflow, also inside a scroll view', (t) async {
    final state = PanelState.empty(
      icon: Icons.info,
      title: 'Nessun testo per questo brano',
      message: 'Puoi cercarlo online o scriverlo tu.',
      actionLabel: 'Cerca testo',
      onAction: () {},
      secondaryLabel: 'Scrivi',
      onSecondary: () {},
    );
    await _pump(t, _shell(onClose: () {}, body: state), scale: 2);
    expect(t.takeException(), isNull);
    await _pump(
      t,
      _shell(
        body: ListView(
          children: [
            const PanelSection(title: 'Simili a un titolo molto lungo', tag: 'Casuale', trailing: '18, di cui 4 in libreria'),
            const PanelSubhead('Autori'),
            state,
          ],
        ),
      ),
      scale: 2,
    );
    expect(t.takeException(), isNull);
  });

  testWidgets('states are centred, with their button icons; a repeat is outlined', (t) async {
    await _pump(
      t,
      PanelState.empty(
        icon: Icons.info,
        title: 'Nulla',
        message: 'Riprova più tardi.',
        actionLabel: 'Ancora',
        actionIcon: Icons.refresh_rounded,
        actionOutlined: true,
        onAction: () {},
        secondaryLabel: 'Su',
        secondaryIcon: Icons.edit_rounded,
        onSecondary: () {},
      ),
    );
    for (final f in [find.byIcon(Icons.info), find.text('Nulla'), find.text('Riprova più tardi.')]) {
      expect(t.getCenter(f).dx, closeTo(180, 1));
    }
    final a = t.getRect(find.widgetWithText(OutlinedButton, 'Ancora'));
    final b = t.getRect(find.widgetWithText(OutlinedButton, 'Su'));
    expect((a.left + b.right) / 2, closeTo(180, 1));
    expect(find.byType(FilledButton), findsNothing);
    expect(find.byIcon(Icons.refresh_rounded), findsOneWidget);
    expect(find.byIcon(Icons.edit_rounded), findsOneWidget);

    await _pump(t, PanelState.error(title: 'Errore', retryLabel: 'Riprova', onRetry: () {}));
    expect(find.widgetWithText(FilledButton, 'Riprova'), findsOneWidget);
    expect(find.byIcon(Icons.refresh_rounded), findsOneWidget);
  });

  testWidgets('labelled action with its own spoken name: 48 dp, muted', (t) async {
    final semantics = t.ensureSemantics();
    var n = 0;
    await _pump(t, Align(child: PanelAction(icon: Icons.more_vert, label: 'Altro', semanticsLabel: 'Altro sul testo', onPressed: () => n++)));
    final size = t.getSize(find.byType(TextButton));
    expect(size.width, greaterThanOrEqualTo(48));
    expect(size.height, greaterThanOrEqualTo(48));
    expect(t.getSemantics(find.byType(PanelAction)), isSemantics(isButton: true, label: 'Altro sul testo', hasTapAction: true));
    expect(t.renderObject<RenderParagraph>(find.text('Altro')).text.style!.color, CcColors.notte.textMuted);
    await t.tap(find.byTooltip('Altro sul testo'));
    expect(n, 1);
    semantics.dispose();
  });

  test('tinted panel theme: surfaces from the tint, secondary text at 4.5:1, also on the worst covers', () {
    double ratio(Color a, Color b) {
      final x = a.computeLuminance(), y = b.computeLuminance();
      return (math.max(x, y) + 0.05) / (math.min(x, y) + 0.05);
    }

    for (final colors in [CcColors.notte, CcColors.chiaro]) {
      final base = buildThemeFromColors(colors, false);
      expect(panelTheme(base, null), same(base));
      final covers = [const Color(0xFF2D5A8C), const Color(0xFFFFE000), const Color(0xFF00C060), const Color(0xFF1020FF)];
      for (final cover in covers) {
        final tint = heroTint(cover, colors.heroBase, light: colors.isLight);
        final theme = panelTheme(base, tint);
        final cc = theme.extension<CcColors>()!;
        expect(cc.surface1, pageLayer(colors.copyWith(bg: tint), 0));
        expect(theme.textTheme.bodyMedium!.color, cc.textMuted);
        for (final on in [cc.bg, cc.surface1, cc.surface2]) {
          for (final fg in [cc.textMuted, cc.text, cc.accentSoft, cc.accent]) {
            expect(ratio(fg, on), greaterThanOrEqualTo(4.5), reason: '${colors.isLight} $cover $fg on $on');
          }
        }
        expect(cc.separator, isNot(cc.surface1));
        // Lines follow the tint; the border is the only shape of an outlined button.
        expect(theme.dividerTheme.color, cc.surface3);
        expect(theme.textButtonTheme.style!.foregroundColor!.resolve({}), cc.accentSoft);
        final border = theme.outlinedButtonTheme.style!.side!.resolve({})!.color;
        for (final on in [cc.bg, cc.surface1, cc.surface2]) {
          expect(ratio(border, on), greaterThanOrEqualTo(3), reason: '${colors.isLight} $cover border on $on');
        }
        // Filled buttons keep the theme's accent; a fill in the derived one still reads with onAccent.
        expect(theme.filledButtonTheme, base.filledButtonTheme);
        expect(ratio(cc.onAccent, cc.accent), greaterThanOrEqualTo(math.min(4.5, ratio(colors.onAccent, colors.accent))));
      }
    }
  });

  testWidgets('tinted and compact at 200 %: a state still fits', (t) async {
    await _pump(
      t,
      Builder(
        builder: (context) => Theme(
          data: panelTheme(Theme.of(context), const Color(0xFF111B2B)),
          child: SizedBox(
            height: 300,
            child: _shell(
              onClose: () {},
              body: PanelState.empty(
                icon: Icons.info,
                title: 'Nessun testo per questo brano',
                actionLabel: 'Cerca testo',
                actionIcon: Icons.search_rounded,
                onAction: () {},
              ),
            ),
          ),
        ),
      ),
      scale: 2,
    );
    expect(t.takeException(), isNull);
  });

}
