-- Valori di gioco di "Riempi il Buco Senza Fondo": modificali qui, non nel codice.
local Config = {}

-- Mappa
Config.MAP_SIZE = 700 -- lato del terreno, in stud
Config.HOLE_SIZE = 50 -- lato del buco quadrato al centro
Config.HOLE_WALL_DEPTH = 120 -- profondità delle pareti nere che si vedono
Config.SPAWN_POSITION = Vector3.new(0, 0.5, 70) -- dove nascono i giocatori

-- Buco
Config.CREDIT_DEPTH = -40 -- un oggetto nel buco sotto questa quota conta come "riempito"
Config.SPIT_DEPTH = -25 -- un giocatore che cade fin qui viene sputato fuori
Config.FIRST_LAYER_METERS = 150 -- metri del primo strato
Config.LAYER_GROWTH = 1.35 -- ogni strato è più profondo del precedente (strato N = 150 x 1,35^(N-1))
Config.LAYER_COIN_BONUS = 0.10 -- +10% di monete per ogni strato già riempito nel server...
Config.LAYER_COIN_BONUS_MAX = 1.0 -- ...fino a un massimo di +100%
Config.LAYER_BONUS = 100 -- monete (x numero dello strato, x rinascite e Reperti) a chi ha aiutato a finire lo strato
Config.LAYER_RELIC_EVERY = 3 -- Reperto di strato a chi ha aiutato, solo ogni 3 strati (3, 6, 9...)
Config.LAYER_CHESTS = 3 -- tesori che escono dal buco quando uno strato è pieno
-- Cumulo che riempie il buco: sale da FILL_BOTTOM (strato appena iniziato) a FILL_TOP (strato pieno),
-- poi crolla nel vuoto. FILL_TOP deve stare sotto CREDIT_DEPTH di almeno 20, così anche la Montagna
-- appoggiata sul cumulo conta come "riempito".
Config.FILL_BOTTOM = -110
Config.FILL_TOP = -62

-- Lancio
Config.THROW_FORWARD = 70 -- velocità in avanti del lancio
Config.THROW_UP = 45 -- velocità verso l'alto del lancio (con questi valori si arriva a circa 30 stud)
Config.PICKUP_RANGE_EXTRA = 10 -- distanza in più per raccogliere, oltre al raggio dell'oggetto

-- Oggetti sul terreno
Config.RESPAWN_INTERVAL = 1 -- secondi tra un controllo e l'altro per far ricomparire gli oggetti
-- Quanto ci mette un oggetto a ricomparire dopo essere stato preso: "respawn" in ogni riga di TIERS.

-- Eventi: "qualcosa esce dal buco"
Config.EVENT_MIN_GAP = 60
Config.EVENT_MAX_GAP = 120
-- Cosa esce: prima si controlla il Gettone d'Oro (GOLD_TOKEN_CHANCE); se non esce,
-- tesoro 70%, Reperto 20%, creatura 10%. Se una creatura è già fuori, al suo posto esce un tesoro.
Config.EVENT_CHEST_CHANCE = 0.70
Config.EVENT_RELIC_CHANCE = 0.20
Config.EVENT_CREATURE_CHANCE = 0.10
Config.EVENT_WARNING = 1.5 -- secondi tra il rombo ("Qualcosa esce dal buco...") e l'uscita
Config.CHEST_LIFETIME = 60 -- secondi prima che un tesoro non aperto sparisca

