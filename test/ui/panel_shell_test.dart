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
}
