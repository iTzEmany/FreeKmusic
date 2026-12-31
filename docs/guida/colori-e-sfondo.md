# Colori e sfondo

Impostazioni → **Aspetto** → **Tema**. Oltre a «Notte viola», «Nero puro» e «Chiaro» puoi fare i tuoi temi: ogni colore è tuo.

**Sistema** segue la luminosità del telefono o del computer: Chiaro quando il sistema è chiaro, Notte viola quando è scuro, e cambia subito senza riavviare l'app. I riquadri di «Notte viola» e «Nero puro» si distinguono a colpo d'occhio.

**Sfondo del PC** (solo Linux) segue i colori dello sfondo del computer: compare quando uno script del desktop scrive il file `~/.config/freekmusic/themes/wallpaper.json` (o sotto `$XDG_CONFIG_HOME`) e cambia colori appena il file cambia, senza riavviare. Non si modifica né si esporta, e resta su questo computer (non si sincronizza).

## Fare un tema
1. Tocca **Nuovo tema** (il «+»): parte da una copia del tema che stai usando.
2. Dai un **nome** e guarda l'**anteprima**: cambia mentre scegli.
3. Scegli «Parti da» (Notte viola, Nero puro o Chiaro): sono i colori che restano se non li tocchi.
4. **Semplice**: tre colori — sfondo, accento, testo. Tutti gli altri (le superfici delle schede, i testi secondari, il colore sopra l'accento, lo sfondo del lettore) li calcola l'app da questi.
   **Avanzata**: tutti e dodici, uno per uno. Un colore che cambi a mano non viene più ricalcolato; il pulsante «Ripristina» accanto torna al calcolo automatico.
5. Tocca un colore per aprire il **selettore**: trascina nel quadrato, muovi la tonalità, oppure scrivi il codice (`#RRGGBB`). Sotto restano i colori usati di recente.
6. **Salva**: il tema si applica subito. Uscendo senza salvare l'app ti chiede se scartare le modifiche.

Se lo sfondo scelto è chiaro, il tema diventa «chiaro» da solo (testo scuro, icone scure).

## Leggibilità
Sotto i colori vedi quattro coppie (testo su sfondo, testo secondario su superficie, testo sull'accento, accento su sfondo) con il rapporto di contrasto. Se una è **poco leggibile** compare **Correggi**, che sposta il colore quanto basta. Non è obbligatorio: puoi salvare anche un tema poco leggibile; se ti perdi, in Impostazioni scegli uno dei tre temi di base.

## Sfondo delle pagine
- **Tinta unita**: il colore di sfondo.
- **Sfumatura**: dal colore di sfondo a un «colore finale», con la direzione che vuoi.
- **Immagine**: scegli una foto; l'app ne tiene una copia ridotta (lato lungo 1600 px) e puoi regolare **oscuramento** e **sfocatura** perché il testo resti leggibile. Se il file sparisce resta il colore.

«In riproduzione: tinta della copertina» decide se la schermata del lettore tiene i colori della copertina (come prima) o mostra lo sfondo del tema.

## Gestire i temi
Scelto un tuo tema compaiono **Modifica**, **Duplica**, **Esporta** ed **Elimina** (con «Annulla» subito dopo). **Importa tema** legge un file `.codecore-theme.json` fatto con «Esporta» (anche da un altro dispositivo): l'immagine di sfondo non viaggia nel file. Puoi tenere fino a 20 temi; entrano nel backup insieme alle altre impostazioni (l'immagine di sfondo no: su un altro dispositivo resta il colore).

Il telefono resta sempre in verticale, anche se lo giri.
