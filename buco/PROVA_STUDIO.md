# Prova del prototipo in Studio (A3)

Lavora solo nella cartella `C:\Users\loren\Desktop\06 Progetti\roblox`. Non serve pubblicare nulla.

## Preparazione (una volta)
1. Apri un terminale in `...\roblox\buco` ed esegui `rojo serve`.
2. In Roblox Studio crea un luogo **Baseplate** nuovo, apri il plugin Rojo e premi **Connect**.
3. Serve il codice della PR 7 (branch `claude/project-thread-y02fq8`), non solo main: senza, DEBUG_TIMING non esiste. Apri `buco/src/shared/Config.luau` (nella cartella roblox, non in Studio), vai in fondo al file, a circa riga 60, e cambia la riga `Config.DEBUG_TIMING = false` in `Config.DEBUG_TIMING = true` (è una riga già presente, sopra `return Config`, non una tabella). Salva: Rojo la aggiorna da solo. Apri la finestra **Output** di Studio.
4. Premi **Play**.

## Parte 1: il gioco funziona? (5 minuti)
Segna per ogni riga OK oppure cosa non va.
- [ ] Vedi il buco nero al centro, il contatore gigante sopra e quello in alto (Strato 1 · Mancano 150 m).
- [ ] Nasci lontano dal buco e vedi sassi intorno.
- [ ] Vicino a un sasso compare "Raccogli" con E; premendo, il personaggio lo solleva e lo tiene in braccio davanti al petto.
- [ ] Vicino al buco premi F: il sasso vola e cade dentro; compare "+1 m +2 monete" e il contatore scende.
- [ ] Avvicinandoti a un barile compare "Barile · serve Carriola" e non lo prendi.
- [ ] Il negozio (pulsante Veicoli) si apre, si chiude, mostra i prezzi.
- [ ] Se cadi nel buco vieni sputato fuori vicino a dove nasci.
- [ ] Nell'Output non ci sono righe rosse (copiane il testo se ci sono).

### Salvataggio automatico (ogni server gioca da solo, 1-4 giocatori)
Il gioco salva da solo ogni 60 secondi e quando esci. In Studio il salvataggio funziona solo se il luogo è pubblicato e "Enable Studio Access to API Services" è attivo; senza, nell'Output vedi "DataStore non disponibile" ed è normale. Non pubblicare solo per questa prova: segna se vedi quel messaggio e basta.
- [ ] Con monete e un veicolo comprato, stop e Play di nuovo: se il salvataggio è attivo li ritrovi. Altrimenti segna solo il messaggio nell'Output.
- [ ] Facoltativo: Test > Clients and Servers > 2 giocatori, controlla che entrambi lancino e vedano lo stesso contatore del buco (è uno solo per server).

## Parte 2: tempi di viaggio per i 5 oggetti
Per ogni oggetto usa il veicolo giusto. Ferma Play, cambia in Config `Config.TEST_START_VEHICLE` (1 = Mani, 2 = Carriola, 3 = Pickup, 4 = Camion, 5 = Gru gigante), premi Play.
Per ogni oggetto: raccogli e lancia nel buco **4 oggetti dello stesso tipo di fila**, prendendo sempre quello più vicino al buco. Nell'Output copia le righe `[TEMPI]` (la prima di ogni tipo non conta).

| Oggetto | Veicolo da impostare | Stima del codice (giro completo) |
|---|---|---|
| Sasso | 1 | circa 3 s |
| Barile | 2 | circa 9 s |
| Auto | 3 | circa 12 s |
| Casa | 4 | circa 15 s |
| Montagna | 5 | circa 18 s |

## Parte 3: cosa scrivermi
- I bug della Parte 1 (anche solo "il barile non si solleva").
- Le righe `[TEMPI]` dell'Output per ogni oggetto (incollale così come sono).
- Se qualcosa ti è sembrato strano o noioso, anche senza bug.

Alla fine rimetti `DEBUG_TIMING = false` e `TEST_START_VEHICLE = 0`.

# Prova di Forza, rinascita e Reperti (A5)

Stessa preparazione di sopra (`rojo serve`, Connect, Output aperto). Tutti i valori sono in `buco/src/shared/Config.luau`. Alla fine rimetti i valori di test a 0 / false.

