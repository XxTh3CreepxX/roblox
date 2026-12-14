-- Salvataggio dati del giocatore: monete, veicolo, metri riempiti, Forza, rinascite, Reperti.
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local Progress = require(ReplicatedStorage.Shared.Progress)

-- In un luogo non pubblicato GetDataStore dà errore: il gioco parte lo stesso
-- e i dati restano solo in memoria.
local okStore, store = pcall(function()
	return DataStoreService:GetDataStore("BucoV1")
end)
if not okStore then
	warn("DataStore non disponibile (luogo non pubblicato?): dati solo in memoria")
	store = nil
end

-- relics: { [id del Reperto] = true }; relicsSinceMythic conta i Reperti ricevuti dall'ultimo Mitico (garanzia).
-- relics non sta qui: ogni giocatore deve avere la sua tabella, non una condivisa.
local DEFAULT = { coins = 0, vehicle = 1, meters = 0, force = 0, rebirths = 0, relicsSinceMythic = 0 }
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
	intValue(stats, "Rebirths").Value = data.rebirths
	player:SetAttribute("Vehicle", data.vehicle)
	player:SetAttribute("Force", data.force)
	player:SetAttribute("Rebirths", data.rebirths)
	-- Reperti posseduti come testo "R01,R07,..." per la Bacheca del client.
	local owned = {}
	for _, relic in Config.RELICS do
		if data.relics[relic.id] then
			table.insert(owned, relic.id)
		end
	end
	player:SetAttribute("Relics", table.concat(owned, ","))
	player:SetAttribute("Multiplier", PlayerData.multiplier(player))
end

local function countRelics(data): number
	local n = 0
	for _, relic in Config.RELICS do
		if data.relics[relic.id] then
			n += 1
		end
	end
	return n
end

-- Moltiplicatore personale (rinascite e Reperti), senza il bonus di strato del server.
function PlayerData.multiplier(player: Player): number
	local data = cache[player]
	if not data then
		return 1
	end
	return Progress.multiplier(data.rebirths, countRelics(data))
end

-- Monete di "un minuto di gioco" con il veicolo attuale: base dei premi fissi.
function PlayerData.minuteValue(player: Player): number
	local data = cache[player]
	local vehicle = data and Config.VEHICLES[data.vehicle]
	return if vehicle then vehicle.minuteValue else Config.VEHICLES[1].minuteValue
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
	merged.relics = {}
	if type(data) == "table" then
		for key, value in data do
			if key == "relics" then
				if type(value) == "table" then
					for id, owned in value do
						if owned == true then
							merged.relics[id] = true
						end
					end
				end
			else
				merged[key] = value
			end
		end
	end
	merged.vehicle = math.clamp(merged.vehicle, 1, #Config.VEHICLES)
	merged.force = math.clamp(merged.force, 0, Config.FORCE_LEVELS)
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

function PlayerData.setForce(player: Player, level: number)
	local data = cache[player]
	if data then
		data.force = level
		sync(player)
	end
end

-- Rinascita: azzera monete, veicolo e Forza; restano Reperti e metri. Il controllo del costo lo fa Main.
function PlayerData.rebirth(player: Player)
	local data = cache[player]
	if data then
		data.coins = 0
		data.vehicle = 1
		data.force = 0
		data.rebirths += 1
		sync(player)
	end
end

function PlayerData.hasRelic(player: Player, id: string): boolean
	local data = cache[player]
	return data ~= nil and data.relics[id] == true
end

function PlayerData.addRelic(player: Player, id: string)
	local data = cache[player]
	if data then
		data.relics[id] = true
		sync(player)
	end
end

-- Salva subito, senza bloccare chi chiama (dopo una rinascita o un Reperto nuovo).
function PlayerData.saveSoon(player: Player)
	task.spawn(PlayerData.save, player)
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
