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

- Al centro della mappa c'è un buco nero senza fondo. A destra c'è il pannello dello strato: **Strato 1 · Mancano 150 m**.
- **Mani**: avvicinati a un sasso e premi **E**: lo prendi in braccio (le mani lo tengono davvero). **F** lo lancia.
- **Carriola** (tasto 2): E carica sassi e barili nella vasca, F la rovescia al bordo del buco.
- **Pickup** (3) e **Camion** (4): compaiono accanto a te; E al posto di guida per salire, Spazio per scendere. Si guidano con la fisica vera (sospensioni, sterzo, retromarcia). Da seduto E carica gli oggetti nel cassone; fai retromarcia fino ai fermaruote del buco e premi F: la sponda si abbassa o il cassone si ribalta e il carico cade nel buco.
- **Gru gigante** (5): cingoli, braccio con fune vera. E cala il gancio e aggancia l'oggetto sotto la punta del braccio, F lo sgancia sopra il buco.
- Gli oggetti: sassi (a mano), barili (Carriola), auto pressate (Pickup), container (Camion), massi giganti (Gru). Più sono grandi, più stanno lontani dal buco e più valgono.
- Con le monete compri i veicoli (barra in basso, tasto **B** o il chiosco) e la Forza di lancio.
- Quando uno strato è pieno: bonus a chi ha aiutato, tre tesori e uno strato nuovo più profondo.
- Ogni 1-2 minuti **qualcosa esce dal buco**: un tesoro, un Reperto o una creatura che ti fa cadere quello che porti (colpiscila 5 volte con oggetti lanciati). Rarissimo il **Gettone d'Oro**.
- Se cadi nel buco, il buco ti sputa fuori.
- Grafica ancora più vera: modelli gratuiti del Toolbox, vedi `MODELLI_GRATUITI.md`.

## File

- `default.project.json`: mappa delle cartelle su Roblox.
- `src/shared/Config.luau`: tutti i numeri del gioco (oggetti, prezzi, metri, lancio, eventi, Forza, rinascita, Reperti).
- `src/shared/Events.luau`: sceglie cosa esce dal buco e divide il premio della creatura (si prova anche fuori da Studio).
- `src/shared/Progress.luau`: formule di prezzo della Forza, costo della rinascita e moltiplicatore delle monete.
- `src/shared/Texts.luau`: testi in italiano e inglese.
- `src/server/Main.server.luau`: collega tutto, negozio, controllo del buco, eventi.
- `src/server/World.luau`: costruisce mappa, buco, oggetti e tesori con parti di Roblox (nessun asset esterno).
- `src/server/Carry.luau`: prendere in mano, caricare nei cassoni, scaricare, gancio della Gru.
- `src/server/Vehicles.luau`: sceglie, fa comparire e tiene fermi i veicoli; sedile di guida; cassone che si ribalta.
- `src/server/VehicleModels.luau`: Carriola, Pickup, Camion e Gru fatti con le parti (telaio fisico, ruote, cassone, fune).
- `src/shared/VehiclePhysics.luau`: fisica dei veicoli (sospensioni, gomme, motore, freni, cingoli).
- `src/client/Driving.client.luau`: guida del veicolo su cui sei seduto; tasto E della Gru.
- `src/client/Pose.client.luau`: mani vere (IK), pose, ruote che girano e sterzano.
- `src/first/Caricamento.client.luau`: schermata di caricamento.
- `src/server/Hole.luau`: strati, metri che mancano, premi.
- `src/server/PlayerData.luau`: monete, veicolo, metri, Forza, rinascite, Reperti e Gettone d'Oro salvati con DataStore.
- `src/server/Relics.luau`: estrazione dei Reperti, doppioni in monete, garanzia del Mitico.
- `src/server/Creature.luau`: la creatura che esce dal buco, insegue, fa cadere gli oggetti e si colpisce.
- `tests/`: prove senza Studio (`sh tests/run.sh`, serve il programma `luau`).
- `src/client/UI.client.luau`: contatore, avvisi, tasto Lancia, negozio, testi dei prompt.
- `src/client/TestMenu.client.luau`: menu di prova (solo con `Config.TEST_MENU = true`, solo in Studio).

## Limiti del prototipo (da fare)

- Il buco è per server, per scelta: ogni server nuovo riparte dallo strato 1 (restano i progressi del giocatore).
- Grafica fatta con parti di Roblox (si può migliorare con modelli gratuiti, vedi `MODELLI_GRATUITI.md`). I suoni degli eventi sono pronti nel codice ma senza ID: si scelgono in Studio e si scrivono in `Config.SOUNDS`.
