# Autolavaggio di Mezzanotte: prototipo

Struttura per Rojo (collega i file alla Roblox Studio).

- `default.project.json`: mappa delle cartelle su Roblox.
- `src/shared/Config.luau`: valori di gioco (durate giorno/notte, numero massimo di giocatori, ricompense).
- `src/server/PlayerData.luau`: salvataggio monete con DataStore.
- `src/server/Main.server.luau`: logica del lavaggio e delle monete, controllata dal server.
- `src/client/Wash.client.luau`: clic sull'auto e invio al server.

Il prototipo non ha ancora garage, auto, clienti notturni né interfaccia: sono i prossimi passi.
