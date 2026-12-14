-- Mette nel mondo la mappa (Scenery), gli oggetti da buttare e quello che esce dal buco.
-- I modelli li costruisce Models (solo parti di Roblox, tutto gratis); un modello importato
-- in ServerStorage.Modelli con lo stesso nome prende il loro posto.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Players = game:GetService("Players")
local Config = require(ReplicatedStorage.Shared.Config)
local Style = require(ReplicatedStorage.Shared.Style)
local Models = require(script.Parent.Models)
local Scenery = require(script.Parent.Scenery)

local C = Style.colors

local World = {}

-- Collegati da Main.
World.onPickup = function(_player: Player, _model: Model) end
World.onChestOpen = function(_player: Player, _chest: Model) end
World.onRelicTouch = function(_player: Player) end
World.onGoldTouch = function(_player: Player) end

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

local golds = Instance.new("Folder")
golds.Name = "GettoniOro"
golds.Parent = Workspace
World.golds = golds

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

-- Mappa ------------------------------------------------------------------

function World.buildMap()
	World.counterLabel = Scenery.build()
end

-- Una nuvoletta di polvere (o di scintille) per qualche istante in un punto: si vede da tutti.
local function puff(position: Vector3, color: Color3, amount: number, sparkle: boolean?)
	local holder = make("Part", { Name = "Sbuffo", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, Transparency = 1, Size = Vector3.new(2, 1, 2), Position = position }, Workspace)
	make("ParticleEmitter", {
		Texture = if sparkle then "rbxasset://textures/particles/sparkles_main.dds" else "rbxasset://textures/particles/smoke_main.dds",
		Color = ColorSequence.new(color),
		LightEmission = if sparkle then 1 else 0.1,
		Size = if sparkle then NumberSequence.new(0.8, 0) else NumberSequence.new(2, 6),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 1) }),
		Lifetime = NumberRange.new(0.6, 1.2),
		Rate = amount,
		Speed = NumberRange.new(6, 14),
		SpreadAngle = Vector2.new(180, 180),
		Drag = 3,
	}, holder)
	task.delay(0.15, function()
		local emitter = holder:FindFirstChildOfClass("ParticleEmitter")
		if emitter then
			emitter.Enabled = false
		end
	end)
	task.delay(2, holder.Destroy, holder)
end
World.puff = puff

-- Oggetti -----------------------------------------------------------------

local function weldTo(model: Model, primary: BasePart)
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") and d ~= primary then
			make("WeldConstraint", { Part0 = primary, Part1 = d }, d)
		end
	end
end

function World.spawnObject(index: number): Model
	local tier = Config.TIERS[index]
	local model, primary = Models.object(tier)
	model.Name = tier.id
	weldTo(model, primary)
	model:SetAttribute("Tier", index)

	-- Posizione a caso nell'anello di questo tipo di oggetto, appoggiata sul terreno.
	local boxCFrame, size = model:GetBoundingBox()
	local lift = primary.Position.Y - boxCFrame.Position.Y
	-- Mai sulla piazzetta di partenza (chiosco compreso).
	local spawnFlat = Vector3.new(Config.SPAWN_POSITION.X, 0, Config.SPAWN_POSITION.Z)
	local position = Vector3.zero
	for _ = 1, 8 do
		local angle = math.random() * 2 * math.pi
		local radius = tier.minR + math.random() * (tier.maxR - tier.minR)
		position = Vector3.new(math.cos(angle) * radius, size.Y / 2 + 0.5 + lift, math.sin(angle) * radius)
		if (Vector3.new(position.X, 0, position.Z) - spawnFlat).Magnitude > 24 + math.max(size.X, size.Z) / 2 then
			break
		end
	end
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
	puff(Vector3.new(position.X, 1, position.Z), C.path, math.clamp(size.X * 8, 40, 300))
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
	local chest, box = Models.chest(false)
	chest.Name = "Tesoro"
	make("PointLight", { Color = C.gold, Range = 16, Brightness = 2 }, box)
	make("Sparkles", { SparkleColor = C.goldLight }, box)
	make("Highlight", { FillTransparency = 1, OutlineColor = C.goldLight, DepthMode = Enum.HighlightDepthMode.Occluded }, chest)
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
		puff(box.Position, C.gold, 250, true)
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
	local relic = Models.relic()
	make("PointLight", { Color = C.ring, Range = 20, Brightness = 3 }, relic)
	make("Sparkles", { SparkleColor = C.ring }, relic)
	relic:SetAttribute("Relic", true)

	local claimed: { [number]: boolean } = {}
	relic.Touched:Connect(function(hit: BasePart)
		local character = hit:FindFirstAncestorOfClass("Model")
		local player = character and Players:GetPlayerFromCharacter(character)
		if player and not claimed[player.UserId] then
			claimed[player.UserId] = true
			World.onRelicTouch(player)
			puff(relic.Position, C.ring, 200, true)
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

-- Effetti del buco ------------------------------------------------------------

-- Il buco "sbuffa" prima di un evento: una colonna di nebbia viola e scintille ciano che salgono.
function World.holeBurst()
	local holder = make("Part", { Name = "SbuffoBuco", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, Transparency = 1, Size = Vector3.new(Config.HOLE_SIZE - 10, 1, Config.HOLE_SIZE - 10), Position = Vector3.new(0, -24, 0) }, Workspace)
	make("ParticleEmitter", {
		Texture = "rbxasset://textures/particles/smoke_main.dds",
		Color = ColorSequence.new(C.abyssGlow, C.ink),
		LightEmission = 0.3,
		Size = NumberSequence.new(8, 22),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.4), NumberSequenceKeypoint.new(1, 1) }),
		Lifetime = NumberRange.new(1.5, 2.5),
		Rate = 60,
		Speed = NumberRange.new(25, 40),
		SpreadAngle = Vector2.new(15, 15),
		EmissionDirection = Enum.NormalId.Top,
		RotSpeed = NumberRange.new(-60, 60),
	}, holder)
	make("ParticleEmitter", {
		Color = ColorSequence.new(C.ring, C.ringDeep),
		LightEmission = 1,
		Size = NumberSequence.new(0.9, 0),
		Lifetime = NumberRange.new(1, 2),
		Rate = 140,
		Speed = NumberRange.new(40, 70),
		SpreadAngle = Vector2.new(20, 20),
		EmissionDirection = Enum.NormalId.Top,
		Acceleration = Vector3.new(0, -40, 0),
	}, holder)
	task.delay(Config.EVENT_WARNING, function()
		for _, emitter in holder:GetChildren() do
			if emitter:IsA("ParticleEmitter") then
				emitter.Enabled = false
			end
		end
	end)
	task.delay(Config.EVENT_WARNING + 3, holder.Destroy, holder)
