// The tree of the settings (fase 256, D-Impostazioni, `impostazioni.md`): page[/screen] › section › title.
import 'dart:io';

import 'package:codecore/core/app_info.dart' show kAppVersion;
import 'package:codecore/data/db/app_database.dart' show FoldersCompanion;
import 'package:codecore/providers/equalizer_providers.dart';
import 'package:codecore/core/platform.dart' show debugIsAndroidOverride, debugIsDesktopOverride;
import 'package:codecore/l10n/l10n_for.dart';
import 'package:codecore/providers/chinese_dictionary_providers.dart' show cedictPathProvider;
import 'package:codecore/providers/jam_gate_providers.dart';
import 'package:codecore/providers/jam_nearby_providers.dart' show jamBleAvailableProvider;
import 'package:codecore/providers/settings_providers.dart';
import 'package:codecore/providers/storage_providers.dart';
import 'package:codecore/providers/stream_providers.dart' show streamCacheProvider;
import 'package:codecore/core/audio/audio_prefs.dart' show TransitionMode;
import 'package:codecore/services/stream/stream_cache.dart';
import 'package:codecore/ui/screens/settings/registry/settings_registry.dart';
import 'package:codecore/ui/screens/settings/settings_pages.dart' show visibleSettingsPages;
import 'package:codecore/ui/screens/settings/settings_screen.dart';
import 'package:flutter/services.dart' show MethodChannel;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app_harness.dart';
import '../support/fake_equalizer.dart';
import '../support/temp_dir.dart';

const _contexts = {
  'android full': SettingsContext(android: true, desktop: false, full: true),
  'android lite': SettingsContext(android: true, desktop: false, full: false),
  'desktop full': SettingsContext(android: false, desktop: true, full: true),
  'desktop lite': SettingsContext(android: false, desktop: true, full: false),
};

const _androidOnly = {'O26', 'A7', 'R15', 'R16', 'R10', 'L1', 'N1', 'N2', 'N3', 'N4', 'N5', 'N16'};
const _desktopOnly = {'I1', 'S1'};
const _fullOnly = {'L5', 'O11', 'O9', 'O10', 'O15', 'O16', 'O18', 'O19'};

String _screen(SettingsEntry e) => e.advanced == null ? e.page.name : '${e.page.name}/${e.advanced!.name}';

List<String> _tree(SettingsContext ctx) {
  final l = l10nFor('it');
  return [
    for (final page in SettingsPage.values)
      for (final a in [null, ...SettingsAdvanced.values])
        for (final e in visibleEntries(page, a, ctx)) '${e.id} ${_screen(e)} › ${e.section.name} › ${e.title(l)}',
  ];
}

String _idOf(Element e) => (e.widget.key! as ValueKey<String>).value.substring('setting-'.length);

/// The ids of the rows on screen, top to bottom; every row belongs to an entry.
List<String> _ids(WidgetTester t) {
  final view = find.byType(SettingsPageView).last;
  for (final row in find.descendant(of: view, matching: find.byType(ListTile)).evaluate()) {
    var owned = false;
    row.visitAncestorElements((a) {
      final k = a.widget.key;
      owned = k is ValueKey<String> && k.value.startsWith('setting-');
      return !owned;
    });
    final key = row.widget.key;
    expect(owned || (key is ValueKey<String> && key.value.startsWith('settings-more-')), isTrue,
        reason: '${(row.widget as ListTile).title}');
  }
  return [
    for (final e in find
        .descendant(
            of: view,
            matching: find.byWidgetPredicate(
                (w) => w.key is ValueKey<String> && (w.key! as ValueKey<String>).value.startsWith('setting-')))
        .evaluate())
      _idOf(e),
  ];
}

