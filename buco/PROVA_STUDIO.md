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
