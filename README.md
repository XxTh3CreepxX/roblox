# Midnight Car Wash (Autolavaggio di Mezzanotte): prototipo

Struttura per Rojo (collega i file alla Roblox Studio).

## Come provarlo in Studio

1. Installa [Rojo](https://rojo.space) in VS Code e il plugin Rojo in Roblox Studio.
2. Apri questa cartella in VS Code ed esegui `rojo serve`.
3. In Studio apri un luogo vuoto (Baseplate), clicca **Connect** nel plugin Rojo e poi **Play**.
4. Clicca (o tocca) l'auto per lavarla: le monete compaiono in alto a destra.

Per salvare le monete nei test in Studio, attiva *Game Settings > Security > Enable Studio Access to API Services*. In un luogo non ancora pubblicato i DataStore non funzionano: il gioco parte lo stesso e le monete restano solo in memoria.

## File

- `default.project.json`: mappa delle cartelle su Roblox.
- `src/shared/Config.luau`: valori di gioco (durate giorno/notte, giocatori per server, sporco, monete, colori).
- `src/server/Garage.luau`: costruisce dal codice il garage e l'auto. Se in Workspace c'è già un modello `Garage` fatto in Studio, usa quello.
- `src/server/PlayerData.luau`: salvataggio monete con DataStore e classifica (leaderstats).
- `src/server/Main.server.luau`: lavaggio condiviso tra i giocatori, monete, bonus all'ultimo colpo, nuova auto dopo ogni lavaggio.
- `src/client/Hint.client.luau`: messaggio di aiuto in italiano o inglese.

## Da fare

- Ciclo giorno e notte.
- Primo cliente notturno con due regole.
- Effetto acqua e schiuma durante il lavaggio, suoni.
