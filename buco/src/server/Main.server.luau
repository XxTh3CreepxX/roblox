-- Riempi il Buco Senza Fondo: prototipo.
-- Raccogli oggetti, lanciali nel buco, guadagna monete, compra veicoli e Forza,
-- rinasci per un bonus permanente, colleziona i Reperti che escono dal buco.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local Progress = require(ReplicatedStorage.Shared.Progress)
local PlayerData = require(script.Parent.PlayerData)
local World = require(script.Parent.World)
local Carry = require(script.Parent.Carry)
local Hole = require(script.Parent.Hole)
local Relics = require(script.Parent.Relics)

-- Messaggi tra server e client.
local remotes = Instance.new("Folder")
remotes.Name = "BucoRemotes"
local notifyRemote = Instance.new("RemoteEvent")
notifyRemote.Name = "Notify"
notifyRemote.Parent = remotes
local throwRemote = Instance.new("RemoteEvent")
throwRemote.Name = "Throw"
throwRemote.Parent = remotes
local buyRemote = Instance.new("RemoteFunction")
buyRemote.Name = "Buy"
buyRemote.Parent = remotes
local buyForceRemote = Instance.new("RemoteFunction")
buyForceRemote.Name = "BuyForce"
buyForceRemote.Parent = remotes
local rebirthRemote = Instance.new("RemoteFunction")
rebirthRemote.Name = "Rebirth"
rebirthRemote.Parent = remotes
remotes.Parent = ReplicatedStorage

-- Il server manda solo la chiave del testo e i numeri: il client traduce.
local function notify(target: Player?, key: string, ...: any)
	if target then
		notifyRemote:FireClient(target, key, ...)
	else
		notifyRemote:FireAllClients(key, ...)
	end
end

World.buildMap()
Carry.init(notify)
Relics.init(notify)
Hole.init(notify, World.spawnChest, World.counterLabel)

World.onPickup = Carry.pickup
-- Tesoro: da 0,3 a 1 minuto di gioco del veicolo attuale, x bonus di strato, rinascite e Reperti.
World.onChestOpen = function(player: Player, _chest: Model)
	local low, high = Config.CHEST_MINUTES[1], Config.CHEST_MINUTES[2]
	local minutes = low + math.random() * (high - low)
	local coins = math.floor(minutes * PlayerData.minuteValue(player) * Hole.layerBonus() * PlayerData.multiplier(player))
	PlayerData.addCoins(player, coins)
	notify(player, "chest", coins)
end

World.onRelicTouch = Relics.grant

World.fillAll()
World.startRespawn()

-- Giocatori ----------------------------------------------------------------

-- La velocità di corsa dipende dal veicolo.
local function applySpeed(player: Player)
	local data = PlayerData.get(player)
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if data and humanoid then
		humanoid.WalkSpeed = Config.VEHICLES[data.vehicle].speed
	end
end

local function onCharacter(player: Player, character: Model)
	local humanoid = character:WaitForChild("Humanoid", 10) :: Humanoid?
	if humanoid then
		applySpeed(player)
		humanoid.Died:Connect(function()
			Carry.drop(player)
		end)
	end
end

local function onPlayer(player: Player)
	player.CharacterAdded:Connect(function(character)
		onCharacter(player, character)
	end)
	player.CharacterRemoving:Connect(function()
		Carry.drop(player)
	end)
	if player.Character then
		task.spawn(onCharacter, player, player.Character)
	end
	PlayerData.load(player)
	applySpeed(player)
end

Players.PlayerAdded:Connect(onPlayer)
-- Nel caso un giocatore sia entrato prima che lo script partisse (test in Studio).
for _, player in Players:GetPlayers() do
	task.spawn(onPlayer, player)
end
Players.PlayerRemoving:Connect(function(player)
	Carry.drop(player)
end)

-- Lancio e negozio -------------------------------------------------------------

throwRemote.OnServerEvent:Connect(function(player)
	Carry.throw(player)
end)

