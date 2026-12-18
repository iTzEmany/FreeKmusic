# Fase 237 — Equalizzatore e nota Shazam

## Obiettivo
L'equalizzatore ha circa 10 preset per genere accanto al personalizzato, in una riga che scorre; sul computer la schermata dice che l'equalizzatore non è disponibile. La playlist «Da Shazam» spiega, nell'intestazione, come si riempie.

## Riferimenti
Piano: `../refactor/giro-dicembre/analisi.md` (F-1520, F-1521, F-1523). Closes F-1520, F-1521, F-1523.
Decisioni: «Equalizzatore (giro-dicembre)», «Nota «Da Shazam» (giro-dicembre)» (testo e conferma di D-515), FE-049 (preset per uscita).
Codice: `lib/core/audio/audio_prefs.dart:7` (`EqPreset`), `lib/services/audio/equalizer.dart:15, ~25-36` (`_curves`, `presetGains`), `just_audio_backend.dart:19-31, 236`, `settings_reader.dart:34` (`eqPresetPrefix`), `equalizer_screen.dart:30-112`, `piattaforme.md:144`; `shazam_providers.dart:16, 49-110` (uuid in `shazamPlaylistUuid`), `playlist_detail_screen.dart` (intestazione; stato vuoto :267-275 non adatto). Area: `../architettura/riproduzione.md`, `ui-e-design.md`.
Specifica visiva: `docs/storico/refactor/giro-dicembre/mockup/liste.html` (g equalizzatore, nota Shazam).
Rete: 230.7 (preset salvato per nome; nomi attuali e ripiego su `flat`).
**Attenzione**: i nomi dei valori di `EqPreset` sono permanenti (si salvano per nome): scegliere bene prima di scrivere il codice.

## Task
- [x] 237.1 Valori dell'enum e curve per genere (F-1520)
  - File: `audio_prefs.dart:7` (nuovi valori: `rock`, `pop`, `jazz`, `classical`, `electronic`, `hiphop`, `dance`, `acoustic`, `podcast`, `bassBoost`; `flat`, `bass`, `voice`, `treble`, `custom` restano), `equalizer.dart` (curve a 10 punti, interpolate su qualunque numero di bande), test `test/services/audio/equalizer_test.dart`.
  - Passi: 1) scrivere i nomi e annotarli nel commento di testa come definitivi; 2) curve entro ±12 dB (le bande del dispositivo di solito ±15); 3) test: ogni preset produce un valore per ogni banda per 5 e per 10 bande, dentro i limiti; 4) i valori di 230.7 per i vecchi preset invariati.
  - Comando mirato: `flutter test test/services/audio/equalizer_test.dart test/data/eq_preset_persistence_test.dart` + `flutter analyze`
  - Fatto quando: i 5 nomi vecchi si rileggono, un nome sconosciuto ricade su `flat`, i nuovi preset hanno curve valide.
- [x] 237.2 Chip dei preset in una riga che scorre (F-1520)
  - File: `equalizer_screen.dart:30-112` (se serve, nuovo `eq_preset_chips.dart` per i limiti D-873), ARB (nome di ogni preset nelle 6 lingue via `scripts/arb_add.py`, glossario; Rock, Pop, Jazz, Classica, Elettronica, Hip-hop, Dance, Acustica, Voce/Podcast, Bassi potenziati); test `test/ui/equalizer_screen_test.dart`.
  - Passi: 1) riga orizzontale scorrevole di chip (bersagli ≥ 48dp, Semantics con stato selezionato); 2) scegliere un preset applica le curve e lo salva per l'uscita corrente; 3) muovere una banda passa a «personalizzato» come oggi; 4) il chip selezionato viene portato in vista all'apertura.
  - Comando mirato: `flutter test test/ui/equalizer_screen_test.dart test/ui/a11y_guidelines_test.dart test/l10n/no_unused_keys_test.dart test/ui/no_hardcoded_strings_test.dart` + `flutter analyze`
  - Fatto quando: il test sceglie un preset di genere e legge i guadagni attesi; i testi sono nelle 6 lingue.
- [x] 237.3 Nota «non disponibile sul computer» (F-1521)
  - File: `equalizer_screen.dart`, ARB; test `test/ui/equalizer_screen_test.dart`.
  - Passi: 1) con `Equalizer` assente (computer) mostrare la nota al posto dei controlli e non offrire i preset; 2) su Android invariato; 3) testo nelle 6 lingue.
  - Comando mirato: `flutter test test/ui/equalizer_screen_test.dart test/ui/no_hardcoded_strings_test.dart` + `flutter analyze`
  - Fatto quando: il test su piattaforma desktop mostra la nota e nessuna chip.
- [x] 237.4 Nota nell'intestazione di «Da Shazam» (F-1523)
  - File: `playlist_detail_screen.dart` (intestazione), `shazam_providers.dart` (lettura dell'uuid, `readShazamPlaylistUuid`), ARB: «Qui trovi i brani che condividi da Shazam. Non c'è un collegamento automatico: da Shazam tocca Condividi e scegli FreeKmusic.» nelle 6 lingue; test `test/ui/shazam_note_test.dart`.
  - Passi: 1) la nota compare solo per la playlist con l'uuid di Shazam, non per le altre; 2) niente nello stato vuoto (la playlist non è mai vuota); 3) nessun collegamento automatico (D-515).
  - Comando mirato: `flutter test test/ui/shazam_note_test.dart test/ui/no_hardcoded_strings_test.dart` + `flutter analyze`
  - Fatto quando: il test mostra la nota nella playlist Shazam e non in una playlist qualunque.

## Criteri di fine fase
- Criteri comuni (230.8): `flutter analyze` pulito; `flutter test test/architecture/ratchet_test.dart`; `flutter gen-l10n` poi `flutter test test/l10n/no_unused_keys_test.dart test/ui/no_hardcoded_strings_test.dart`; `flutter test test/ui/a11y_guidelines_test.dart test/ui/accessibility_characterization_test.dart`.
- Guardie di 230 verdi; test di persistenza del preset verde; CI verde.

## Tocca a te
Sul Redmi (volume 0, `.claude/pilot.md` § Telefoni): scegliere qualche preset con un brano in riproduzione e controllare che l'equalizzatore risponda (ascolto a volume basso sotto la tua responsabilità; le prove automatiche non sentono il suono).

## Note di deviazione
- Un nome sconosciuto ricade su `flat` (come da 237.1 e `enumOf`), non su `custom` come dice il «come tornare indietro» di D-1051: `custom` senza guadagni salvati suona uguale a `flat`, ma `flat` evita un profilo «personalizzato» vuoto.
- I chip stanno in `lib/ui/screens/settings/eq_preset_chips.dart` (nuovo); `EqPreset` è ordinato con `custom` per ultimo (si salva per nome, l'ordine non conta).
- La nota «non disponibile sul computer» è una chiave nuova (`eqUnavailableDesktop`) solo per `Equalizer` assente; `eqUnavailable` resta per bande non lette.
- I guadagni delle curve per genere sono un punto di partenza, non misurati (tabella `_curves` in `equalizer.dart`).
- La nota Shazam legge l'uuid con `settingsStoreProvider.readShazamPlaylistUuid()` direttamente nella schermata (nessun nuovo provider).