end

-- Pioggia di monete finte (solo grafica) sopra il buco, per qualche secondo.
function World.coinRain(seconds: number)
	local anchor = make("Part", { Name = "PioggiaMonete", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, Transparency = 1, Size = Vector3.new(60, 1, 60), Position = Vector3.new(0, 45, 0) }, Workspace)
	make("ParticleEmitter", {
		Color = ColorSequence.new(C.gold, C.goldLight),
		LightEmission = 0.6,
		Size = NumberSequence.new(1.4),
		Rate = 120,
		Lifetime = NumberRange.new(2, 3),
		Speed = NumberRange.new(10, 20),
		EmissionDirection = Enum.NormalId.Bottom,
		Acceleration = Vector3.new(0, -30, 0),
		RotSpeed = NumberRange.new(-200, 200),
	}, anchor)
	task.delay(seconds, function()
		local emitter = anchor:FindFirstChildOfClass("ParticleEmitter")
		if emitter then
			emitter.Enabled = false
		end
		task.wait(3)
		anchor:Destroy()
	end)
end

-- Gettone d'Oro ----------------------------------------------------------------

-- Un forziere d'oro esce dal buco, con un fascio di luce visibile da tutta la mappa.
-- Lo prende il primo che lo tocca; se nessuno lo tocca sparisce dopo GOLD_LIFETIME secondi.
function World.spawnGold()
	local gold, box = Models.chest(true)
	gold.Name = "GettoneOro"
	local gilded = C.gold
	-- Fascio di luce: un cilindro alto e semitrasparente, fermo (ancorato), che segue il forziere.
	local beam = make("Part", {
		Name = "FascioGettone",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(300, 4, 4),
		Anchored = true,
		Color = Color3.fromRGB(255, 225, 90),
		Material = Enum.Material.Neon,
		Transparency = 0.55,
		CanCollide = false,
		CanQuery = false,
		CanTouch = false,
		CastShadow = false,
	}, nil)
	make("PointLight", { Color = gilded, Range = 30, Brightness = 5 }, box)
	make("Sparkles", { SparkleColor = Color3.fromRGB(255, 240, 150) }, box)
	make("Highlight", { FillColor = gilded, OutlineColor = Color3.new(1, 1, 1), FillTransparency = 0.6 }, gold)
	gold.PrimaryPart = box
	weldTo(gold, box)
	gold:PivotTo(CFrame.new(0, -30, 0))

	local taken = false
	local function onTouched(hit: BasePart)
		if taken then
			return
		end
		local character = hit:FindFirstAncestorOfClass("Model")
		local player = character and Players:GetPlayerFromCharacter(character)
		if player then
			taken = true
			World.onGoldTouch(player)
			gold:Destroy()
		end
	end
	for _, part in gold:GetChildren() do
		if part:IsA("BasePart") then
			part.Touched:Connect(onTouched)
		end
	end

	gold.Parent = golds
	beam.Parent = golds
	task.spawn(function()
		while gold.Parent do
			local position = box.Position
			-- Cilindro sdraiato sull'asse X: ruotato di 90 gradi diventa verticale, la base sul forziere.
			beam.CFrame = CFrame.new(position.X, position.Y + 150, position.Z) * CFrame.Angles(0, 0, math.rad(90))
			task.wait(0.05)
		end
		beam:Destroy()
	end)
	pcall(function()
		box:SetNetworkOwner(nil)
	end)
	-- Esce più piano del tesoro e atterra vicino al bordo, così tutti lo vedono.
	local angle = math.random() * 2 * math.pi
	box.AssemblyLinearVelocity = Vector3.new(math.cos(angle) * 30, 130, math.sin(angle) * 30)

	task.delay(Config.GOLD_LIFETIME, function()
		if gold.Parent then
			gold:Destroy()
		end
	end)
end

return World

