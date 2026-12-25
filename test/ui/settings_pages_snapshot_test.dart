// Flipped by F-1627 (fase 256): the settings tree is rebuilt (D-Impostazioni); the lists below are rewritten then.
import 'package:codecore/core/app_info.dart' show kAppVersion;
import 'package:codecore/core/platform.dart' show debugIsAndroidOverride, debugIsDesktopOverride;
import 'package:codecore/providers/chinese_dictionary_providers.dart' show cedictPathProvider;
import 'package:codecore/providers/settings_providers.dart';
import 'package:codecore/providers/stream_providers.dart' show streamCacheProvider;
import 'package:codecore/services/stream/stream_cache.dart';
import 'package:codecore/ui/screens/settings/settings_pages.dart';
import 'package:flutter/services.dart' show MethodChannel;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app_harness.dart';
import '../support/temp_dir.dart';

/// page › group › title of every ListTile / SwitchListTile of a settings page, in screen order.
List<String> _rows(WidgetTester t, SettingsPage page) {
  final out = <String>[];
  for (final e in find.descendant(of: find.byType(SettingsPageView), matching: find.byType(ListTile)).evaluate()) {
    String group = '-';
    e.visitAncestorElements((a) {
      if (a.widget is SettingsGroup) {
        group = (a.widget as SettingsGroup).title ?? '-';
        return false;
      }
      return true;
    });
    final title = (e.widget as ListTile).title;
    out.add('${page.name} › $group › ${title is Text ? (title.data ?? title.textSpan?.toPlainText() ?? '?') : '?'}');
  }
  return out;
}

/// The permission plugin answers «granted» (1): no real platform channel in tests.
void _grantPermissions(WidgetTester t) {
  const ch = MethodChannel('flutter.baseflow.com/permissions/methods');
  t.binding.defaultBinaryMessenger.setMockMethodCallHandler(ch, (c) async => c.method == 'checkPermissionStatus' ? 1 : null);
  addTearDown(() => t.binding.defaultBinaryMessenger.setMockMethodCallHandler(ch, null));
}

Future<List<String>> _snapshot(WidgetTester t, {required bool desktop}) async {
  _grantPermissions(t);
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
  final all = <String>[];
  for (final page in visibleSettingsPages) {
    final h = await Harness.create(t);
    await h.pump(t, Scaffold(body: SettingsPageView(page)), extraOverrides: [
      cedictPathProvider.overrideWith((_) => cedict),
      streamCacheProvider.overrideWithValue(StreamCache(tempDir('fkm_snap_cache_'))),
    ]);
    await t.pumpAndSettle();
    all.addAll(_rows(t, page));
    await h.dispose(t);
  }
  return all;
}

