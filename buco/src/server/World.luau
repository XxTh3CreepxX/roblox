-- Costruisce dal codice la mappa (terreno con il buco al centro), gli oggetti
-- da buttare e i tesori che escono dal buco. Niente modelli esterni: solo parti
-- di Roblox, quindi tutto gratis. Più avanti si possono sostituire con modelli
-- fatti in Studio, tenendo gli stessi attributi.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Players = game:GetService("Players")
local Config = require(ReplicatedStorage.Shared.Config)

local World = {}

-- Collegati da Main.
World.onPickup = function(_player: Player, _model: Model) end
World.onChestOpen = function(_player: Player, _chest: Model) end
World.onRelicTouch = function(_player: Player) end

local objects = Instance.new("Folder")
objects.Name = "Oggetti"
objects.Parent = Workspace
World.objects = objects

local chests = Instance.new("Folder")
chests.Name = "Tesori"
chests.Parent = Workspace
World.chests = chests

local relics = Instance.new("Folder")
relics.Name = "Reperti"
relics.Parent = Workspace
World.relics = relics

World.counterLabel = nil :: TextLabel?

local function make(className: string, props: { [string]: any }, parent: Instance?): any
	local p = Instance.new(className)
	if p:IsA("BasePart") then
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
	end
	for key, value in props do
		(p :: any)[key] = value
	end
	p.Parent = parent
	return p
end

