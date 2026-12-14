-- La creatura che ogni tanto esce dal buco (paura lieve: buffa e un po' inquietante, mai cattiva).
-- Salta fuori, insegue il giocatore più vicino per CREATURE_CHASE_TIME secondi e, se lo tocca,
-- gli fa cadere l'oggetto che porta. Nessun danno, nessuna morte.
-- Chi la colpisce con un oggetto lanciato le toglie un punto; a CREATURE_HITS colpi torna nel buco
-- e lascia CREATURE_MINUTES minuti di gioco in tutto, divisi in base ai colpi.
-- Si muove ancorata (con CFrame), senza fisica: così non spinge nessuno e non si incastra.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local Config = require(ReplicatedStorage.Shared.Config)
local Events = require(ReplicatedStorage.Shared.Events)
local PlayerData = require(script.Parent.PlayerData)
local Carry = require(script.Parent.Carry)
local Hole = require(script.Parent.Hole)

local Creature = {}

local notify: (Player?, string, ...any) -> () = function() end
local objects: Folder? = nil

local current: Model? = nil

function Creature.init(notifyFn: (Player?, string, ...any) -> (), objectsFolder: Folder)
	notify = notifyFn
	objects = objectsFolder
end

function Creature.isOut(): boolean
	return current ~= nil
end

local function part(props: { [string]: any }, parent: Instance): BasePart
	local p = Instance.new("Part")
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	for key, value in props do
		(p :: any)[key] = value
	end
	p.Parent = parent
	return p
end

-- Una palla scura e pelosa con due grandi occhi gialli e due cornetti: fa più ridere che paura.
-- Le parti sono posizionate intorno all'origine; "offsets" ricorda dove sta ognuna rispetto al corpo.
local BODY_HEIGHT = 4 -- metà altezza: il centro del corpo sta a questa quota sopra il terreno

local function build(): (Model, BasePart, { [BasePart]: CFrame })
	local model = Instance.new("Model")
	model.Name = "Creatura"
	local dark = Color3.fromRGB(45, 30, 60)
	local body = part({ Name = "Corpo", Shape = Enum.PartType.Ball, Size = Vector3.new(7, 7, 7), Color = dark, Material = Enum.Material.Fabric }, model)
	local offsets: { [BasePart]: CFrame } = {}
	local function add(props: { [string]: any }, offset: CFrame)
		local p = part(props, model)
		offsets[p] = offset
	end
	-- Pancia più chiara e alone di pelo che luccica.
	add({ Name = "Pancia", Shape = Enum.PartType.Ball, Size = Vector3.new(4.8, 4.8, 4.8), Color = Color3.fromRGB(110, 76, 150), Material = Enum.Material.Fabric }, CFrame.new(0, -1, -1.5))
	add({ Name = "Alone", Shape = Enum.PartType.Ball, Size = Vector3.new(7.8, 7.8, 7.8), Color = Color3.fromRGB(150, 90, 255), Material = Enum.Material.ForceField }, CFrame.new())
	-- Occhioni (guardano in avanti, cioè verso -Z): bianco, iride luminosa, pupilla, riflesso.
	for _, x in { -1.45, 1.45 } do
		add({ Name = "Occhio", Shape = Enum.PartType.Ball, Size = Vector3.new(2.5, 2.5, 2.5), Color = Color3.fromRGB(250, 248, 240) }, CFrame.new(x, 1.1, -2.55))
		add({ Name = "Iride", Shape = Enum.PartType.Ball, Size = Vector3.new(1.6, 1.6, 1.6), Color = Color3.fromRGB(255, 214, 72), Material = Enum.Material.Neon }, CFrame.new(x, 1.1, -3.25))
		add({ Name = "Pupilla", Shape = Enum.PartType.Ball, Size = Vector3.new(0.8, 0.8, 0.8), Color = Color3.fromRGB(16, 8, 24) }, CFrame.new(x, 1.1, -3.8))
		add({ Name = "Riflesso", Shape = Enum.PartType.Ball, Size = Vector3.new(0.3, 0.3, 0.3), Color = Color3.new(1, 1, 1), Material = Enum.Material.Neon }, CFrame.new(x + 0.25, 1.4, -4.05))
		-- Sopracciglio storto: più buffo che cattivo.
		add({ Name = "Ciglio", Size = Vector3.new(1.6, 0.35, 0.4), Color = Color3.fromRGB(25, 15, 35) }, CFrame.new(x, 2.55, -2.9) * CFrame.Angles(0, 0, math.rad(x * 9)))
	end
	-- Bocca larga e storta con due dentini.
	add({ Name = "Bocca", Size = Vector3.new(3, 0.55, 0.4), Color = Color3.fromRGB(20, 10, 25) }, CFrame.new(0, -1.2, -3.3) * CFrame.Angles(0, 0, math.rad(8)))
	for _, x in { -0.6, 0.6 } do
		add({ Name = "Dente", Size = Vector3.new(0.45, 0.5, 0.2), Color = Color3.new(1, 1, 1) }, CFrame.new(x, -1.55 + x * 0.12, -3.45) * CFrame.Angles(0, 0, math.rad(8)))
	end
	-- Cornetti lilla con punta luminosa.
	for _, x in { -1.8, 1.8 } do
		add({ Name = "Corno", Size = Vector3.new(0.8, 2, 0.8), Color = Color3.fromRGB(200, 170, 230) }, CFrame.new(x, 3.6, 0) * CFrame.Angles(0, 0, math.rad(-x * 10)))
		add({ Name = "Punta", Shape = Enum.PartType.Ball, Size = Vector3.new(0.7, 0.7, 0.7), Color = Color3.fromRGB(96, 230, 236), Material = Enum.Material.Neon }, CFrame.new(x * 1.1, 4.7, 0))
	end
	-- Braccini, piedini e codina.
	for _, x in { -3.6, 3.6 } do
		add({ Name = "Braccio", Shape = Enum.PartType.Ball, Size = Vector3.new(1.7, 1.7, 1.7), Color = dark, Material = Enum.Material.Fabric }, CFrame.new(x, -0.8, -0.6))
	end
	for _, x in { -1.6, 1.6 } do
		add({ Name = "Piede", Size = Vector3.new(1.6, 1, 2.2), Color = dark, Material = Enum.Material.Fabric }, CFrame.new(x, -3.6, -0.4))
	end
	add({ Name = "Coda", Shape = Enum.PartType.Ball, Size = Vector3.new(1.5, 1.5, 1.5), Color = Color3.fromRGB(150, 90, 255), Material = Enum.Material.Neon }, CFrame.new(0, -1.6, 3.6))
	-- Ombra di fumo viola ai piedi.
	local smoke = Instance.new("ParticleEmitter")
	smoke.Texture = "rbxasset://textures/particles/smoke_main.dds"
	smoke.Color = ColorSequence.new(Color3.fromRGB(92, 40, 170))
	smoke.Size = NumberSequence.new(2, 5)
	smoke.Transparency = NumberSequence.new(0.6, 1)
	smoke.Lifetime = NumberRange.new(0.8, 1.4)
	smoke.Rate = 12
	smoke.Speed = NumberRange.new(1, 3)
	smoke.SpreadAngle = Vector2.new(180, 20)
	smoke.LightEmission = 0.3
	smoke.Parent = body
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 220, 90)
	light.Range = 12
	light.Brightness = 1.5
	light.Parent = body
	local highlight = Instance.new("Highlight")
	highlight.FillTransparency = 1
	highlight.OutlineColor = Color3.fromRGB(180, 140, 255)
	highlight.Parent = model
	model.PrimaryPart = body
	return model, body, offsets
