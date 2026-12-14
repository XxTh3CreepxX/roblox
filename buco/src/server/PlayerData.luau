-- Salvataggio dati del giocatore: monete, livello del veicolo, metri riempiti.
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)

-- In un luogo non pubblicato GetDataStore dà errore: il gioco parte lo stesso
-- e i dati restano solo in memoria.
local okStore, store = pcall(function()
	return DataStoreService:GetDataStore("BucoV1")
end)
if not okStore then
	warn("DataStore non disponibile (luogo non pubblicato?): dati solo in memoria")
	store = nil
end

local DEFAULT = { coins = 0, vehicle = 1, meters = 0 }
local cache = {}
-- Se il caricamento fallisce non salviamo, altrimenti i valori di partenza cancellerebbero i dati veri.
local loadFailed: { [Player]: boolean } = {}

local PlayerData = {}

local function intValue(parent: Instance, name: string): IntValue
	local value = parent:FindFirstChild(name) :: IntValue?
	if not value then
		local v = Instance.new("IntValue")
		v.Name = name
		v.Parent = parent
		value = v
	end
	return value :: IntValue
end

-- Classifica in alto a destra (leaderstats) e attributo Vehicle per l'interfaccia.
local function sync(player: Player)
	local data = cache[player]
	if not data then
		return
	end
	local stats = player:FindFirstChild("leaderstats")
	if not stats then
		stats = Instance.new("Folder")
		stats.Name = "leaderstats"
		stats.Parent = player
	end
	intValue(stats, "Coins").Value = data.coins
	intValue(stats, "Meters").Value = data.meters
	player:SetAttribute("Vehicle", data.vehicle)
end

function PlayerData.load(player: Player)
	local data = nil
	if store then
		local ok, result = pcall(function()
			return store:GetAsync("u_" .. player.UserId)
		end)
		if ok then
			data = result
		else
			loadFailed[player] = true
			warn("Caricamento fallito per " .. player.Name .. ": " .. tostring(result))
		end
	end
	local merged = table.clone(DEFAULT)
	if type(data) == "table" then
		for key, value in data do
			merged[key] = value
		end
	end
	if Config.TEST_START_COINS > 0 then
		merged.coins = math.max(merged.coins, Config.TEST_START_COINS)
	end
	if Config.TEST_START_VEHICLE > 0 then
		merged.vehicle = math.clamp(Config.TEST_START_VEHICLE, 1, #Config.VEHICLES)
	end
	cache[player] = merged
	sync(player)
end

function PlayerData.save(player: Player)
	local data = cache[player]
	if not data or not store or loadFailed[player] then
		return
	end
	local ok, err = pcall(function()
		store:SetAsync("u_" .. player.UserId, data)
	end)
	if not ok then
		warn("Salvataggio fallito per " .. player.Name .. ": " .. tostring(err))
	end
end

function PlayerData.get(player: Player)
	return cache[player]
end

function PlayerData.addCoins(player: Player, amount: number)
	local data = cache[player]
	if data then
		data.coins += amount
		sync(player)
	end
end

function PlayerData.removeCoins(player: Player, amount: number)
	local data = cache[player]
	if data then
		data.coins = math.max(0, data.coins - amount)
		sync(player)
	end
end

function PlayerData.addMeters(player: Player, amount: number)
	local data = cache[player]
	if data then
		data.meters += amount
		sync(player)
	end
end

function PlayerData.setVehicle(player: Player, level: number)
	local data = cache[player]
	if data then
		data.vehicle = level
		sync(player)
	end
end

Players.PlayerRemoving:Connect(function(player)
	PlayerData.save(player)
	cache[player] = nil
	loadFailed[player] = nil
end)

-- Salvataggio automatico: ogni 60 secondi, così un crash non fa perdere i progressi.
task.spawn(function()
	while true do
		task.wait(60)
		for _, player in Players:GetPlayers() do
			PlayerData.save(player)
		end
	end
end)

game:BindToClose(function()
	for _, player in Players:GetPlayers() do
		PlayerData.save(player)
	end
end)

return PlayerData
