-- Upgrade del negozio: prezzi ed effetti. Letto sia dal server sia dal client.
-- Per cambiare prezzi o aggiungere livelli basta modificare questa tabella.
local Upgrades = {}

export type Upgrade = {
	id: string,
	prices: { number }, -- prezzo di ogni livello, in ordine: #prices = livello massimo
}

Upgrades.list = {
	-- Spugna potente: ogni colpo toglie più sporco e dà più monete.
	{ id = "sponge", prices = { 50, 150, 400, 1000 } },
	-- Mance: bonus più alto a chi finisce l'auto.
	{ id = "tips", prices = { 40, 120, 300 } },
	-- Portafortuna: perdi meno monete quando infrangi una regola di notte.
	{ id = "charm", prices = { 60, 180, 450 } },
} :: { Upgrade }

Upgrades.byId = {} :: { [string]: Upgrade }
for _, upgrade in Upgrades.list do
	Upgrades.byId[upgrade.id] = upgrade
end

Upgrades.TIPS_PER_LEVEL = 5 -- monete di bonus in più per livello di Mance
Upgrades.CHARM_PER_LEVEL = 3 -- monete di penalità in meno per livello di Portafortuna

-- Nome dell'attributo sul giocatore che contiene il livello (lo legge il client).
function Upgrades.attribute(id: string): string
	return "Upgrade_" .. id
end

function Upgrades.maxLevel(id: string): number
	local upgrade = Upgrades.byId[id]
	return if upgrade then #upgrade.prices else 0
end

-- Prezzo del prossimo livello, o nil se è già al massimo.
function Upgrades.nextPrice(id: string, level: number): number?
	local upgrade = Upgrades.byId[id]
	return upgrade and upgrade.prices[level + 1]
end

-- Effetti
function Upgrades.washPower(spongeLevel: number): number
	return 1 + spongeLevel
end

function Upgrades.cleanBonus(base: number, tipsLevel: number): number
	return base + tipsLevel * Upgrades.TIPS_PER_LEVEL
end

function Upgrades.strikePenalty(base: number, charmLevel: number): number
	return math.max(0, base - charmLevel * Upgrades.CHARM_PER_LEVEL)
end

return Upgrades