-- Si compra un veicolo alla volta, in ordine. Il server controlla tutto.
buyRemote.OnServerInvoke = function(player: Player, level: any): boolean
	local data = PlayerData.get(player)
	if not data or type(level) ~= "number" or level ~= data.vehicle + 1 then
		return false
	end
	local vehicle = Config.VEHICLES[level]
	if not vehicle then
		return false
	end
	if data.coins < vehicle.price then
		notify(player, "not_enough")
		return false
	end
	PlayerData.removeCoins(player, vehicle.price)
	PlayerData.setVehicle(player, level)
	applySpeed(player)
	notify(player, "bought", vehicle.id)
	return true
end

-- Forza: un livello alla volta, in ordine.
buyForceRemote.OnServerInvoke = function(player: Player, level: any): boolean
	local data = PlayerData.get(player)
	if not data or type(level) ~= "number" or level ~= data.force + 1 or level > Config.FORCE_LEVELS then
		return false
	end
	local price = Progress.forcePrice(level)
	if data.coins < price then
		notify(player, "not_enough")
		return false
	end
	PlayerData.removeCoins(player, price)
	PlayerData.setForce(player, level)
	notify(player, "force_bought", level)
	return true
end

-- Rinascita: serve l'ultimo veicolo e il costo in monete.
rebirthRemote.OnServerInvoke = function(player: Player): boolean
	local data = PlayerData.get(player)
	if not data then
		return false
	end
	if data.vehicle < #Config.VEHICLES then
		notify(player, "rebirth_need_vehicle", Config.VEHICLES[#Config.VEHICLES].id)
		return false
	end
	if data.coins < Progress.rebirthCost(data.rebirths) then
		notify(player, "not_enough")
		return false
	end
	Carry.drop(player)
	PlayerData.rebirth(player)
	applySpeed(player)
	PlayerData.saveSoon(player)
	notify(nil, "rebirth_done", player.DisplayName, data.rebirths)
	return true
end

-- Controllo del buco, 10 volte al secondo --------------------------------------

local half = Config.HOLE_SIZE / 2 + 2

local function insideHole(position: Vector3): boolean
	return math.abs(position.X) < half and math.abs(position.Z) < half
end

task.spawn(function()
	while true do
		task.wait(0.1)

		-- Oggetti caduti: nel buco riempiono, fuori dalla mappa spariscono e basta.
		for _, model in World.objects:GetChildren() do
			local primary = (model :: Model).PrimaryPart
			if not primary then
				model:Destroy()
				continue
			end
			if model:GetAttribute("Carrier") then
				continue
			end
			local position = primary.Position
			if position.Y < Config.CREDIT_DEPTH then
				if insideHole(position) then
					local thrower = Players:GetPlayerByUserId(model:GetAttribute("ThrownBy") or 0)
					Hole.fill(model:GetAttribute("Tier"), thrower)
				end
				model:Destroy()
			end
		end

		for _, chest in World.chests:GetChildren() do
			local primary = (chest :: Model).PrimaryPart
			if not primary or primary.Position.Y < -60 then
				chest:Destroy()
			end
		end

		for _, relic in World.relics:GetChildren() do
			if (relic :: BasePart).Position.Y < -60 then
				relic:Destroy()
			end
		end

		-- Chi cade nel buco viene sputato fuori vicino al punto di nascita.
		for _, player in Players:GetPlayers() do
			local character = player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
			if root and root.Position.Y < Config.SPIT_DEPTH then
				Carry.drop(player)
				root.AssemblyLinearVelocity = Vector3.zero
				root.CFrame = CFrame.new(Config.SPAWN_POSITION + Vector3.new(0, 4, 0))
				notify(player, "spat_out")
			end
		end
	end
end)

-- Ogni tanto dal buco esce qualcosa ----------------------------------------------

task.spawn(function()
	while true do
		if Config.TEST_RELIC_EVENTS then
			task.wait(10)
		else
			task.wait(math.random(Config.EVENT_MIN_GAP, Config.EVENT_MAX_GAP))
		end
		if Config.TEST_RELIC_EVENTS or math.random() < Config.EVENT_RELIC_CHANCE then
			notify(nil, "relic_out")
			World.spawnRelic()
		else
			notify(nil, "something_out")
			World.spawnChest()
		end
	end
end)