end

local function place(body: BasePart, offsets: { [BasePart]: CFrame }, cf: CFrame)
	body.CFrame = cf
	for p, offset in offsets do
		p.CFrame = cf * offset
	end
end

-- Tiene la creatura fuori dal buco (dove non c'è terreno) e dentro la mappa.
local holeEdge = Config.HOLE_SIZE / 2 + 5
local mapEdge = Config.MAP_SIZE / 2 - 5
local function keepOnGround(position: Vector3): Vector3
	local x, z = position.X, position.Z
	if math.abs(x) < holeEdge and math.abs(z) < holeEdge then
		-- Spinta verso il bordo più vicino.
		if math.abs(x) > math.abs(z) then
			x = math.sign(x) * holeEdge
		else
			z = (if z >= 0 then 1 else -1) * holeEdge
		end
	end
	return Vector3.new(math.clamp(x, -mapEdge, mapEdge), position.Y, math.clamp(z, -mapEdge, mapEdge))
end

local function rootOf(player: Player): BasePart?
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then
		return nil
	end
	return character:FindFirstChild("HumanoidRootPart") :: BasePart?
end

local function nearestPlayer(from: Vector3): (Player?, BasePart?)
	local best, bestRoot, bestDistance = nil, nil, math.huge
	for _, player in Players:GetPlayers() do
		local root = rootOf(player)
		-- Chi è sopra il buco (o ci sta cadendo) non si insegue.
		if root and root.Position.Y > -5 then
			local d = (root.Position - from).Magnitude
			if d < bestDistance then
				best, bestRoot, bestDistance = player, root, d
			end
		end
	end
	return best, bestRoot
end

local function playSound(id: string, parent: Instance)
	if id == "" then
		return
	end
	local sound = Instance.new("Sound")
	sound.SoundId = id
	sound.RollOffMaxDistance = 300
	sound.Parent = parent
	sound:Play()
	sound.Ended:Once(function()
		sound:Destroy()
	end)
end

-- Monete a chi l'ha colpita, divise per colpi: minuti di gioco del proprio veicolo, x bonus di strato e moltiplicatori.
local function reward(hits: { [Player]: number })
	local shares = Events.creatureShares(hits)
	for player, share in shares do
		if player.Parent then
			local coins = math.floor(Config.CREATURE_MINUTES * share * PlayerData.minuteValue(player) * Hole.layerBonus() * PlayerData.multiplier(player))
			PlayerData.addCoins(player, coins)
			notify(player, "creature_reward", coins)
		end
	end
end

-- Fa uscire la creatura. Una sola alla volta: se è già fuori non fa niente.
function Creature.spawn()
	if current or not objects then
		return
	end
	local model, body, offsets = build()
	current = model
	model.Parent = Workspace

	local hits: { [Player]: number } = {}
	local totalHits = 0
	local lastTouch: { [Player]: number } = {}

	-- 1. Salto fuori dal buco fino a un punto sul bordo.
	local angle = math.random() * 2 * math.pi
	local landing = keepOnGround(Vector3.new(math.cos(angle) * (holeEdge + 6), BODY_HEIGHT, math.sin(angle) * (holeEdge + 6)))
	local start = Vector3.new(0, -25, 0)
	local jumpTime = 1.2
	local t = 0
	place(body, offsets, CFrame.new(start))
	playSound(Config.SOUNDS.creature, body)
	while t < jumpTime do
		t += RunService.Heartbeat:Wait()
		local a = math.min(t / jumpTime, 1)
		local position = start:Lerp(landing, a) + Vector3.new(0, math.sin(a * math.pi) * 25, 0)
		place(body, offsets, CFrame.lookAt(position, Vector3.new(landing.X * 2, position.Y, landing.Z * 2)))
	end

	-- 2. Inseguimento: verso il giocatore più vicino; controlla colpi e tocchi a ogni frame.
	local position = landing
	local facing = Vector3.new(landing.X, 0, landing.Z).Unit
	local elapsed = 0
	local defeated = false
	local flash = 0
	while elapsed < Config.CREATURE_CHASE_TIME and not defeated do
		local dt = RunService.Heartbeat:Wait()
		elapsed += dt

		local target, root = nearestPlayer(position)
		if root then
			local flat = Vector3.new(root.Position.X - position.X, 0, root.Position.Z - position.Z)
			if flat.Magnitude > 0.5 then
				facing = flat.Unit
				local step = math.min(Config.CREATURE_SPEED * dt, flat.Magnitude)
				position = keepOnGround(position + facing * step)
			end
			-- Tocco: fa cadere l'oggetto che porta, poi lo lascia stare per un po'.
			if target and flat.Magnitude < Config.CREATURE_TOUCH_RANGE and Carry.isCarrying(target) then
				local now = os.clock()
				if not lastTouch[target] or now - lastTouch[target] > Config.CREATURE_TOUCH_COOLDOWN then
					lastTouch[target] = now
					local carried = target:GetAttribute("Carrying")
					Carry.drop(target)
					notify(target, "creature_drop", carried or "")
				end
			end
		end

		-- Colpi: oggetti lanciati che le volano addosso. Ogni oggetto conta una volta sola.
		for _, object in (objects :: Folder):GetChildren() do
			local primary = (object :: Model).PrimaryPart
			local thrower = object:GetAttribute("ThrownBy")
			-- Solo oggetti lanciati (non quelli lasciati cadere, per esempio quando la creatura ti tocca).
			if not primary or not thrower or not object:GetAttribute("Thrown") or object:GetAttribute("Carrier") or object:GetAttribute("HitCreature") then
				continue
			end
			if primary.AssemblyLinearVelocity.Magnitude < Config.CREATURE_HIT_SPEED then
				continue
			end
			local size = (object :: Model):GetExtentsSize()
			local reach = Config.CREATURE_HIT_RANGE + math.max(size.X, size.Y, size.Z) / 2
			if (primary.Position - body.Position).Magnitude < reach then
				object:SetAttribute("HitCreature", true)
				local player = Players:GetPlayerByUserId(thrower)
				if player then
					hits[player] = (hits[player] or 0) + 1
					totalHits += 1
					flash = 0.25
					playSound(Config.SOUNDS.creatureHit, body)
					notify(nil, "creature_hit", totalHits, Config.CREATURE_HITS)
					if totalHits >= Config.CREATURE_HITS then
						defeated = true
					end
				end
			end
		end

		-- Saltella mentre cammina; quando è colpita diventa bianca per un attimo.
		flash = math.max(0, flash - dt)
		body.Color = if flash > 0 then Color3.new(1, 1, 1) else Color3.fromRGB(45, 30, 60)
		local bob = math.abs(math.sin(elapsed * 8)) * 1.2
		place(body, offsets, CFrame.lookAt(position + Vector3.new(0, bob, 0), position + Vector3.new(0, bob, 0) + facing))
	end

	if defeated then
		notify(nil, "creature_defeated")
		reward(hits)
	else
		notify(nil, "creature_gone")
	end

	-- 3. Torna nel buco: salto dal punto dove si trova fino al centro, poi giù.
	local from = position
	local target = Vector3.new(0, -30, 0)
	t = 0
	local backTime = 1.2
	while t < backTime do
		t += RunService.Heartbeat:Wait()
		local a = math.min(t / backTime, 1)
		local p = from:Lerp(target, a) + Vector3.new(0, math.sin(a * math.pi) * 20, 0)
		place(body, offsets, CFrame.lookAt(p, p + Vector3.new(-from.X, 0, -from.Z).Unit))
	end
	model:Destroy()
	current = nil
end

return Creature
