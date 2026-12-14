-- Reperti: estrazione personale (ognuno riceve il suo), doppioni in monete, garanzia del Mitico.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local PlayerData = require(script.Parent.PlayerData)

local Relics = {}

local notify: (Player?, string, ...any) -> () = function() end

function Relics.init(notifyFn: (Player?, string, ...any) -> ())
	notify = notifyFn
end

local function rollRarity(): number
	local r = math.random()
	local acc = 0
	for index, rarity in Config.RELIC_RARITIES do
		acc += rarity.chance
		if r < acc then
			return index
		end
	end
	return 1
end

local function relicsOf(rarity: number): { string }
	local list = {}
	for _, relic in Config.RELICS do
		if relic.rarity == rarity then
			table.insert(list, relic.id)
		end
	end
	return list
end

local function missingOf(player: Player, rarity: number): { string }
	local list = {}
	for _, id in relicsOf(rarity) do
		if not PlayerData.hasRelic(player, id) then
			table.insert(list, id)
		end
	end
	return list
end

local MYTHIC = #Config.RELIC_RARITIES
local LEGENDARY = MYTHIC - 1

-- Dà un Reperto al giocatore. Se ce l'ha già, lo converte in monete.
function Relics.grant(player: Player)
	local data = PlayerData.get(player)
	if not data then
		return
	end
	local rarity = rollRarity()

	-- Garanzia: dopo troppi Reperti senza Mitico, un Leggendario diventa un Mitico che manca.
	data.relicsSinceMythic += 1
	local pool = relicsOf(rarity)
	if rarity == LEGENDARY and data.relicsSinceMythic >= Config.RELIC_MYTHIC_PITY then
		local missing = missingOf(player, MYTHIC)
		if #missing > 0 then
			rarity = MYTHIC
			pool = missing
		end
	end
	if rarity == MYTHIC then
		data.relicsSinceMythic = 0
	end
	local id = pool[math.random(#pool)]

	if PlayerData.hasRelic(player, id) then
		local minutes = Config.RELIC_RARITIES[rarity].duplicateMinutes
		local rebirthBonus = 1 + Config.REBIRTH_COIN_BONUS * data.rebirths
		local coins = math.floor(minutes * PlayerData.minuteValue(player) * rebirthBonus)
		PlayerData.addCoins(player, coins)
		notify(player, "relic_dupe", id, coins)
	else
		PlayerData.addRelic(player, id)
		PlayerData.saveSoon(player)
		notify(player, "relic_new", id, rarity)
	end
end

return Relics
