# Riempi il Buco Senza Fondo (Fill the Bottomless Hole): prototipo

Questo prototipo vive tutto in `buco/`, come progetto Rojo a sé: il codice già presente nella cartella principale non è stato toccato.

## Come provarlo in Studio

1. Apri un luogo **Baseplate** in Roblox Studio (il Baseplate viene tolto da solo quando premi Play, perché coprirebbe il buco).
2. In un terminale, dentro questa cartella `buco`, esegui `rojo serve` (usa `buco/default.project.json`).
3. Nel plugin Rojo clicca **Connect**, poi **Play**.

Senza plugin Rojo: puoi creare gli script a mano in Studio con gli stessi nomi e copiare il contenuto dei file (vedi "File" più sotto).

Per provare subito i veicoli grandi metti `Config.TEST_START_COINS = 10000` in `src/shared/Config.luau` (poi rimetti 0).

Per le prove c'è anche un menu (solo in Studio): `Config.TEST_MENU = true` mostra il pulsante **TEST** con monete, veicoli, eventi dal buco e tempi.

## Come si gioca

- Al centro della mappa c'è un buco nero senza fondo. In alto c'è il contatore: **Strato 1 · Mancano 150 m**.
- Avvicinati a un oggetto e premi **E** (o tocca il pulsante) per sollevarlo sopra la testa.
- Vai vicino al bordo del buco e premi **F** (sul telefono il pulsante **Lancia**, sul controller **R2**): l'oggetto vola con la fisica.
- Ogni oggetto che cade nel buco riempie metri e ti dà monete. Più è grande, più vale.
- Gli oggetti grandi stanno più lontani dal buco: sassi vicino, poi barili, auto, case e montagne ai bordi della mappa.
- Con le monete compri **veicoli** (pulsante a sinistra): Mani → Carriola → Pickup → Camion → Gru gigante. Ogni veicolo ti fa portare oggetti più pesanti e correre più veloce.
- Quando uno strato è pieno: bonus a tutti quelli che hanno aiutato, tre tesori sparati fuori dal buco e uno strato nuovo più profondo (con monete in più).
- Ogni 1-2 minuti **qualcosa esce dal buco**, annunciato da un rombo e da una scossa della camera: un tesoro (70%), un Reperto per tutti quelli che lo toccano (20%) o una **creatura** (10%). La creatura insegue i giocatori per 20 secondi e fa cadere l'oggetto che porti (nessun danno): colpita 5 volte con oggetti lanciati torna nel buco e lascia monete a chi l'ha colpita.
- Rarissimo (1 su 2.000 eventi): il **Gettone d'Oro**, un forziere d'oro con un fascio di luce. Chi lo tocca per primo ha veicoli e Forza gratis e monete ×2 per 7 giorni reali; quello che compra resta suo.
- Se cadi nel buco, il buco ti sputa fuori.

## File

- `default.project.json`: mappa delle cartelle su Roblox.
- `src/shared/Config.luau`: tutti i numeri del gioco (oggetti, prezzi, metri, lancio, eventi, Forza, rinascita, Reperti).
- `src/shared/Events.luau`: sceglie cosa esce dal buco e divide il premio della creatura (si prova anche fuori da Studio).
- `src/shared/Progress.luau`: formule di prezzo della Forza, costo della rinascita e moltiplicatore delle monete.
- `src/shared/Texts.luau`: testi in italiano e inglese.
- `src/server/Main.server.luau`: collega tutto, negozio, controllo del buco, eventi.
- `src/server/World.luau`: costruisce mappa, buco, oggetti e tesori con parti di Roblox (nessun asset esterno).
- `src/server/Carry.luau`: raccogli e lancia.
- `src/server/Hole.luau`: strati, metri che mancano, premi.
- `src/server/PlayerData.luau`: monete, veicolo, metri, Forza, rinascite, Reperti e Gettone d'Oro salvati con DataStore.
- `src/server/Relics.luau`: estrazione dei Reperti, doppioni in monete, garanzia del Mitico.
- `src/server/Creature.luau`: la creatura che esce dal buco, insegue, fa cadere gli oggetti e si colpisce.
- `tests/`: prove senza Studio (`sh tests/run.sh`, serve il programma `luau`).
- `src/client/UI.client.luau`: contatore, avvisi, tasto Lancia, negozio, testi dei prompt.
- `src/client/TestMenu.client.luau`: menu di prova (solo con `Config.TEST_MENU = true`, solo in Studio).

## Limiti del prototipo (da fare)

- I veicoli per ora sono livelli di trasporto e velocità, non mezzi da guidare.
- Il buco è per server, per scelta: ogni server nuovo riparte dallo strato 1 (restano i progressi del giocatore).
- Grafica fatta con parti semplici. I suoni degli eventi sono pronti nel codice ma senza ID: si scelgono in Studio e si scrivono in `Config.SOUNDS`.