local function pick<T>(list: { T }): T
	return list[math.random(1, #list)]
end

-- Mappa ------------------------------------------------------------------

function World.buildMap()
	-- Il Baseplate del modello di Studio coprirebbe il buco: lo togliamo (solo durante il gioco).
	local baseplate = Workspace:FindFirstChild("Baseplate")
	if baseplate and baseplate:IsA("BasePart") then
		baseplate:Destroy()
	end

	local map = Instance.new("Model")
	map.Name = "Mappa"

	local H = Config.HOLE_SIZE
	local M = Config.MAP_SIZE
	local side = (M - H) / 2
	local grass = Color3.fromRGB(95, 165, 75)

	-- Quattro lastre di terreno intorno al buco quadrato.
	local function ground(size: Vector3, position: Vector3)
		make("Part", { Name = "Terreno", Anchored = true, Size = size, Position = position, Color = grass, Material = Enum.Material.Grass }, map)
	end
	ground(Vector3.new(M, 4, side), Vector3.new(0, -2, H / 2 + side / 2))
	ground(Vector3.new(M, 4, side), Vector3.new(0, -2, -(H / 2 + side / 2)))
	ground(Vector3.new(side, 4, H), Vector3.new(H / 2 + side / 2, -2, 0))
	ground(Vector3.new(side, 4, H), Vector3.new(-(H / 2 + side / 2), -2, 0))

	-- Pareti nere che scendono nel vuoto e un bordino giallo basso.
	local D = Config.HOLE_WALL_DEPTH
	local black = Color3.fromRGB(15, 12, 10)
	local yellow = Color3.fromRGB(240, 200, 40)
	for _, s in { 1, -1 } do
		make("Part", { Name = "Parete", Anchored = true, Size = Vector3.new(H + 2, D, 1), Position = Vector3.new(0, -D / 2, s * (H / 2 + 0.5)), Color = black, Material = Enum.Material.Slate }, map)
		make("Part", { Name = "Parete", Anchored = true, Size = Vector3.new(1, D, H), Position = Vector3.new(s * (H / 2 + 0.5), -D / 2, 0), Color = black, Material = Enum.Material.Slate }, map)
		make("Part", { Name = "Bordo", Anchored = true, Size = Vector3.new(H + 4, 1, 1), Position = Vector3.new(0, 0.5, s * (H / 2 + 1.5)), Color = yellow }, map)
		make("Part", { Name = "Bordo", Anchored = true, Size = Vector3.new(1, 1, H + 4), Position = Vector3.new(s * (H / 2 + 1.5), 0.5, 0), Color = yellow }, map)
	end

	-- Contatore gigante sopra il buco (solo numeri, così vale in ogni lingua).
	local anchor = make("Part", { Name = "Contatore", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, Transparency = 1, Size = Vector3.one, Position = Vector3.new(0, 28, 0) }, map)
	local billboard = make("BillboardGui", { Size = UDim2.fromScale(44, 11), LightInfluence = 0, MaxDistance = 2000 }, anchor)
	local label = make("TextLabel", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		TextScaled = true,
		Font = Enum.Font.GothamBlack,
		TextColor3 = Color3.new(1, 1, 1),
		Text = "",
	}, billboard)
	make("UIStroke", { Thickness = 4, Color = Color3.new(0, 0, 0) }, label)
	World.counterLabel = label

	-- Punto di nascita lontano dal buco.
	local found = false
	for _, d in Workspace:GetDescendants() do
		if d:IsA("SpawnLocation") then
			d.Anchored = true
			d.CFrame = CFrame.new(Config.SPAWN_POSITION)
			found = true
		end
	end
	if not found then
		make("SpawnLocation", { Anchored = true, Size = Vector3.new(12, 1, 12), Position = Config.SPAWN_POSITION, Duration = 0, Color = Color3.fromRGB(60, 60, 70) }, map)
	end

	map.Parent = Workspace
end

-- Oggetti -----------------------------------------------------------------
-- Ogni costruttore crea le parti intorno all'origine e restituisce la parte principale.

local builders = {}

builders.Rock = function(tier, model)
	local s = 2.5 + math.random() * 1.5
	return make("Part", { Name = "Corpo", Size = Vector3.new(s, s * 0.8, s * 1.1), Color = tier.color, Material = tier.material }, model)
end

builders.Barrel = function(tier, model)
	local body = make("Part", { Name = "Corpo", Shape = Enum.PartType.Cylinder, Size = Vector3.new(5, 3.5, 3.5), Color = tier.color, Material = tier.material }, model)
	body.CFrame = CFrame.Angles(0, 0, math.rad(90)) -- in piedi
	return body
end

builders.Car = function(tier, model)
	local colors = { tier.color, Color3.fromRGB(200, 40, 45), Color3.fromRGB(240, 240, 240), Color3.fromRGB(30, 30, 35), Color3.fromRGB(250, 200, 40) }
	local body = make("Part", { Name = "Corpo", Size = Vector3.new(7, 2.5, 14), Position = Vector3.zero, Color = pick(colors), Material = tier.material }, model)
	make("Part", { Name = "Cabina", Size = Vector3.new(6, 2.2, 7), Position = Vector3.new(0, 2.35, -1), Color = Color3.fromRGB(40, 50, 60), Material = Enum.Material.Glass, Transparency = 0.3 }, model)
	for _, offset in { Vector3.new(-3.6, -1.2, 4.5), Vector3.new(3.6, -1.2, 4.5), Vector3.new(-3.6, -1.2, -4.5), Vector3.new(3.6, -1.2, -4.5) } do
		make("Part", { Name = "Ruota", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1, 2.4, 2.4), Position = offset, Color = Color3.fromRGB(25, 25, 25) }, model)
	end
	return body
end

builders.House = function(tier, model)
	local walls = { tier.color, Color3.fromRGB(200, 120, 90), Color3.fromRGB(170, 200, 230), Color3.fromRGB(240, 210, 140) }
	local body = make("Part", { Name = "Corpo", Size = Vector3.new(14, 10, 14), Position = Vector3.zero, Color = pick(walls), Material = tier.material }, model)
	-- Tetto a due falde: un blocco ruotato di 45 gradi, mezzo dentro i muri.
	local roof = make("Part", { Name = "Tetto", Size = Vector3.new(15, 9.9, 9.9), Color = Color3.fromRGB(150, 50, 40), Material = Enum.Material.Slate }, model)
	roof.CFrame = CFrame.new(0, 5, 0) * CFrame.Angles(math.rad(45), 0, 0)
	make("Part", { Name = "Porta", Size = Vector3.new(3, 5, 0.3), Position = Vector3.new(0, -2.5, -7.1), Color = Color3.fromRGB(90, 55, 30) }, model)
	for _, x in { -4, 4 } do
		make("Part", { Name = "Finestra", Size = Vector3.new(2.5, 2.5, 0.3), Position = Vector3.new(x, 1, -7.1), Color = Color3.fromRGB(160, 210, 255), Material = Enum.Material.Glass }, model)
	end
	return body
