# Backup e ripristino

Esporta ciò che hai creato (preferiti, playlist, modifiche, testi) e riportalo su un altro dispositivo.

## Come si fa
1. Impostazioni → Backup → «Crea backup»: crea un file con i tuoi dati (non la musica).
2. Su un altro dispositivo: Importa dal file; i brani si riconoscono per percorso, titolo e durata.
3. «Importa il vecchio database» riporta i dati della vecchia app Python.

## Backup automatico
Impostazioni → Backup → «Backup automatico». Una volta a settimana salva un backup, tenendo gli ultimi 3. Su un'installazione nuova è acceso di serie; chi aggiorna un'installazione esistente lo trova com'era.
- Telefono: la cartella è fissa, Documenti/FreeKmusic (non si sceglie).
- Computer: di serie `<Documenti>/FreeKmusic/Backup`; puoi cambiarla dalla riga della cartella.
- Se la cartella non è scrivibile, il backup non parte e il motivo finisce nel Registro.

## Ripristino
- «Sostituisci» riporta tutto, «Unisci» aggiunge ciò che manca.
- Un backup fatto con una versione vecchia si apre sempre; se aveva le etichette, si ignorano (non esistono più).
- Database e backup della 1.12.0 e della 1.13.0 **non** si aprono con la 1.11.0 o precedenti (né quelli della 1.11.0 con la 1.10.0): per tornare indietro serve un backup fatto prima di aggiornare.
- «Aggiorna l'app»: il backup viene da una versione più nuova dell'app.
- «Non è un backup»: il file non è uno zip di FreeKmusic (anche i backup nuovi non si aprono con la 1.9.0).
- Prima di sostituire, l'app tiene una copia dei dati di prima (Memoria): si cancella da sola dopo 3 avvii riusciti.
- Un telefono ripristinato (o con il backup di sistema di Android) riparte con una nuova identità: abbina di nuovo i dispositivi.
- Se un ripristino resta a metà, l'avviso è nel Registro e l'app riprova al prossimo avvio (al massimo 3).

## Sposta tutto su un altro dispositivo
Impostazioni → Backup → «Sposta tutto su un altro dispositivo».
Un file già presente sul nuovo telefono (stessa dimensione e impronta) non si copia di nuovo: nel riepilogo risulta «già lì», senza doppioni «(2)».

[← Indice](README.md)
