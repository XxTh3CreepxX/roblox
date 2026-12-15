-- Riempi il Buco Senza Fondo: prototipo.
-- Raccogli oggetti, lanciali nel buco, guadagna monete, compra veicoli e Forza,
-- rinasci per un bonus permanente, colleziona i Reperti che escono dal buco,
-- scaccia la creatura e cerca il rarissimo Gettone d'Oro.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local Progress = require(ReplicatedStorage.Shared.Progress)
local PlayerData = require(script.Parent.PlayerData)
local World = require(script.Parent.World)
local Carry = require(script.Parent.Carry)
local Hole = require(script.Parent.Hole)
local Relics = require(script.Parent.Relics)
local Creature = require(script.Parent.Creature)
local Events = require(ReplicatedStorage.Shared.Events)
local Style = require(ReplicatedStorage.Shared.Style)
local Vehicles = require(script.Parent.Vehicles)
local Fill = require(script.Parent.Fill)
local Showroom = require(script.Parent.Showroom)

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
-- Scelta del veicolo (tasti 1-5 o barra in basso) e azione della Gru (E dalla cabina).
local selectRemote = Instance.new("RemoteEvent")
selectRemote.Name = "SelectVehicle"
selectRemote.Parent = remotes
local actionRemote = Instance.new("RemoteEvent")
actionRemote.Name = "Action"
actionRemote.Parent = remotes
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
Fill.init()
Showroom.build()
Carry.init(notify, World.objects)
Vehicles.onChange = Carry.dropAll
Vehicles.onSit = Carry.onSit
Relics.init(notify)
Creature.init(notify, World.objects)
Hole.init(notify, World.spawnChest, World.counterLabel, function()
	notify(nil, "gold_out")
	World.spawnGold()
end)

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

-- Gettone d'Oro: negozio gratis e monete x2 per GOLD_DAYS giorni, annunciato a tutto il server.
World.onGoldTouch = function(player: Player)
	PlayerData.grantGold(player)
	PlayerData.saveSoon(player)
	World.coinRain(6)
	notify(nil, "gold_found", player.DisplayName)
	task.delay(2.5, notify, player, "gold_mine", Config.GOLD_DAYS)
end

World.fillAll()
World.startRespawn()

-- Giocatori ----------------------------------------------------------------

local function onCharacter(player: Player, character: Model)
	Carry.watchCharacter(character)
	local humanoid = character:WaitForChild("Humanoid", 10) :: Humanoid?
	if humanoid then
		character:WaitForChild("HumanoidRootPart", 10)
		if PlayerData.get(player) then
			Vehicles.onCharacter(player)
		end
		humanoid.Died:Connect(function()
			Carry.drop(player)
		end)
	end
end

local function onPlayer(player: Player)
	player.CameraMaxZoomDistance = Style.cameraMaxZoom
	-- Con l'aspetto caricato l'altezza del personaggio è quella vera: rimettiamo il veicolo alla quota giusta.
	player.CharacterAppearanceLoaded:Connect(function(character)
		if PlayerData.get(player) and character == player.Character then
			Vehicles.onCharacter(player)
		end
	end)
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
	if player.Character then
		Vehicles.onCharacter(player)
	end
end

Players.PlayerAdded:Connect(onPlayer)
-- Nel caso un giocatore sia entrato prima che lo script partisse (test in Studio).
for _, player in Players:GetPlayers() do
	task.spawn(onPlayer, player)
end
Players.PlayerRemoving:Connect(function(player)
	Carry.dropAll(player)
	Vehicles.remove(player)
end)

-- Lancio e negozio -------------------------------------------------------------

throwRemote.OnServerEvent:Connect(function(player)
	Carry.throw(player)
end)

actionRemote.OnServerEvent:Connect(function(player)
	Carry.action(player)
end)

-- Cambio veicolo: al massimo due volte al secondo (ogni cambio fa comparire un veicolo nuovo).
local lastSelect: { [Player]: number } = {}
selectRemote.OnServerEvent:Connect(function(player, level: any)
	if type(level) ~= "number" or level ~= math.floor(level) then
		return
	end
	if os.clock() - (lastSelect[player] or 0) < 0.5 then
		return
	end
	lastSelect[player] = os.clock()
	if level == Vehicles.level(player) and level >= 3 then
		-- Stesso veicolo: lo richiami accanto a te.
		Vehicles.recall(player)
		return
	end
	Vehicles.select(player, level)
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
	-- Con il Gettone d'Oro attivo il prezzo è 0 (e il veicolo resta tuo anche dopo).
	local price = if PlayerData.goldActive(player) then 0 else vehicle.price
	if data.coins < price then
		notify(player, "not_enough")
		return false
	end
	PlayerData.removeCoins(player, price)
	PlayerData.setVehicle(player, level)
	Vehicles.select(player, level)
	notify(player, "bought", vehicle.id)
	return true
end

-- Forza: un livello alla volta, in ordine.
buyForceRemote.OnServerInvoke = function(player: Player, level: any): boolean
	local data = PlayerData.get(player)
	if not data or type(level) ~= "number" or level ~= data.force + 1 or level > Config.FORCE_LEVELS then
		return false
	end
	local price = if PlayerData.goldActive(player) then 0 else Progress.forcePrice(level)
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
	Carry.dropAll(player)
	PlayerData.rebirth(player)
	Vehicles.select(player, 1)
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
					-- Effetto "inghiottito" per tutti (solo grafica, lo disegna il client).
					notify(nil, "swallow", Vector3.new(position.X, 0, position.Z), model:GetAttribute("Tier"))
					-- Non sparisce: cade sul cumulo in fondo al buco e ci affonda piano.
					Fill.absorb(model :: Model)
				else
					model:Destroy()
				end
			end
		end

		for _, chest in World.chests:GetChildren() do
			local primary = (chest :: Model).PrimaryPart
			if not primary or primary.Position.Y < -60 then
				chest:Destroy()
			end
		end

		for _, gold in World.golds:GetChildren() do
			local primary = gold:IsA("Model") and gold.PrimaryPart
			if primary and primary.Position.Y < -60 then
				gold:Destroy()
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
				local humanoid = (character :: Model):FindFirstChildOfClass("Humanoid")
				if humanoid and humanoid.SeatPart then
					humanoid.Sit = false
					task.wait()
				end
				root.AssemblyLinearVelocity = Vector3.zero
				root.CFrame = CFrame.new(Config.SPAWN_POSITION + Vector3.new(0, 4, 0))
				notify(player, "spat_out")
			end
		end
	end
end)

