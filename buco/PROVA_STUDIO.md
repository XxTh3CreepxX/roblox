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
- [ ] Vicino a un sasso compare "Raccogli" con E; premendo, il sasso va sopra la testa.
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
