-- Valori di gioco: modificali qui, non nel codice.
local Config = {}

Config.DAY_LENGTH = 240 -- secondi di giorno (4 minuti)
Config.NIGHT_LENGTH = 360 -- secondi di notte (6 minuti)
Config.START_AT_NIGHT = false -- metti true per provare subito la notte in Studio
Config.MAX_PLAYERS_PER_SERVER = 4 -- da impostare anche nelle impostazioni del gioco in Studio

-- Lavaggio
Config.DIRT_PER_CAR = 20 -- colpi necessari per pulire un'auto
Config.COINS_PER_HIT = 1 -- monete per ogni colpo di lavaggio
Config.CAR_CLEAN_BONUS = 10 -- bonus a chi dà l'ultimo colpo
Config.WASH_COOLDOWN = 0.15 -- secondi minimi tra due colpi dello stesso giocatore (anti autoclicker)
Config.NEXT_CAR_DELAY = 2 -- secondi prima che arrivi l'auto successiva

-- Notte: cliente senza targa (regola 1: non lavare un'auto senza targa)
Config.NO_PLATE_CHANCE = 0.3 -- probabilità che un'auto di notte sia senza targa
Config.NO_PLATE_WAIT = 15 -- secondi dopo i quali l'auto senza targa se ne va da sola
Config.RULE_BONUS = 15 -- monete a tutti se la regola viene rispettata

-- Notte: luci che si spengono (regola 2: se le luci si spengono, resta fermo)
Config.LIGHTS_OFF_MIN_GAP = 45 -- secondi minimi tra due blackout
Config.LIGHTS_OFF_MAX_GAP = 75 -- secondi massimi tra due blackout
Config.LIGHTS_WARNING = 1.5 -- secondi di sfarfallio prima del buio
Config.LIGHTS_OFF_DURATION = 6 -- secondi di buio
Config.LIGHTS_OFF_GRACE = 1 -- secondi per fermarsi dopo che si spegne la luce

-- Errori
Config.STRIKE_PENALTY = 10 -- monete perse per ogni regola infranta
Config.MAX_STRIKES = 3 -- dopo 3 errori il giocatore viene mandato a casa fino al mattino

-- Colori dell'auto
Config.CAR_CLEAN_COLOR = Color3.fromRGB(200, 30, 40)
Config.CAR_DIRTY_COLOR = Color3.fromRGB(95, 75, 50)

return Config