## 1. Forza di lancio (5 minuti)
In Config metti `Config.TEST_START_COINS = 30000`, poi Play.
- [ ] Nel negozio (Veicoli), sotto i veicoli, c'è la riga "Forza di lancio · Livello 0/10" con il pulsante "Compra 108".
- [ ] Compri un livello: il pulsante passa a "Compra 194", compare "Forza livello 1!" e le monete scendono di 108.
- [ ] Lancia un sasso dallo stesso punto prima e dopo aver comprato 4-5 livelli: dopo vola chiaramente più lontano.
- [ ] Al livello 10 il pulsante dice "Massimo".

## 2. Rinascita (5 minuti)
In Config metti `Config.TEST_START_COINS = 60000` e `Config.TEST_START_VEHICLE = 5`, poi Play.
- [ ] In fondo al negozio c'è "Rinascita (0 fatte)" con il pulsante "Rinasci 50000".
- [ ] Premendolo: monete a 0, veicolo Mani, Forza 0, corri piano; in alto compare "<nome> è rinato! (rinascita 1)".
- [ ] A sinistra la scritta "Monete ×1.50"; un sasso ora dà 3 monete invece di 2.
- [ ] Nella classifica (Tab) c'è la colonna Rebirths con 1.
- [ ] Con `TEST_START_VEHICLE = 0` e poche monete il pulsante dice "Serve la Gru" e non fa niente.

