-- Valori di gioco: modificali qui, non nel codice.
local Config = {}

Config.DAY_LENGTH = 240 -- secondi di giorno (4 minuti)
Config.NIGHT_LENGTH = 360 -- secondi di notte (6 minuti)
Config.MAX_PLAYERS_PER_SERVER = 4 -- da impostare anche nelle impostazioni del gioco in Studio

-- Lavaggio
Config.DIRT_PER_CAR = 20 -- colpi necessari per pulire un'auto
Config.COINS_PER_HIT = 1 -- monete per ogni colpo di lavaggio
Config.CAR_CLEAN_BONUS = 10 -- bonus a chi dà l'ultimo colpo
Config.WASH_COOLDOWN = 0.15 -- secondi minimi tra due colpi dello stesso giocatore (anti autoclicker)
Config.NEXT_CAR_DELAY = 2 -- secondi prima che arrivi l'auto successiva

-- Colori dell'auto
Config.CAR_CLEAN_COLOR = Color3.fromRGB(200, 30, 40)
Config.CAR_DIRTY_COLOR = Color3.fromRGB(95, 75, 50)

return Config