void main() {
  for (final MapEntry(key: name, value: ctx) in _contexts.entries) {
    test('the tree: $name', () {
      final expected = [
        for (final row in _android)
          if ((ctx.android || !_androidOnly.contains(row.split(' ').first)) &&
              (ctx.full || !_fullOnly.contains(row.split(' ').first)))
            row,
      ];
      final got = _tree(ctx);
      expect([for (final r in got) if (!_desktopOnly.contains(r.split(' ').first)) r], expected);
      expect([for (final r in got) r.split(' ').first].where(_desktopOnly.contains), ctx.desktop ? ['I1', 'S1'] : isEmpty);
    });
  }

  test('each entry is where the table of impostazioni.md puts it', () {
    const pages = {
      'Aspetto': 'appearance',
      'Riproduzione': 'playback',
      'Libreria': 'library',
      'Online e download': 'online',
      'Daylist (pagina propria)': 'daylist',
      'Rete e dispositivi': 'network',
      'Backup': 'backup',
      'Informazioni e aiuto': 'about',
      'Scorciatoie (PC)': 'shortcuts',
    };
    final table = <String, String>{};
    for (final line in File('docs/storico/refactor/giro-natale/impostazioni.md').readAsLinesSync()) {
      final cells = line.split('|').map((c) => c.trim()).toList();
      if (cells.length < 9 || !RegExp(r'^[A-Z]\d+$').hasMatch(cells[1])) continue;
      final proposed = cells[7];
      final av = RegExp(r'^AV(\d)').firstMatch(proposed)?.group(1);
      table[cells[1]] = av != null ? 'av$av' : (proposed == 'Daylist' ? 'avd' : pages[proposed]!);
    }
    // R5, R7, R8 are the subtitle of R6, O17 is part of O14 (F-1627); A13 (player bars) L19 (trash) and O24 (genre sources) are newer than the table.
    table.removeWhere((id, _) => const {'R5', 'R7', 'R8', 'O17', 'O21'}.contains(id));
    table['A11'] = 'appearance'; // D-1550: both moved to the first page
    table['A13'] = 'appearance';
    table['L19'] = 'library';
    table['O24'] = 'online';
    table['O25'] = 'daylist';
    table['O26'] = 'online';
    expect({for (final e in settingsEntries) e.id: e.advanced?.name ?? e.page.name}, table);
  });

  for (final desktop in [false, true]) {
    testWidgets('from the index every row is on one screen, at most 2 steps away (${desktop ? 'desktop' : 'phone'})',
        (t) async {
      const channel = MethodChannel('flutter.baseflow.com/permissions/methods');
      // «Denied», so that the permission row shows.
      t.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (c) async => c.method == 'checkPermissionStatus' ? 0 : null);
      addTearDown(() => t.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, null));
      debugIsDesktopOverride = desktop;
      debugIsAndroidOverride = !desktop;
      addTearDown(() {
        debugIsDesktopOverride = null;
        debugIsAndroidOverride = null;
      });
      t.view.physicalSize = Size(desktop ? 1280 : 400, 9000);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final cedict = tempFile('cedict.gz').path;
      final h = await Harness.create(t);
      await h.pump(t, const Scaffold(body: SettingsScreen()), extraOverrides: [
        cedictPathProvider.overrideWith((_) => cedict),
        streamCacheProvider.overrideWithValue(StreamCache(tempDir('fkm_snap_cache_'))),
        jamBleAvailableProvider.overrideWithValue(true),
        equalizerProvider.overrideWithValue(FakeEq()),
        // An SD card: without one a phone has no «Dove salvare i download» row.
        sdVolumesProvider.overrideWith((_) async => ['/storage/1234-ABCD/Android/data/app/files']),
      ]);
      await t.runAsync(() => h.db.into(h.db.folders).insert(FoldersCompanion.insert(path: '/m', addedAt: 1)));
      final c = ProviderScope.containerOf(t.element(find.byType(SettingsScreen)));
      // The rows that only show with their switch on, or with something to list.
      c.read(settingsProvider.notifier).update((s) => s.copyWith(offlineAuto: true, transition: TransitionMode.crossfade));
      c.read(jamGateProvider).block('abcdefgh', 'Mario Blocked');
      await t.pumpAndSettle();

      final seen = <String>[];
      for (final page in visibleSettingsPages) {
        final entry = find.byKey(ValueKey('settings-card-${page.name}'));
        await t.tap(entry);
        await t.pumpAndSettle();
        seen.addAll(_ids(t));
        final more = [
          for (final a in SettingsAdvanced.values)
            if (a.page == page && find.byKey(ValueKey('settings-more-${a.name}')).evaluate().isNotEmpty) a,
        ];
        for (final a in more) {
          await t.tap(find.byKey(ValueKey('settings-more-${a.name}')));
          await t.pumpAndSettle();
          seen.addAll(_ids(t));
          Navigator.of(t.element(find.byType(SettingsPageView).last)).pop();
          await t.pumpAndSettle();
        }
        if (!desktop) {
          Navigator.of(t.element(find.byType(SettingsPageView).last)).pop();
          await t.pumpAndSettle();
        }
      }

      // Hidden here: no release repository, no paired device, no custom theme, no Bluetooth association.
      const nothingToShow = {'A3', 'N14', 'R16'};
      final ctx = SettingsContext(android: !desktop, desktop: desktop, full: true);
      final expected = [
        for (final e in settingsEntries)
          if (e.visibleIn(ctx) && !nothingToShow.contains(e.id)) e.id,
      ];
      expect(seen.toSet(), hasLength(seen.length), reason: 'an entry on two screens');
      expect(seen.toSet().difference(nothingToShow), expected.toSet());
      await h.dispose(t);
    });
  }
}