## 3. Reperti (5 minuti)
In Config metti `Config.TEST_RELIC_EVENTS = true` (rimetti `TEST_START_VEHICLE = 0`), poi Play.
- [ ] Ogni 10 secondi esce dal buco una palla luminosa e compare "Un Reperto esce dal buco!".
- [ ] Toccandola compare "Nuovo Reperto Comune: ..." (o un'altra rarità); ritoccandola non succede niente.
- [ ] Se non la tocchi sparisce dopo circa 20 secondi.
- [ ] Il pulsante blu "Reperti" a sinistra apre la Bacheca: 30 caselle, quelle trovate con il nome colorato, le altre "???"; il titolo conta "N/30".
- [ ] Dopo qualche Reperto esce un doppione: "Doppione: ... Diventa +N monete" e le monete salgono.
- [ ] "Monete ×..." a sinistra sale di 2% per ogni Reperto diverso.
- [ ] Facoltativo, 2 giocatori (Test > Clients and Servers): toccano la stessa palla e ognuno riceve il suo Reperto.

## 4. Salvataggio
Vale quanto scritto sopra: in un luogo non pubblicato l'Output dice "DataStore non disponibile" ed è normale. Se il salvataggio è attivo:
- [ ] Dopo Stop e Play ritrovi Forza, rinascite, Reperti nella Bacheca e il moltiplicatore.

## Cosa scrivermi
Le righe che non vanno, eventuali righe rosse dell'Output, e se la Forza al livello 10 ti sembra troppa o troppo poca.

# Prova degli eventi dal buco, creatura e Gettone d'Oro (A6)

Stessa preparazione di sopra (`rojo serve`, Connect, Output aperto). Valori in `buco/src/shared/Config.luau`, in fondo. Alla fine rimetti `TEST_MENU = false`, `TEST_EVENT = ""`, `DEBUG_EVENTS = false` e i valori di test a 0.

## Scorciatoia: il menu di prova
Invece di cambiare tanti valori, in Config metti solo `Config.TEST_MENU = true`, poi Play. A destra compare un pulsante rosso **TEST** che apre un pannello con:
- **Monete**: +1000, +10000, +100000.
- **Veicolo**: da 1 · Mani a 5 · GruGigante, subito (cambia anche la velocità).
- **Evento dal buco, subito**: Creatura, Gettone, Tesoro, Reperto (con rombo e scossa come quelli veri).
- **Togli Gettone d'Oro**: per riprovare il negozio a prezzo pieno.
- **Tempi [TEMPI]**: accende o spegne le righe dei tempi nell'Output.

Il menu funziona solo in Studio: anche se `TEST_MENU` resta true per sbaglio, nel gioco pubblicato non compare e il server ignora i comandi. Rimettilo comunque a `false` quando hai finito.
- [ ] Con `TEST_MENU = true` il pulsante TEST c'è e ogni pulsante del pannello fa quello che dice.
- [ ] Con `TEST_MENU = false` il pulsante TEST non c'è.

Con il menu puoi fare le prove 2 e 3 qui sotto senza `TEST_EVENT`, `TEST_START_VEHICLE` e `TEST_START_COINS`: usa i pulsanti Veicolo ed Evento.

Le percentuali (70% tesoro, 20% Reperto, 10% creatura, Gettone 1 su 2.000) sono già state controllate fuori da Studio su 200.000 eventi simulati: qui si guarda che ogni evento funzioni e sia bello da vedere.

## 1. Annuncio e percentuali (2 minuti)
In Config metti `Config.DEBUG_EVENTS = true`, poi Play.
- [ ] Nell'Output, appena parte, c'è una riga `[EVENTI] prova su 100 estrazioni: Tesoro ..., Reperto ..., Creatura ..., Gettone ...` con numeri vicini a 70, 20, 10, 0.
- [ ] Entro 1-2 minuti: la camera trema, in alto compare "Qualcosa esce dal buco…", sul fondo del buco si vede un lampo; un secondo e mezzo dopo esce l'evento.

## 2. Creatura (5 minuti)
In Config metti `Config.TEST_EVENT = "Creatura"` e `Config.TEST_START_VEHICLE = 2` (Carriola), poi Play.
- [ ] Ogni 10 secondi circa una creatura scura con occhi gialli salta fuori dal buco e compare "Una creatura esce dal buco! Colpiscila 5 volte...".
- [ ] Se la creatura di prima è ancora fuori, al suo posto esce un tesoro (mai due creature insieme).
- [ ] Ti insegue, ma correndo riesci a scappare. Non ti fa danni e non ti uccide.
- [ ] Prendi un sasso o un barile e lasciati raggiungere: l'oggetto ti cade, la camera trema un attimo, compare "La creatura ti ha fatto cadere: ...".
- [ ] Lanciale addosso oggetti (F): a ogni colpo diventa bianca per un attimo e compare "Creatura colpita! 1/5", "2/5"...
- [ ] Al quinto colpo torna nel buco, compaiono "La creatura scappa nel buco!" e poi "Premio per i colpi alla creatura: +N monete" (con la Carriola circa 140 monete).
- [ ] Se non la colpisci, dopo 20 secondi torna nel buco da sola: "La creatura è tornata nel buco da sola", nessun premio.
- [ ] Non cammina sopra il buco e non esce dalla mappa.
- [ ] Facoltativo, 2 giocatori (Test > Clients and Servers): colpite entrambi; il premio è diviso in base ai colpi di ciascuno.
- Scrivimi se è troppo veloce o troppo lenta, e se 5 colpi sono troppi o pochi.

## 3. Gettone d'Oro (5 minuti)
In Config metti `Config.TEST_EVENT = "Gettone"` (rimetti `TEST_START_VEHICLE = 0`) e `Config.TEST_START_COINS = 0`, poi Play.
- [ ] Ogni 10 secondi esce dal buco un forziere d'oro con un fascio di luce alto, visibile da lontano; compare "UN FORZIERE D'ORO esce dal buco!".
- [ ] Toccandolo: "<nome> ha trovato il GETTONE D'ORO!", la camera trema, piovono monete finte sopra il buco; poi "Negozio gratis e monete ×2 per 7 giorni!".
- [ ] Sotto il contatore compare il timer "Gettone d'Oro: 6 g 23 h" (o simile).
- [ ] Nel negozio veicoli e Forza dicono "Gratis" e si comprano anche con 0 monete. La rinascita invece costa sempre le sue monete.
- [ ] A sinistra "Monete ×2.00"; un sasso dà 4 monete invece di 2.
- [ ] Nella Bacheca dei Reperti, in alto a destra, "Gettoni d'Oro trovati: 1". Toccandone un altro il numero sale e il timer aggiunge altri 7 giorni.
- [ ] Se non lo tocchi, sparisce dopo 60 secondi insieme al fascio di luce.

## 4. Tesori e Reperti
- [ ] Con `TEST_EVENT = "Tesoro"` esce un tesoro ogni 10 secondi, come prima.
- [ ] Con `TEST_EVENT = "Reperto"` esce un Reperto ogni 10 secondi, come nella prova A5.

## 5. Suoni (facoltativo, quando hai tempo)
I suoni sono pronti nel codice ma vuoti. Nel Toolbox di Studio, scheda Audio, filtro creatore "Roblox", cerca le parole qui sotto, scegli un suono, copia il suo ID e scrivilo in `Config.SOUNDS` come `"rbxassetid://NUMERO"`:
- `rumble`: cerca "rumble" (il rombo prima di ogni evento).
- `creature`: cerca "monster growl cute" o "creature" (la creatura esce).
- `creatureHit`: cerca "boing" o "bonk" (creatura colpita).
- `gold`: cerca "magic win" o "treasure" (Gettone trovato).
Poi scrivimi gli ID: li segno anche nel documento degli asset.

## Cosa scrivermi
Le righe che non vanno, eventuali righe rosse dell'Output, e come ti sono sembrate creatura e Gettone (troppo, poco, divertente o no).

# Prova della grafica nuova (A17, "Diorama al tramonto")

Preparazione: `git pull`, poi `rojo serve` nella cartella `buco`, Connect in Studio. Il gioco prova a impostare da solo la luce migliore all'avvio. Se le ombre sembrano piatte, una volta sola: in Studio, nella finestra Explorer clicca **Lighting** e in Properties metti **LightingStyle = Realistic** e spunta **PrioritizeLightingQuality** (hanno preso il posto di Technology = Future, che Studio non mostra più). Per provare i veicoli metti in Config `Config.TEST_MENU = true` e usa il pulsante TEST.

## 1. Il mondo (3 minuti)
- [ ] Luce calda da tardo pomeriggio, cielo con nuvole, ombre morbide. Niente Baseplate grigio.
- [ ] Prato con ciuffi d'erba che si muovono, quattro sentieri di terra che portano al buco, fiori sparsi.
- [ ] Bosco tutto intorno alla zona di gioco e montagne innevate in lontananza.
- [ ] Nasci su una piazzetta di pietra con un mosaico al centro; a destra c'è il chiosco con il tendone a strisce. Vicino al bancone compare "Veicoli" con E e si apre il negozio.
- [ ] Lampioni accesi lungo i sentieri.

## 2. Il buco (3 minuti)
- [ ] Bordo di pietra con una linea luminosa azzurra sul filo del vuoto, paletti con una corda gialla che pende (con un varco su ogni sentiero).
- [ ] Guardando dentro: pareti di roccia violacea, anelli azzurri che diventano viola verso il fondo e "respirano" (un'onda di luce scende), il fondo che si perde nel buio con un bagliore viola e scintille che salgono.
- [ ] Avvicinandoti al bordo i colori diventano un po' più freddi.
- [ ] Sopra il buco: numero dello strato in un cerchio dorato, metri grandi, barra verde-azzurra che si riempie.
- [ ] Quando un oggetto cade dentro: onda di luce sul bordo e spruzzo viola; chi l'ha lanciato vede "+N m" e le monete salire.
- [ ] Strato completato (con TEST dai monete e lancia tanto, oppure abbassa FIRST_LAYER_METERS a 5 solo per la prova): anello dorato che risale dal fondo, lampo e coriandoli.
- [ ] Prima di un evento il buco sbuffa nebbia viola e scintille.

## 3. Modelli (5 minuti)
- [ ] Sassi: massi spigolosi, a volte con muschio. Bidoni colorati con fascia chiara. Auto con vetri, fari, ruote con cerchioni, colori diversi.
- [ ] Case con **tetto a punta** (se il tetto è a V, cioè rovesciato, scrivimelo: è una riga da cambiare), camino, porta, finestre con fioriere.
- [ ] Montagnole a gradoni con la neve in cima e tre alberelli.
- [ ] Tesoro: forziere di legno con bande dorate e coperchio bombato. Gettone d'Oro: forziere d'oro più grande. Reperto: bolla luminosa con una gemma dentro.
- [ ] La creatura: occhioni, sopracciglia storte, dentini, cornetti con punta luminosa, coda, fumo viola ai piedi.
- [ ] Quando lanci: scia bianca dietro l'oggetto e un piccolo "colpo" della camera.

## 4. Veicoli visibili (5 minuti, con il menu TEST)
- [ ] Carriola rossa davanti a te, con la ruota. Pickup azzurro aperto, Camion giallo con cassone, Gru Gigante su cingoli con il braccio e il gancio davanti.
- [ ] Il veicolo segue il personaggio, non blocca niente, gli oggetti si raccolgono e si lanciano come prima. Correndo si alza la polvere dietro.
- [ ] Cambiando veicolo la camera si allontana (Gru = vista più ampia).
- [ ] Il veicolo non è troppo alto né sotto terra. Se lo è, scrivimi quale.

## 5. Interfaccia (2 minuti)
- [ ] Contatore in alto con la barra dello strato; monete grandi a sinistra che fanno un saltello quando salgono.
- [ ] Pulsanti colorati che si gonfiano col mouse e si schiacciano quando li premi; negozio e Reperti con bordo dorato.
- [ ] Su telefono (Test > Device, un telefono) tutto è più piccolo ma leggibile.
- [ ] Nell'Output nessuna riga rossa.

## Suoni (facoltativo)
In `Config.SOUNDS` ci sono le voci nuove (throw, swallow, layer, coins, click, buy, ambient, music). Vuote = silenzio. Quando scegli un suono nel Toolbox (Audio, creatore Roblox) copia il suo ID come `"rbxassetid://NUMERO"`.

## Modelli importati (facoltativo, più avanti)
Se vuoi sostituire un modello con uno Kenney CC0: importalo con **Importa 3D**, rinominalo come l'oggetto (Sasso, Barile, Auto, Casa, Montagna, Tesoro, GettoneOro, Carriola, Pickup, Camion, GruGigante) e mettilo in una cartella **Modelli** dentro **ServerStorage**. Il gioco lo usa al posto di quello fatto dal codice; gli script dentro vengono tolti da soli.

# Prova dei veicoli veri, delle mani e della nuova interfaccia (A18)

Stessa preparazione: nella cartella `roblox` fai `git pull`, poi in `buco` lancia `rojo serve`, in Studio **Connect** e **Play**, finestra **Output** aperta. Per provare i veicoli in fretta metti `Config.TEST_MENU = true` (pulsante TEST) oppure `Config.TEST_START_COINS = 50000` e compra dal negozio. Alla fine rimetti i valori di test.

Serve un avatar **R15** per le mani vere (con R6 le braccia fanno la posa vecchia).

## 1. Caricamento e interfaccia
- [ ] All'avvio c'è la schermata scura con "RIEMPI IL BUCO", la barra blu che avanza e un consiglio; poi sfuma.
- [ ] In alto a destra le monete; a destra il pannello bianco STRATO con la barra blu; a sinistra i pulsanti grandi Negozio [B] e Reperti [R]; in basso la barra dei veicoli con le anteprime 3D e i numeri 1-5.
- [ ] I tasti 1-5 cambiano veicolo (quelli non comprati hanno il lucchetto e aprono il negozio). B e R aprono negozio e Reperti.

## 2. Mani
- [ ] E su un sasso: ti chini, il sasso sale alle mani e le mani lo tengono davvero ai lati (gomiti in basso).
- [ ] F lo lancia con il movimento del braccio. Su un barile o un oggetto più grande compare "usa Carriola (tasto 2)".

## 3. Carriola (tasto 2)
- [ ] La carriola è davanti a te, le mani sulle manopole, la ruota gira camminando.
- [ ] E su sassi e barili li carica nella vasca (al massimo 3 sassi o 1 barile). A destra compare CARICO con la barra verde.
- [ ] Al bordo del buco F rovescia il carico in avanti e cade nel buco.

## 4. Pickup (tasto 3) e Camion (tasto 4)
- [ ] Il veicolo compare accanto a te, appoggiato a terra con le ruote. E vicino al posto di guida per salire, Spazio per scendere.
- [ ] Seduto: mani sul volante. W accelera piano, S frena e poi va in retromarcia, A/D sterzano solo mentre si muove. Le ruote davanti girano a destra e a sinistra, tutte rotolano e si abbassano sulle buche.
- [ ] Il veicolo non vola, non affonda, non si ribalta da solo. Se si ribalta, dopo 3 secondi torna dritto.
- [ ] Da seduto, E su un oggetto lo carica nel cassone con un arco (Pickup: 1 auto pressata o 2 barili e 2 sassi; Camion: 1 container o 3 auto).
- [ ] Un sasso lanciato a mano dentro il cassone resta lì e conta come carico.
- [ ] Fai retromarcia verso il buco: i fermaruote gialli e neri fermano il veicolo sul bordo. F scarica: la sponda del Pickup si abbassa, il cassone del Camion si alza, il carico scivola dietro e cade nel buco.
- [ ] Premendo di nuovo il tasto del veicolo che stai usando, il veicolo torna accanto a te.

## 5. Gru (tasto 5)
- [ ] La gru va lenta, gira su sé stessa con A/D. La fune pende dalla punta del braccio con il gancio.
- [ ] Con la punta del braccio sopra un masso gigante, E: il gancio scende, si aggancia e lo solleva (il masso oscilla un po').
- [ ] Portalo sopra il buco e premi F: si sgancia e cade.

## 6. Mondo
- [ ] Gli oggetti sono realistici: sassi irregolari, fusti d'acciaio con nervature, auto pressate a strati, container con lamiera ondulata e porte, massi giganti.
- [ ] Colori più naturali (prato, sentieri, alberi).

## Cosa scrivermi
Le righe che non vanno, le righe rosse dell'Output (copiale) e, se puoi, uno screenshot del Camion mentre scarica e della Gru con il masso appeso.