-- Ogni tanto dal buco esce qualcosa ----------------------------------------------
-- Prima il rombo (testo, scossa della camera, esplosione finta sul fondo), poi l'evento.

local eventCounts = { Gettone = 0, Tesoro = 0, Reperto = 0, Creatura = 0 }

local function holeEvent(kind: Events.Kind)
	notify(nil, "rumble")
	World.holeBurst()
	task.wait(Config.EVENT_WARNING)
	if kind == "Gettone" then
		notify(nil, "gold_out")
		World.spawnGold()
	elseif kind == "Reperto" then
		notify(nil, "relic_out")
		World.spawnRelic()
	elseif kind == "Creatura" then
		notify(nil, "creature_out", Config.CREATURE_HITS)
		task.spawn(Creature.spawn)
	else
		notify(nil, "something_out")
		World.spawnChest()
	end
end

local TEST_KINDS = { Tesoro = true, Reperto = true, Creatura = true, Gettone = true }

-- Solo per i test: 100 estrazioni a vuoto all'avvio, per vedere le percentuali nell'Output senza aspettare.
if Config.DEBUG_EVENTS then
	local counts = { Gettone = 0, Tesoro = 0, Reperto = 0, Creatura = 0 }
	for _ = 1, 100 do
		local kind = Events.roll(Config, math.random, false)
		counts[kind] += 1
	end
	print(string.format("[EVENTI] prova su 100 estrazioni: Tesoro %d, Reperto %d, Creatura %d, Gettone %d (attesi circa 70, 20, 10, 0)", counts.Tesoro, counts.Reperto, counts.Creatura, counts.Gettone))
end

-- Menu di prova (Config.TEST_MENU, solo in Studio) ---------------------------------
-- Il server accetta i comandi solo se il menu è acceso E il gioco gira in Studio.

if Config.TEST_MENU and RunService:IsStudio() then
	local testRemote = Instance.new("RemoteEvent")
	testRemote.Name = "TestMenu"
	testRemote.Parent = remotes
	testRemote.OnServerEvent:Connect(function(player: Player, action: any, value: any)
		if action == "coins" and type(value) == "number" then
			PlayerData.addCoins(player, math.clamp(math.floor(value), 0, 10000000))
		elseif action == "vehicle" and type(value) == "number" and Config.VEHICLES[value] then
			PlayerData.setVehicle(player, value)
			Vehicles.select(player, value)
		elseif action == "event" and (value == "Tesoro" or value == "Reperto" or value == "Creatura" or value == "Gettone") then
			if value == "Creatura" and Creature.isOut() then
				notify(player, "test_busy")
				return
			end
			task.spawn(holeEvent, value)
		elseif action == "clear_gold" then
			PlayerData.clearGold(player)
		elseif action == "timing" then
			Config.DEBUG_TIMING = not Config.DEBUG_TIMING
			print("[TEST] tempi [TEMPI] nell'Output: " .. (if Config.DEBUG_TIMING then "accesi" else "spenti"))
			testRemote:FireAllClients("timing", Config.DEBUG_TIMING)
		end
	end)
	print("[TEST] Menu di prova acceso (Config.TEST_MENU). Spegnilo prima di pubblicare.")
end

task.spawn(function()
	while true do
		local testKind = if TEST_KINDS[Config.TEST_EVENT] then Config.TEST_EVENT elseif Config.TEST_RELIC_EVENTS then "Reperto" else nil
		if testKind then
			task.wait(10)
		else
			task.wait(math.random(Config.EVENT_MIN_GAP, Config.EVENT_MAX_GAP))
		end
		local kind: Events.Kind = testKind or Events.roll(Config, math.random, Creature.isOut())
		if kind == "Creatura" and Creature.isOut() then
			kind = "Tesoro"
		end
		if Config.DEBUG_EVENTS then
			eventCounts[kind] += 1
			local total = eventCounts.Gettone + eventCounts.Tesoro + eventCounts.Reperto + eventCounts.Creatura
			print(string.format("[EVENTI] n. %d: %s", total, kind))
			if total % 100 == 0 then
				print(string.format("[EVENTI] su %d: Tesoro %d, Reperto %d, Creatura %d, Gettone %d", total, eventCounts.Tesoro, eventCounts.Reperto, eventCounts.Creatura, eventCounts.Gettone))
			end
		end
		holeEvent(kind)
	end
end)