-- Creatura: esce dal buco, insegue i giocatori e fa cadere l'oggetto che portano (niente danni).
-- Colpita CREATURE_HITS volte con oggetti lanciati torna nel buco e lascia CREATURE_MINUTES
-- minuti di gioco in tutto, divisi tra chi l'ha colpita in base ai colpi.
Config.CREATURE_CHASE_TIME = 20 -- secondi di inseguimento, poi torna nel buco da sola (senza premio)
Config.CREATURE_HITS = 5
Config.CREATURE_SPEED = 14 -- un po' più lenta delle Mani (16): si può sempre scappare
Config.CREATURE_TOUCH_RANGE = 5 -- stud: più vicino di così ti fa cadere l'oggetto
Config.CREATURE_TOUCH_COOLDOWN = 3 -- secondi prima che possa far cadere di nuovo l'oggetto allo stesso giocatore
Config.CREATURE_HIT_RANGE = 6 -- stud dal centro della creatura (più metà dell'oggetto) per contare un colpo
Config.CREATURE_HIT_SPEED = 8 -- l'oggetto deve volare almeno a questa velocità (non conta se è fermo a terra)

-- Gettone d'Oro: forziere d'oro che resta GOLD_LIFETIME secondi; lo prende il primo che lo tocca.
-- Per GOLD_DAYS giorni reali (anche a gioco chiuso): veicoli e Forza a prezzo 0 e monete x2.
-- Quello che compri resta tuo. Un altro Gettone mentre è attivo aggiunge altri GOLD_DAYS giorni.
Config.GOLD_LIFETIME = 60
Config.GOLD_DAYS = 7
Config.GOLD_COIN_FACTOR = 2
Config.GOLD_LAYER_CHANCE = 1 / 500 -- possibilità in più a ogni strato finito...
Config.GOLD_LAYER_MIN = 10 -- ...dallo strato 10 in su

-- Suoni degli eventi: ID della Sound Library (o di un file Kenney caricato), per esempio "rbxassetid://123".
-- Vuoto = nessun suono. Gli ID si scelgono in Studio (vedi PROVA_STUDIO.md).
Config.SOUNDS = {
	rumble = "", -- rombo prima di ogni evento
	creature = "", -- la creatura esce dal buco
	creatureHit = "", -- creatura colpita
	gold = "", -- Gettone d'Oro trovato
	throw = "", -- oggetto lanciato (whoosh)
	swallow = "", -- oggetto inghiottito dal buco, con eco
	layer = "", -- strato completato (jingle)
	coins = "", -- monete guadagnate
	click = "", -- clic dei pulsanti
	buy = "", -- acquisto di veicolo o Forza
	ambient = "", -- vento cupo vicino al buco (in loop, più forte quando ti avvicini)
	music = "", -- musica di sottofondo (in loop, piano)
}

-- Oggetti da buttare. "vehicle" è il livello di veicolo che serve per portarlo.
-- Gli oggetti più grandi stanno più lontani dal buco (minR e maxR = distanza dal centro).
Config.TIERS = {
	{ id = "Sasso", shape = "Rock", meters = 1, coins = 2, vehicle = 1, count = 30, respawn = 3, minR = 45, maxR = 100, color = Color3.fromRGB(125, 120, 115), material = Enum.Material.Slate },
	{ id = "Barile", shape = "Barrel", meters = 3, coins = 10, vehicle = 2, count = 20, respawn = 5, minR = 100, maxR = 150, color = Color3.fromRGB(230, 120, 30), material = Enum.Material.Metal },
	{ id = "Auto", shape = "Car", meters = 8, coins = 30, vehicle = 3, count = 12, respawn = 10, minR = 150, maxR = 210, color = Color3.fromRGB(40, 120, 220), material = Enum.Material.SmoothPlastic },
	{ id = "Casa", shape = "House", meters = 25, coins = 80, vehicle = 4, count = 10, respawn = 10, minR = 210, maxR = 270, color = Color3.fromRGB(235, 225, 200), material = Enum.Material.Brick },
	{ id = "Montagna", shape = "Mountain", meters = 80, coins = 200, vehicle = 5, count = 6, respawn = 12, minR = 275, maxR = 320, color = Color3.fromRGB(110, 105, 100), material = Enum.Material.Rock },
}

-- Veicoli: livello di trasporto + velocità di corsa. Il livello N porta gli oggetti fino al livello N.
-- minuteValue = monete che guadagna in un minuto chi usa quel veicolo: i premi fissi si contano in "minuti di gioco".
Config.VEHICLES = {
	{ id = "Mani", price = 0, speed = 16, minuteValue = 40 },
	{ id = "Carriola", price = 60, speed = 18, minuteValue = 70 },
	{ id = "Pickup", price = 800, speed = 22, minuteValue = 140 },
	{ id = "Camion", price = 4500, speed = 26, minuteValue = 300 },
	{ id = "GruGigante", price = 22000, speed = 30, minuteValue = 650 },
}

-- Guida dei veicoli a motore (fisica vera, VehiclePhysics). Velocità in stud al secondo,
-- accelerazione e frenata in stud al secondo per secondo, sterzo in gradi.
-- tracks = cingoli (gira su sé stesso, turnRate gradi al secondo).
Config.DRIVE = {
	Pickup = { topSpeed = 62, reverseSpeed = 20, accel = 26, brake = 60, coast = 9, steerAngle = 32 },
	Camion = { topSpeed = 46, reverseSpeed = 15, accel = 15, brake = 42, coast = 7, steerAngle = 28 },
	GruGigante = { topSpeed = 18, reverseSpeed = 10, accel = 9, brake = 28, coast = 14, steerAngle = 0, tracks = true, turnRate = 32 },
}

-- Quanto carico entra in ogni veicolo, in "metri" degli oggetti (Sasso 1, Barile 3, Auto 8, Container 25).
-- Carriola: 3 sassi o 1 barile. Pickup: 1 auto pressata, o 2 barili e 2 sassi. Camion: 1 container o 3 auto.
-- La Gru porta un oggetto alla volta, appeso al gancio.
Config.CAPACITY = { Carriola = 3, Pickup = 8, Camion = 25 }

-- A piedi: velocità di camminata, e con la Carriola (più lenta, la spingi).
Config.WALK_SPEED = 16
Config.CARRIOLA_SPEED = 13

-- Forza di lancio: ogni livello allunga il lancio di circa 6 stud (base circa 40).
-- Prezzo del livello N = 60 x 1,8^N, arrotondato. Si compra in ordine; la rinascita la azzera.
Config.FORCE_LEVELS = 10
Config.FORCE_BASE_RANGE = 40
Config.FORCE_RANGE_PER_LEVEL = 6
Config.FORCE_PRICE_BASE = 60
Config.FORCE_PRICE_GROWTH = 1.8

-- Rinascita: serve la Gru Gigante. Costo = 50.000 x 3,5^(rinascite già fatte).
-- Azzera monete, veicolo e Forza; restano Reperti e metri totali. +50% di monete per sempre a ogni rinascita.
Config.REBIRTH_COST = 50000
Config.REBIRTH_COST_GROWTH = 3.5
Config.REBIRTH_COIN_BONUS = 0.5

-- Premi in minuti di gioco (x minuteValue del veicolo attuale)
Config.CHEST_MINUTES = { 0.3, 1.0 } -- tesoro dal buco, poi x bonus di strato, rinascite e Reperti
Config.CREATURE_MINUTES = 2 -- creatura sconfitta: in tutto, divisi tra chi l'ha colpita
Config.MINER_CHEST_MINUTES = 3 -- (per la Cassa del Minatore, non ancora fatta)
Config.MISSION_MINUTES = 5 -- (per le missioni, non ancora fatte)
Config.STREAK = { 1, 2, "Relic", 5, 7, 10, "RelicEpic" } -- (per la serie giornaliera, non ancora fatta)
Config.GOLD_TOKEN_CHANCE = 1 / 2000 -- Gettone d'Oro: possibilità a ogni evento dal buco

-- Reperti: 30 oggetti da collezione. Ognuno diverso dà +2% di monete per sempre.
-- Un doppione diventa monete: minuti di gioco del veicolo attuale, x rinascite.
Config.RELIC_COIN_BONUS = 0.02
Config.RELIC_LIFETIME = 20 -- secondi: chi tocca il Reperto uscito dal buco entro questo tempo ne riceve uno suo
-- Garanzia: dopo questi Reperti senza un Mitico, il prossimo Leggendario diventa un Mitico che manca.
Config.RELIC_MYTHIC_PITY = 150
Config.RELIC_RARITIES = {
	{ id = "Comune", chance = 0.50, duplicateMinutes = 1, color = Color3.fromRGB(200, 200, 200) },
	{ id = "Raro", chance = 0.30, duplicateMinutes = 3, color = Color3.fromRGB(80, 160, 255) },
	{ id = "Epico", chance = 0.14, duplicateMinutes = 10, color = Color3.fromRGB(180, 90, 255) },
	{ id = "Leggendario", chance = 0.05, duplicateMinutes = 30, color = Color3.fromRGB(255, 190, 40) },
	{ id = "Mitico", chance = 0.01, duplicateMinutes = 120, color = Color3.fromRGB(255, 70, 90) },
}
-- rarity = indice in RELIC_RARITIES. I nomi sono in Texts (relic_R01...).
Config.RELICS = {
	{ id = "R01", rarity = 1 }, { id = "R02", rarity = 1 }, { id = "R03", rarity = 1 }, { id = "R04", rarity = 1 }, { id = "R05", rarity = 1 },
	{ id = "R06", rarity = 1 }, { id = "R07", rarity = 1 }, { id = "R08", rarity = 1 }, { id = "R09", rarity = 1 }, { id = "R10", rarity = 1 },
	{ id = "R11", rarity = 2 }, { id = "R12", rarity = 2 }, { id = "R13", rarity = 2 }, { id = "R14", rarity = 2 },
	{ id = "R15", rarity = 2 }, { id = "R16", rarity = 2 }, { id = "R17", rarity = 2 }, { id = "R18", rarity = 2 },
	{ id = "R19", rarity = 3 }, { id = "R20", rarity = 3 }, { id = "R21", rarity = 3 }, { id = "R22", rarity = 3 }, { id = "R23", rarity = 3 }, { id = "R24", rarity = 3 },
	{ id = "R25", rarity = 4 }, { id = "R26", rarity = 4 }, { id = "R27", rarity = 4 }, { id = "R28", rarity = 4 },
	{ id = "R29", rarity = 5 }, { id = "R30", rarity = 5 },
}

-- Per provare subito i veicoli in Studio: metti per esempio 10000 (solo per i test, poi rimetti 0).
Config.TEST_START_COINS = 0

-- Solo per i test: parti già con questo veicolo (1 = Mani ... 5 = Gru gigante). 0 = spento.
Config.TEST_START_VEHICLE = 0

-- Solo per i test: eventi dal buco ogni 10 secondi e sempre un Reperto. false = normale.
Config.TEST_RELIC_EVENTS = false

-- Solo per i test: menu di prova in Studio (pulsante "TEST" a destra) per dare monete, scegliere il veicolo,
-- far uscire subito un evento, togliere il Gettone e accendere i tempi [TEMPI] nell'Output.
-- Funziona solo in Studio: anche se resta true per sbaglio, nel gioco pubblicato non fa niente.
Config.TEST_MENU = false

-- Solo per i test: eventi dal buco ogni 10 secondi e sempre questo. "" = normale.
-- Valori: "Tesoro", "Reperto", "Creatura", "Gettone".
Config.TEST_EVENT = ""

-- Solo per i test: scrive nell'Output di Studio quale evento esce e, ogni 100 eventi, quanti per tipo.
Config.DEBUG_EVENTS = false

-- Solo per i test: scrive nell'Output di Studio i tempi di ogni giro (andata, ritorno, totale).
Config.DEBUG_TIMING = false

return Config
