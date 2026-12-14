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
Config.LAYER_GROWTH = 1.6 -- ogni strato è più profondo del precedente
Config.LAYER_COIN_BONUS = 0.25 -- +25% di monete per ogni strato già riempito
Config.LAYER_BONUS = 100 -- monete (x numero dello strato) a chi ha aiutato a finire lo strato
Config.LAYER_CHESTS = 3 -- tesori che escono dal buco quando uno strato è pieno

-- Lancio
Config.THROW_FORWARD = 70 -- velocità in avanti del lancio
Config.THROW_UP = 45 -- velocità verso l'alto del lancio (con questi valori si arriva a circa 30 stud)
Config.MISSED_THROW_LIFETIME = 6 -- secondi dopo il lancio: se non è nel buco sparisce e ricompare lontano
Config.PICKUP_RANGE_EXTRA = 10 -- distanza in più per raccogliere, oltre al raggio dell'oggetto

-- Oggetti sul terreno
Config.RESPAWN_INTERVAL = 3 -- secondi tra un controllo e l'altro per far ricomparire gli oggetti

-- Eventi: "qualcosa esce dal buco"
Config.EVENT_MIN_GAP = 60
Config.EVENT_MAX_GAP = 120
Config.CHEST_MIN_COINS = 20
Config.CHEST_MAX_COINS = 80
Config.CHEST_LIFETIME = 60 -- secondi prima che un tesoro non aperto sparisca

-- Oggetti da buttare. "vehicle" è il livello di veicolo che serve per portarlo.
-- Gli oggetti più grandi stanno più lontani dal buco (minR e maxR = distanza dal centro).
Config.TIERS = {
	{ id = "Sasso", shape = "Rock", meters = 1, coins = 2, vehicle = 1, count = 30, minR = 45, maxR = 100, color = Color3.fromRGB(125, 120, 115), material = Enum.Material.Slate },
	{ id = "Barile", shape = "Barrel", meters = 3, coins = 6, vehicle = 2, count = 20, minR = 100, maxR = 150, color = Color3.fromRGB(230, 120, 30), material = Enum.Material.Metal },
	{ id = "Auto", shape = "Car", meters = 8, coins = 18, vehicle = 3, count = 12, minR = 150, maxR = 210, color = Color3.fromRGB(40, 120, 220), material = Enum.Material.SmoothPlastic },
	{ id = "Casa", shape = "House", meters = 25, coins = 60, vehicle = 4, count = 7, minR = 210, maxR = 270, color = Color3.fromRGB(235, 225, 200), material = Enum.Material.Brick },
	{ id = "Montagna", shape = "Mountain", meters = 80, coins = 200, vehicle = 5, count = 3, minR = 275, maxR = 320, color = Color3.fromRGB(110, 105, 100), material = Enum.Material.Rock },
}

-- Veicoli (per ora: livello di trasporto + velocità di corsa). Il livello N porta gli oggetti fino al livello N.
Config.VEHICLES = {
	{ id = "Mani", price = 0, speed = 16 },
	{ id = "Carriola", price = 40, speed = 18 },
	{ id = "Pickup", price = 250, speed = 22 },
	{ id = "Camion", price = 1200, speed = 26 },
	{ id = "GruGigante", price = 5000, speed = 30 },
}

-- Per provare subito i veicoli in Studio: metti per esempio 10000 (solo per i test, poi rimetti 0).
Config.TEST_START_COINS = 0

-- Solo per i test: parti già con questo veicolo (1 = Mani ... 5 = Gru gigante). 0 = spento.
Config.TEST_START_VEHICLE = 0

-- Solo per i test: scrive nell'Output di Studio i tempi di ogni giro (andata, ritorno, totale).
Config.DEBUG_TIMING = false

return Config