final _android = <String>[
  'A1 appearance › themeColors › Tema',
  'A5 appearance › themeColors › Colore d’accento',
  'A8 appearance › textLanguage › Dimensione testo',
  'A12 appearance › textLanguage › Lingua',
  'A10 appearance › motion › Animazioni ridotte',
  'A11 appearance › motion › Copertina che ruota',
  'A13 appearance › motion › Barre di frequenza',
  'A6 appearance/av1 › barsIcon › Barre sfocate',
  'A7 appearance/av1 › barsIcon › L’icona dell’app cambia colore',
  'A9 appearance/av1 › lists › Elenchi più stretti',
  'A2 appearance/av1 › myThemes › Crea un tema tuo',
  'A3 appearance/av1 › myThemes › Tema personalizzato',
  'A4 appearance/av1 › myThemes › Importa tema',
  'R1 playback › sound › Equalizzatore',
  'R13 playback › sound › Stesso volume per tutti i brani',
  'R2 playback › transition › Tra un brano e l’altro',
  'R3 playback › transition › Durata della dissolvenza',
  'R15 playback › headphones › Riparti quando collego le cuffie',
  'R16 playback › headphones › Riprendi da solo',
  'R10 playback › player › Mostra il karaoke',
  'R4 playback/av2 › transition › Non sfumare nello stesso album',
  'R6 playback/av2 › shufflePlus › Casuale+: ogni quanti brani',
  'R9 playback/av2 › excluded › Brani e artisti esclusi',
  'R11 playback/av2 › history › Ricorda cosa ascolto',
  'R12 playback/av2 › history › Dopo un’azione mostra «Annulla»',
  'R14 playback/av2 › volume › Metti in pausa quando il volume è a zero',
  'I5 playback/av2 › volume › Rimetti velocità, ritardo e karaoke come all’inizio',
  'L1 library › folders › Permesso di leggere l’audio',
  'L2 library › folders › Cartelle musicali',
  'L3 library › folders › Aggiungi cartella',
  'L4 library › folders › Cerca nuovi brani',
  'L5 library › streaming › Dove tieni la musica',
  'L6 library › streaming › Spazio per lo streaming',
  'L12 library › streaming › Qualità streaming',
  'L13 library › spaceChecks › Libera spazio',
  'L14 library › spaceChecks › Controllo libreria',
  'L19 library › spaceChecks › Cestino dell’app',
  'L15 library/av3 › files › Brani nascosti',
  'L16 library/av3 › files › Salva le modifiche dentro i file musicali',
  'L17 library/av3 › files › Scrivi i tag nei file scaricati',
  'L18 library/av3 › files › Copie dei file prima della modifica',
  'I2 library/av3 › importing › Importazione: quando fidarsi senza chiedere',
  'I3 library/av3 › importing › Importazione: quando chiedere conferma',
  'I4 library/av3 › importing › Valori predefiniti dell’importazione',
  'L7 library/av4 › offline › Scarica da solo i brani delle liste',
  'L8 library/av4 › offline › Liste da tenere offline',
  'L9 library/av4 › offline › Spazio per l’Offline',
  'L10 library/av4 › offline › Scarica ora',
  'L11 library/av4 › offline › Offline: spazio usato',
  'O25 daylist › daylistMeasure › Misura di ritmo e intensità',
  'O20 daylist › daylistSlots › Fasce del giorno',
  'O22 daylist/avd › daylistMore › Ripristina i valori di serie',
  'O1 online › songData › Completa i dati di tutti i brani',
  'O3 online › songData › Completa da solo i brani nuovi',
  'O26 online › songData › Continua in background',
  'O4 online › songData › Testi automatici',
  'O24 online › songData › Fonti dei generi',
  'O2 online › charts › Paese delle classifiche',
  'O13 online › download › Dove salvare i download',
  'O14 online › download › Qualità dei download',
  'O5 online/av6 › onlineData › Curiosità automatiche',
  'O6 online/av6 › onlineData › Copertine e numeri di traccia da Deezer',
  'O7 online/av6 › onlineData › Riconosci i brani dal suono',
  'O8 online/av6 › onlineData › Autori e produttori dei brani',
  'O11 online/av6 › onlineData › Artisti uniti',
  'O23 online/av6 › onlineData › Traduzioni e dizionari scaricati',
  'O9 online/av7 › newReleases › Segui in automatico i più ascoltati',
  'O10 online/av7 › newReleases › Notifiche delle nuove uscite',
  'O12 online/av7 › podcast › Aggiorna i podcast in background',
  'O15 online/av8 › downloader › Programma di download',
  'O16 online/av8 › downloader › Download contemporanei',
  'O18 online/av8 › downloader › Limite di velocità',
  'O19 online/av8 › downloader › Svuota cache ricerche',
  'N1 network › mobileData › Usa i dati mobili',
  'N6 network › otherDevices › Dispositivi',
  'N8 network › otherDevices › Suggerisci di continuare qui',
  'N13 network › otherDevices › Nome dispositivo',
  'N2 network/av5 › exceptions › Pre-carica i brani in coda',
  'N3 network/av5 › exceptions › Completa i dati anche con i dati mobili',
  'N4 network/av5 › exceptions › Suggeriti, Casuale+ e Daylist',
  'N5 network/av5 › exceptions › Nuove uscite',
  'N7 network/av9 › connection › Collega a mano',
  'N9 network/av9 › connection › Jam via internet',
  'N10 network/av9 › jam › Cerca Jam vicine',
  'N11 network/av9 › jam › Accetta gli amici senza chiedere',
  'N12 network/av9 › thisDevice › Codice di controllo di questo dispositivo',
  'N14 network/av9 › devices › Dispositivi associati',
  'N15 network/av9 › devices › Dispositivi bloccati',
  'N16 network/av9 › speakerJam › Jam sulla cassa',
  'B1 backup › backupCopy › Backup automatico',
  'B2 backup › backupCopy › Crea backup',
  'B3 backup › backupCopy › Ripristina da backup',
  'B4 backup › playlists › Esporta playlist',
  'B5 backup › playlists › Importa playlist',
  'B6 backup › otherDevice › Sposta tutto su un altro dispositivo',
  'I6 about › version › Versione $kAppVersion',
  'I10 about › version › Novità della versione',
  'I9 about › version › Controlla aggiornamenti',
  'I11 about › version › Controlla all’avvio',
  'I7 about › version › Licenze',
  'I8 about › version › CC-CEDICT',
  'I12 about › help › Esporta diagnostica',
  'I13 about › help › Segnala un problema',
];
