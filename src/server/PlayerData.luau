-- Salvataggio dati del giocatore (monete). Versione prototipo.
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Upgrades = require(ReplicatedStorage.Shared.Upgrades)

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

local function newData()
	return { coins = 0, upgrades = {} }
end

-- Mostra le monete nella classifica in alto a destra (leaderstats).
local function syncLeaderstats(player: Player)
	local data = cache[player]
	local stats = player:FindFirstChild("leaderstats")
	if not stats then
		stats = Instance.new("Folder")
		stats.Name = "leaderstats"
		stats.Parent = player
	end
	local coins = stats:FindFirstChild("Coins") :: IntValue?
	if not coins then
		local value = Instance.new("IntValue")
		value.Name = "Coins"
		value.Parent = stats
		coins = value
	end
	if data and coins then
		coins.Value = data.coins
	end
end

-- I livelli degli upgrade diventano attributi del giocatore, così il negozio
-- sul client li mostra senza chiedere nulla al server.
local function syncUpgrades(player: Player)
	local data = cache[player]
	if not data then
		return
	end
	for _, upgrade in Upgrades.list do
		player:SetAttribute(Upgrades.attribute(upgrade.id), data.upgrades[upgrade.id] or 0)
	end
end

local function finishLoad(player: Player, data)
	data = data or newData()
	data.upgrades = data.upgrades or {} -- salvataggi fatti prima del negozio
	cache[player] = data
	syncLeaderstats(player)
	syncUpgrades(player)
end

function PlayerData.load(player: Player)
	if not store then
		finishLoad(player, nil)
		return
	end
	local ok, data = pcall(function()
		return store:GetAsync("u_" .. player.UserId)
	end)
	if not ok then
		warn("Caricamento fallito per " .. player.Name .. ": " .. tostring(data))
		data = nil
	end
	finishLoad(player, data)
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
		syncLeaderstats(player)
	end
end

-- Toglie monete senza mai scendere sotto zero.
function PlayerData.removeCoins(player: Player, amount: number)
	local data = cache[player]
	if data then
		data.coins = math.max(0, data.coins - amount)
		syncLeaderstats(player)
	end
end

function PlayerData.getUpgrade(player: Player, id: string): number
	local data = cache[player]
	return if data then data.upgrades[id] or 0 else 0
end

-- Compra il livello successivo di un upgrade. Tutto il controllo è qui sul server:
-- il client chiede soltanto. Restituisce true se l'acquisto è andato a buon fine.
function PlayerData.buyUpgrade(player: Player, id: string): (boolean, string)
	local data = cache[player]
	if not data or not Upgrades.byId[id] then
		return false, "shop_error"
	end
	local level = data.upgrades[id] or 0
	local price = Upgrades.nextPrice(id, level)
	if not price then
		return false, "shop_maxed"
	end
	if data.coins < price then
		return false, "shop_no_coins"
	end
	data.coins -= price
	data.upgrades[id] = level + 1
	syncLeaderstats(player)
	syncUpgrades(player)
	return true, "shop_bought"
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
