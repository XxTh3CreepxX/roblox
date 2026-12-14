# Riempi il Buco Senza Fondo (Fill the Bottomless Hole): prototipo

Questo prototipo vive tutto in `buco/`, come progetto Rojo a sé: il codice già presente nella cartella principale non è stato toccato.

## Come provarlo in Studio

1. Apri un luogo **Baseplate** in Roblox Studio (il Baseplate viene tolto da solo quando premi Play, perché coprirebbe il buco).
2. In un terminale, dentro questa cartella `buco`, esegui `rojo serve` (usa `buco/default.project.json`).
3. Nel plugin Rojo clicca **Connect**, poi **Play**.

Senza plugin Rojo: puoi creare gli script a mano in Studio con gli stessi nomi e copiare il contenuto dei file (vedi "File" più sotto).

Per provare subito i veicoli grandi metti `Config.TEST_START_COINS = 10000` in `src/shared/Config.luau` (poi rimetti 0).

## Come si gioca

- Al centro della mappa c'è un buco nero senza fondo. In alto c'è il contatore: **Strato 1 · Mancano 150 m**.
- Avvicinati a un oggetto e premi **E** (o tocca il pulsante) per sollevarlo sopra la testa.
- Vai vicino al bordo del buco e premi **F** (sul telefono il pulsante **Lancia**, sul controller **R2**): l'oggetto vola con la fisica.
- Ogni oggetto che cade nel buco riempie metri e ti dà monete. Più è grande, più vale.
- Gli oggetti grandi stanno più lontani dal buco: sassi vicino, poi barili, auto, case e montagne ai bordi della mappa.
- Con le monete compri **veicoli** (pulsante a sinistra): Mani → Carriola → Pickup → Camion → Gru gigante. Ogni veicolo ti fa portare oggetti più pesanti e correre più veloce.
- Quando uno strato è pieno: bonus a tutti quelli che hanno aiutato, tre tesori sparati fuori dal buco e uno strato nuovo più profondo (con monete in più).
- Ogni 1-2 minuti **qualcosa esce dal buco**: un tesoro da aprire prima degli altri.
- Se cadi nel buco, il buco ti sputa fuori.

## File

- `default.project.json`: mappa delle cartelle su Roblox.
- `src/shared/Config.luau`: tutti i numeri del gioco (oggetti, prezzi, metri, lancio, eventi, Forza, rinascita, Reperti).
- `src/shared/Progress.luau`: formule di prezzo della Forza, costo della rinascita e moltiplicatore delle monete.
- `src/shared/Texts.luau`: testi in italiano e inglese.
- `src/server/Main.server.luau`: collega tutto, negozio, controllo del buco, eventi.
- `src/server/World.luau`: costruisce mappa, buco, oggetti e tesori con parti di Roblox (nessun asset esterno).
- `src/server/Carry.luau`: raccogli e lancia.
- `src/server/Hole.luau`: strati, metri che mancano, premi.
- `src/server/PlayerData.luau`: monete, veicolo, metri, Forza, rinascite e Reperti salvati con DataStore.
- `src/server/Relics.luau`: estrazione dei Reperti, doppioni in monete, garanzia del Mitico.
- `src/client/UI.client.luau`: contatore, avvisi, tasto Lancia, negozio, testi dei prompt.

## Limiti del prototipo (da fare)

- I veicoli per ora sono livelli di trasporto e velocità, non mezzi da guidare.
- Il buco è per server: il contatore condiviso tra tutti i server (e gli oggetti "lanciati da altri server") arriverà dopo.
- Dal buco escono solo tesori: creature e misteri sono il passo successivo.
- Grafica fatta con parti semplici; suoni ed effetti da aggiungere.
