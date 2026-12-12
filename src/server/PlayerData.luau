-- Salvataggio dati del giocatore (monete). Versione prototipo.
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")

-- In un luogo non pubblicato GetDataStore dà errore: il gioco parte lo stesso
-- e le monete restano solo in memoria.
local okStore, store = pcall(function()
	return DataStoreService:GetDataStore("AutolavaggioV1")
end)
if not okStore then
	warn("DataStore non disponibile (luogo non pubblicato?): monete solo in memoria")
	store = nil
end
local cache = {}

local PlayerData = {}

local DEFAULT = { coins = 0 }

function PlayerData.load(player: Player)
	if not store then
		cache[player] = table.clone(DEFAULT)
		return
	end
	local ok, data = pcall(function()
		return store:GetAsync("u_" .. player.UserId)
	end)
	if not ok then
		warn("Caricamento fallito per " .. player.Name .. ": " .. tostring(data))
		data = nil
	end
	cache[player] = data or table.clone(DEFAULT)
end

function PlayerData.save(player: Player)
	local data = cache[player]
	if not data or not store then
		return
	end
	local ok, err = pcall(function()
		store:SetAsync("u_" .. player.UserId, data)
	end)
	if not ok then
		warn("Salvataggio fallito per " .. player.Name .. ": " .. tostring(err))
	end
end

function PlayerData.addCoins(player: Player, amount: number)
	local data = cache[player]
	if data then
		data.coins += amount
	end
end

function PlayerData.get(player: Player)
	return cache[player]
end

Players.PlayerRemoving:Connect(function(player)
	PlayerData.save(player)
	cache[player] = nil
end)

game:BindToClose(function()
	for _, player in Players:GetPlayers() do
		PlayerData.save(player)
	end
end)

return PlayerData