end

builders.Mountain = function(tier, model)
	local base = make("Part", { Name = "Corpo", Size = Vector3.new(26, 8, 26), Position = Vector3.zero, Color = tier.color, Material = tier.material }, model)
	make("Part", { Name = "Roccia", Size = Vector3.new(18, 8, 18), Position = Vector3.new(1, 8, -1), Color = tier.color, Material = tier.material }, model)
	make("Part", { Name = "Roccia", Size = Vector3.new(10, 6, 10), Position = Vector3.new(-1, 15, 1), Color = tier.color, Material = tier.material }, model)
	make("Part", { Name = "Neve", Size = Vector3.new(6, 3, 6), Position = Vector3.new(0, 19.5, 0), Color = Color3.new(1, 1, 1), Material = Enum.Material.Snow }, model)
	return base
end

local function weldTo(model: Model, primary: BasePart)
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") and d ~= primary then
			make("WeldConstraint", { Part0 = primary, Part1 = d }, d)
		end
	end
end

function World.spawnObject(index: number): Model
	local tier = Config.TIERS[index]
	local model = Instance.new("Model")
	model.Name = tier.id
	local primary = builders[tier.shape](tier, model)
	model.PrimaryPart = primary
	weldTo(model, primary)
	model:SetAttribute("Tier", index)

	-- Posizione a caso nell'anello di questo tipo di oggetto, appoggiata sul terreno.
	local boxCFrame, size = model:GetBoundingBox()
	local lift = primary.Position.Y - boxCFrame.Position.Y
	local angle = math.random() * 2 * math.pi
	local radius = tier.minR + math.random() * (tier.maxR - tier.minR)
	local position = Vector3.new(math.cos(angle) * radius, size.Y / 2 + 0.5 + lift, math.sin(angle) * radius)
	model:PivotTo(CFrame.new(position) * CFrame.Angles(0, math.random() * 2 * math.pi, 0) * primary.CFrame.Rotation)

	-- ProximityPrompt: funziona con tastiera (E), telefono e controller.
	-- I testi li traduce il client nella lingua del giocatore.
	local prompt = make("ProximityPrompt", {
		Name = "Raccogli",
		ActionText = "Pick up",
		ObjectText = tier.id,
		KeyboardKeyCode = Enum.KeyCode.E,
		HoldDuration = (index - 1) * 0.25,
		MaxActivationDistance = math.max(size.X, size.Z) / 2 + Config.PICKUP_RANGE_EXTRA,
		RequiresLineOfSight = false,
	}, primary)
	prompt:SetAttribute("Tier", index)
	prompt.Triggered:Connect(function(player: Player)
		World.onPickup(player, model)
	end)

	model.Parent = objects
	return model
end

function World.fillAll()
	for index, tier in Config.TIERS do
		for _ = 1, tier.count do
			World.spawnObject(index)
		end
	end
end

-- Un oggetto sparito (finito nel buco o caduto fuori) ricompare dopo "respawn" secondi del suo tipo.
function World.startRespawn()
	local pending: { [number]: { number } } = {}
	task.spawn(function()
		while true do
			task.wait(Config.RESPAWN_INTERVAL)
			local now = os.clock()
			local counts = {}
			for _, model in objects:GetChildren() do
				local t = model:GetAttribute("Tier")
				if t then
					counts[t] = (counts[t] or 0) + 1
				end
			end
			for index, tier in Config.TIERS do
				local queue = pending[index] or {}
				pending[index] = queue
				local missing = tier.count - (counts[index] or 0)
				-- Ogni oggetto che manca ha il suo orario di ricomparsa.
				while #queue < missing do
					table.insert(queue, now + tier.respawn)
				end
				while #queue > math.max(missing, 0) do
					table.remove(queue)
				end
				while #queue > 0 and queue[1] <= now do
					table.remove(queue, 1)
					World.spawnObject(index)
				end
			end
		end
	end)
