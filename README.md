# Autolavaggio di Mezzanotte: prototipo

Struttura per Rojo (collega i file alla Roblox Studio).

- `default.project.json`: mappa delle cartelle su Roblox.
- `src/shared/Config.luau`: valori di gioco (durate giorno/notte, numero massimo di giocatori, ricompense).
- `src/server/PlayerData.luau`: salvataggio monete con DataStore.
- `src/server/Main.server.luau`: logica del lavaggio e delle monete, controllata dal server.
- `src/client/Wash.client.luau`: clic sull'auto e invio al server.

Il prototipo non ha ancora garage, auto, clienti notturni né interfaccia: sono i prossimi passi.

## Come provarlo in Studio

1. Collega Studio con Rojo (`rojo serve` + plugin Rojo).
2. Aggiungi nel Workspace una Part ancorata con l'attributo booleano `Car` = true (sarà l'auto da lavare).
3. Premi Play e clicca l'auto: ogni 10 clic il server aggiunge 10 monete.

In un luogo non ancora pubblicato i DataStore non funzionano: il gioco parte lo stesso e le monete restano solo in memoria.
