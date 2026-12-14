-- Formule di progressione usate sia dal server sia dall'interfaccia: prezzi della Forza,
-- costo della rinascita, moltiplicatore delle monete. Tutti i numeri vengono da Config.
local Config = require(script.Parent.Config)

local Progress = {}

-- Prezzo del livello di Forza n (1..FORCE_LEVELS): 60 x 1,8^n, arrotondato.
function Progress.forcePrice(level: number): number
	return math.floor(Config.FORCE_PRICE_BASE * Config.FORCE_PRICE_GROWTH ^ level + 0.5)
end

-- Fattore per la velocità di lancio: la gittata cresce col quadrato della velocità,
-- quindi per avere (40 + 6 x livello) stud la velocità va moltiplicata per la radice.
function Progress.throwScale(force: number): number
	local range = Config.FORCE_BASE_RANGE + Config.FORCE_RANGE_PER_LEVEL * force
	return math.sqrt(range / Config.FORCE_BASE_RANGE)
end

-- Costo della prossima rinascita, dopo "rebirths" rinascite già fatte.
function Progress.rebirthCost(rebirths: number): number
	return math.floor(Config.REBIRTH_COST * Config.REBIRTH_COST_GROWTH ^ rebirths + 0.5)
end

-- Moltiplicatore personale delle monete: (1 + 0,5 x rinascite) x (1 + 0,02 x Reperti diversi).
function Progress.multiplier(rebirths: number, relics: number): number
	return (1 + Config.REBIRTH_COIN_BONUS * rebirths) * (1 + Config.RELIC_COIN_BONUS * relics)
end

-- Bonus di strato del server: +10% per strato finito, massimo +100%.
function Progress.layerBonus(layer: number): number
	return 1 + math.min(Config.LAYER_COIN_BONUS * (layer - 1), Config.LAYER_COIN_BONUS_MAX)
end

return Progress