void main() {
  testWidgets('phone: every settings row, page › group › title', (t) async {
    final rows = await _snapshot(t, desktop: false);
    expect(rows, _phone);
  });

  testWidgets('desktop: every settings row, page › group › title', (t) async {
    final rows = await _snapshot(t, desktop: true);
    expect(rows, _desktop);
  });

  testWidgets('mobile data: with the main switch on, the 4 exceptions are grey (no handler) and their switches stay on', (t) async {
    _grantPermissions(t);
    debugIsDesktopOverride = false;
    debugIsAndroidOverride = true;
    addTearDown(() {
      debugIsDesktopOverride = null;
      debugIsAndroidOverride = null;
    });
    t.view.physicalSize = const Size(400, 4000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final h = await Harness.create(t);
    await h.pump(t, const Scaffold(body: SettingsPageView(SettingsPage.network)));
    ProviderScope.containerOf(t.element(find.byType(SettingsPageView)))
        .read(settingsProvider.notifier)
        .update((s) => s.copyWith(mobileData: true, mobileDataPrefetch: true, mobileDataEnrich: true, mobileDataSuggestions: true, mobileDataReleases: true));
    await t.pumpAndSettle();
    for (final k in ['prefetch', 'enrich', 'suggestions', 'releases']) {
      final tile = t.widget<SwitchListTile>(find.byKey(ValueKey('mobile-data-$k')));
      expect(tile.onChanged, isNull, reason: k);
      expect(tile.value, isTrue, reason: k);
    }
    expect(t.widget<SwitchListTile>(find.byKey(const ValueKey('mobile-data'))).onChanged, isNotNull);
    await h.dispose(t);
  });
}

const _phone = <String>[
  'appearance › Aspetto › Tema',
  'appearance › Aspetto › Importa tema',
  'appearance › Aspetto › Colore d’accento',
  'appearance › Aspetto › Dock e intestazioni sfocati',
  'appearance › Aspetto › Icona a tema',
  'appearance › Aspetto › Dimensione testo',
  'appearance › Aspetto › Modalità compatta',
  'appearance › Aspetto › Animazioni ridotte',
  'appearance › Aspetto › Copertina che ruota',
  'appearance › Aspetto › Barre',
  'appearance › Lingua › Italiano',
  'playback › Riproduzione › Passaggio tra i brani',
  'playback › Riproduzione › Si attiva dal pulsante shuffle (terzo tocco). Non disponibile per album in streaming, Jam e radio',
  'playback › Riproduzione › Un suggerito ogni 4 brani',
  'playback › Riproduzione › Dati mobili',
  'playback › Riproduzione › Spento: la casuale resta normale.',
  'playback › Riproduzione › Non mi piace',
  'playback › Riproduzione › Mostra il karaoke',
  'playback › Riproduzione › Registra la cronologia di ascolto',
  'playback › Riproduzione › Messaggio con «Annulla»',
  'playback › Riproduzione › Normalizza volume',
  'playback › Riproduzione › Metti in pausa quando il volume è a zero',
  'playback › Riprendi quando si collega › La coda riparte da dove era quando si collega il dispositivo scelto',
  'playback › Riprendi quando si collega › Serve il permesso Bluetooth per vedere i dispositivi',
  'library › Libreria › Aggiungi cartella',
  'library › Libreria › Riscansiona ora',
  'library › Memoria e streaming › Dove tieni la musica',
  'library › Memoria e streaming › Spazio per lo streaming',
  'library › Memoria e streaming › Offline automatico',
  'library › Memoria e streaming › Offline: 0 B',
  'library › Memoria e streaming › Qualità streaming',
  'library › Memoria e streaming › Libera spazio',
  'library › Pulizia libreria › Controllo libreria',
  'library › Pulizia libreria › Brani nascosti',
  'library › Pulizia libreria › Scrivi le modifiche nei file',
  'library › Pulizia libreria › Scrivi i tag nei file scaricati',
  'library › Pulizia libreria › Backup dei tag',
  'online › Online › Arricchisci tutta la libreria',
  'online › Online › Paese delle classifiche',
  'online › Online › Arricchimento automatico',
  'online › Online › Testi automatici',
  'online › Online › Curiosità automatiche',
  'online › Online › Metadati da Deezer',
  'online › Online › Riconosci dal suono (AcoustID)',
  'online › Online › Crediti e dettagli',
  'online › Nuove uscite › Segui in automatico i più ascoltati',
  'online › Nuove uscite › Notifiche delle nuove uscite',
  'online › Nuove uscite › Artisti uniti',
  'online › - › Aggiorna i podcast in background',
  'online › Download › Qualità download',
  'online › Download › yt-dlp …',
  'online › Download › Download contemporanei',
  'online › Download › Formato dei download',
  'online › Download › Svuota cache ricerche',
  'online › Download › Limite di velocità',
  'online › Daylist › Una playlist da 50 brani che cambia a ogni fascia del giorno. Tocca una fascia per sceglierne generi e umori.',
  'online › - › Genere e umore',
  'online › - › Ripristina i valori di serie',
  'online › - › Modelli e dizionari',
  'network › Dati mobili › Usa i dati mobili',
  'network › Anche con i dati mobili › Pre-carica',
  'network › Anche con i dati mobili › Arricchisci i dati',
  'network › Anche con i dati mobili › Suggeriti, Casuale+, Daylist',
  'network › Anche con i dati mobili › Nuove uscite',
  'network › Rete locale › Dispositivi',
  'network › Rete locale › Collegamento manuale',
  'network › Rete locale › Suggerisci di continuare qui',
  'network › Rete locale › Jam a distanza',
  'network › Rete locale › Impronta di questo dispositivo',
  'network › Rete locale › Nome dispositivo',
  'network › Jam sulla cassa › Jam sulla cassa',
  'backup › Salva e ripristina › Backup automatico',
  'backup › Salva e ripristina › Crea backup',
  'backup › Salva e ripristina › Ripristina da backup',
  'backup › - › Esporta playlist',
  'backup › - › Importa playlist',
  'backup › - › Trasloco',
  'advanced › Avanzate › Abbinamento sicuro da, 80%',
  'advanced › Avanzate › Da verificare da, 55%',
  'advanced › Avanzate › Ripristina i valori predefiniti',
  'advanced › Avanzate › Ripristina i valori ricordati',
  'advanced › Informazioni › Versione $kAppVersion',
  'advanced › Informazioni › Licenze',
  'advanced › Informazioni › CC-CEDICT',
  'advanced › Informazioni › Controlla aggiornamenti',
  'advanced › Informazioni › Novità della versione',
  'advanced › Informazioni › Controlla all’avvio',
  'advanced › Informazioni › Esporta log',
  'advanced › Informazioni › Segnala un problema',
];

const _desktop = <String>[
  'appearance › Aspetto › Tema',
  'appearance › Aspetto › Importa tema',
  'appearance › Aspetto › Colore d’accento',
  'appearance › Aspetto › Dock e intestazioni sfocati',
  'appearance › Aspetto › Dimensione testo',
  'appearance › Aspetto › Modalità compatta',
  'appearance › Aspetto › Animazioni ridotte',
  'appearance › Aspetto › Copertina che ruota',
  'appearance › Aspetto › Barre',
  'appearance › Lingua › Italiano',
  'playback › - › Passaggio tra i brani',
  'playback › - › Si attiva dal pulsante shuffle (terzo tocco). Non disponibile per album in streaming, Jam e radio',
  'playback › - › Un suggerito ogni 4 brani',
  'playback › - › Dati mobili',
  'playback › - › Spento: la casuale resta normale.',
  'playback › - › Non mi piace',
  'playback › - › Registra la cronologia di ascolto',
  'playback › - › Messaggio con «Annulla»',
  'playback › - › Normalizza volume',
  'playback › - › Metti in pausa quando il volume è a zero',
  'library › Libreria › Aggiungi cartella',
  'library › Libreria › Riscansiona ora',
  'library › Memoria e streaming › Dove tieni la musica',
  'library › Memoria e streaming › Spazio per lo streaming',
  'library › Memoria e streaming › Offline automatico',
  'library › Memoria e streaming › Offline: 0 B',
  'library › Memoria e streaming › Qualità streaming',
  'library › Memoria e streaming › Libera spazio',
  'library › Pulizia libreria › Controllo libreria',
  'library › Pulizia libreria › Brani nascosti',
  'library › Pulizia libreria › Scrivi le modifiche nei file',
  'library › Pulizia libreria › Scrivi i tag nei file scaricati',
  'library › Pulizia libreria › Backup dei tag',
  'online › Online › Arricchisci tutta la libreria',
  'online › Online › Paese delle classifiche',
  'online › Online › Arricchimento automatico',
  'online › Online › Testi automatici',
  'online › Online › Curiosità automatiche',
  'online › Online › Metadati da Deezer',
  'online › Online › Riconosci dal suono (AcoustID)',
  'online › Online › Crediti e dettagli',
  'online › Nuove uscite › Segui in automatico i più ascoltati',
  'online › Nuove uscite › Notifiche delle nuove uscite',
  'online › Nuove uscite › Artisti uniti',
  'online › - › Aggiorna i podcast in background',
  'online › Download › Cartella dei download',
  'online › Download › Qualità download',
  'online › Download › yt-dlp …',
  'online › Download › Download contemporanei',
  'online › Download › Formato dei download',
  'online › Download › Svuota cache ricerche',
  'online › Download › Limite di velocità',
  'online › Daylist › Una playlist da 50 brani che cambia a ogni fascia del giorno. Tocca una fascia per sceglierne generi e umori.',
  'online › - › Genere e umore',
  'online › - › Ripristina i valori di serie',
  'online › - › Modelli e dizionari',
  'network › - › Dispositivi',
  'network › - › Collegamento manuale',
  'network › - › Suggerisci di continuare qui',
  'network › - › Jam a distanza',
  'network › - › Impronta di questo dispositivo',
  'network › - › Nome dispositivo',
  'backup › Salva e ripristina › Backup automatico',
  'backup › Salva e ripristina › Crea backup',
  'backup › Salva e ripristina › Ripristina da backup',
  'backup › - › Esporta playlist',
  'backup › - › Importa playlist',
  'backup › - › Trasloco',
  'advanced › - › Chiudi nella barra di sistema',
  'advanced › Avanzate › Abbinamento sicuro da, 80%',
  'advanced › Avanzate › Da verificare da, 55%',
  'advanced › Avanzate › Ripristina i valori predefiniti',
  'advanced › Avanzate › Ripristina i valori ricordati',
  'advanced › Informazioni › Versione $kAppVersion',
  'advanced › Informazioni › Licenze',
  'advanced › Informazioni › CC-CEDICT',
  'advanced › Informazioni › Controlla aggiornamenti',
  'advanced › Informazioni › Novità della versione',
  'advanced › Informazioni › Controlla all’avvio',
  'advanced › Informazioni › Esporta log',
  'advanced › Informazioni › Segnala un problema',
  'shortcuts › Riproduzione › Riproduci o metti in pausa',
  'shortcuts › Riproduzione › Brano precedente',
  'shortcuts › Riproduzione › Brano successivo',
  'shortcuts › Riproduzione › Volume più basso',
  'shortcuts › Riproduzione › Volume più alto',
  'shortcuts › Navigazione › Indietro',
  'shortcuts › Navigazione › Avanti',
  'shortcuts › Navigazione › Ricarica la pagina',
  'shortcuts › Navigazione › Apri le impostazioni',
  'shortcuts › Cerca › Vai a Cerca',
  'shortcuts › Cerca › Cerca e incolla un link',
  'shortcuts › Applicazione › Mostra l’elenco delle scorciatoie',
  'shortcuts › Applicazione › Chiudi FreeKmusic',
];
