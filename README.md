# Midnight Car Wash (Autolavaggio di Mezzanotte): prototipo

Struttura per Rojo (collega i file alla Roblox Studio).

## Come provarlo in Studio

1. Installa [Rojo](https://rojo.space) in VS Code e il plugin Rojo in Roblox Studio.
2. Apri questa cartella in VS Code ed esegui `rojo serve`.
3. In Studio apri un luogo vuoto (Baseplate), clicca **Connect** nel plugin Rojo e poi **Play**.
4. Clicca (o tocca) l'auto per lavarla: le monete compaiono in alto a destra.

Per salvare le monete nei test in Studio, attiva *Game Settings > Security > Enable Studio Access to API Services*. In un luogo non ancora pubblicato i DataStore non funzionano: il gioco parte lo stesso e le monete restano solo in memoria.

Per provare subito la notte senza aspettare 4 minuti, metti `Config.START_AT_NIGHT = true` in `src/shared/Config.luau`.

## Come si gioca (prototipo)

- **Giorno (4 minuti):** clicca o tocca l'auto per lavarla. Monete a ogni colpo e un bonus a chi la finisce.
- **Notte (6 minuti):** compaiono le regole del turno di notte.
    1. **Non lavare un'auto senza targa.** Se la lavi perdi monete; se nessuno la tocca per 15 secondi se ne va e tutti prendono un bonus.
    2. **Se le luci si spengono, resta fermo.** Le luci sfarfallano, poi si spengono per 6 secondi: chi si muove o clicca al buio perde monete.
- Tre errori in una notte e vieni mandato fuori dal garage fino al mattino.
- **Negozio:** il pulsante *Negozio* a sinistra apre gli upgrade da comprare con le monete:
    - **Spugna potente** (4 livelli): ogni colpo toglie più sporco e dà più monete.
    - **Mance** (3 livelli): +5 monete di bonus per livello quando finisci un'auto.
    - **Portafortuna** (3 livelli): −3 monete di penalità per livello quando infrangi una regola.
  I livelli si salvano con le monete. Prezzi ed effetti sono in `src/shared/Upgrades.luau`.

## File

- `default.project.json`: mappa delle cartelle su Roblox.
- `src/shared/Config.luau`: tutti i valori di gioco (durate, sporco, monete, regole notturne).
- `src/shared/Texts.luau`: testi in italiano e inglese.
- `src/shared/Upgrades.luau`: upgrade del negozio, prezzi ed effetti.
- `src/server/Garage.luau`: costruisce dal codice il garage e l'auto, con o senza targa. Se in Workspace c'è già un modello `Garage` fatto in Studio, usa quello.
- `src/server/PlayerData.luau`: salvataggio monete con DataStore e classifica (leaderstats).
- `src/server/DayNight.luau`: ciclo giorno e notte, luce del mondo e timer.
- `src/server/NightRules.luau`: errori, blackout, giocatori mandati a casa.
- `src/server/Main.server.luau`: auto, lavaggio, cliente senza targa, collegamento tra le parti.
- `src/client/UI.client.luau`: aiuto, timer, avvisi e pannello delle regole.
- `src/client/Shop.client.luau`: pulsante e pannello del negozio.

## Da fare

- Altri clienti notturni e nuove regole.
- Effetto acqua e schiuma durante il lavaggio, suoni e musica notturna.