end

-- Tesori ------------------------------------------------------------------

-- Un forziere viene sparato fuori dal buco e atterra sul terreno lì vicino.
function World.spawnChest()
	local chest = Instance.new("Model")
	chest.Name = "Tesoro"
	local box = make("Part", { Name = "Corpo", Size = Vector3.new(4, 3, 3), Color = Color3.fromRGB(120, 75, 35), Material = Enum.Material.Wood }, chest)
	make("Part", { Name = "Coperchio", Size = Vector3.new(4.2, 0.8, 3.2), Position = Vector3.new(0, 1.9, 0), Color = Color3.fromRGB(255, 200, 40), Material = Enum.Material.Metal }, chest)
	make("PointLight", { Color = Color3.fromRGB(255, 210, 80), Range = 14, Brightness = 2 }, box)
	make("Sparkles", { SparkleColor = Color3.fromRGB(255, 220, 90) }, box)
	chest.PrimaryPart = box
	weldTo(chest, box)
	chest:PivotTo(CFrame.new(0, -30, 0))

	local prompt = make("ProximityPrompt", { Name = "Apri", ActionText = "Open", ObjectText = "Treasure", RequiresLineOfSight = false, MaxActivationDistance = 12 }, box)
	prompt:SetAttribute("Chest", true)
	local opened = false
	prompt.Triggered:Connect(function(player: Player)
		if opened then
			return
		end
		opened = true
		World.onChestOpen(player, chest)
		chest:Destroy()
	end)

	chest.Parent = chests
	pcall(function()
		box:SetNetworkOwner(nil)
	end)
	local angle = math.random() * 2 * math.pi
	box.AssemblyLinearVelocity = Vector3.new(math.cos(angle) * 45, 150, math.sin(angle) * 45)
	box.AssemblyAngularVelocity = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 10

	task.delay(Config.CHEST_LIFETIME, function()
		if chest.Parent then
			chest:Destroy()
		end
	end)
end

-- Reperti ----------------------------------------------------------------

-- Un Reperto luminoso esce dal buco. È personale: chiunque lo tocchi entro RELIC_LIFETIME
-- secondi ne riceve uno suo (una volta sola per giocatore), poi sparisce.
function World.spawnRelic()
	local relic = make("Part", {
		Name = "Reperto",
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(3, 3, 3),
		Color = Color3.fromRGB(140, 255, 220),
		Material = Enum.Material.Neon,
	}, nil)
	make("PointLight", { Color = Color3.fromRGB(140, 255, 220), Range = 18, Brightness = 3 }, relic)
	make("Sparkles", { SparkleColor = Color3.fromRGB(200, 255, 240) }, relic)
	relic:SetAttribute("Relic", true)
	relic.CFrame = CFrame.new(0, -30, 0)

	local claimed: { [number]: boolean } = {}
	relic.Touched:Connect(function(hit: BasePart)
		local character = hit:FindFirstAncestorOfClass("Model")
		local player = character and Players:GetPlayerFromCharacter(character)
		if player and not claimed[player.UserId] then
			claimed[player.UserId] = true
			World.onRelicTouch(player)
		end
	end)

	relic.Parent = relics
	pcall(function()
		relic:SetNetworkOwner(nil)
	end)
	local angle = math.random() * 2 * math.pi
	relic.AssemblyLinearVelocity = Vector3.new(math.cos(angle) * 40, 150, math.sin(angle) * 40)

	task.delay(Config.RELIC_LIFETIME, function()
		if relic.Parent then
			relic:Destroy()
		end
	end)
end

return World
