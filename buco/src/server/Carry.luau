-- Prendere, caricare e buttare gli oggetti, come nella realtà:
--   Mani: solo i sassi. Il sasso sale piano fino alle mani (le braccia lo reggono davvero, IK) e con F lo lanci.
--   Carriola: E carica sassi e barili nella vasca (fino a Config.CAPACITY), F la ribalta in avanti.
--   Pickup e Camion: seduto al posto di guida, E carica l'oggetto nel cassone. Puoi anche lanciarci dentro
--     un sasso a mano: se resta nel cassone, è caricato. F scarica: la sponda si abbassa o il cassone
--     si ribalta e il carico scivola fuori dietro. Fai retromarcia fino al buco!
--   Gru: seduto in cabina, E cala il gancio sull'oggetto sotto la punta del braccio e lo solleva con la fune;
--     F lo sgancia (cade dove si trova: portalo sopra il buco).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local PhysicsService = game:GetService("PhysicsService")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local Config = require(ReplicatedStorage.Shared.Config)
local Progress = require(ReplicatedStorage.Shared.Progress)
local PlayerData = require(script.Parent.PlayerData)
local Vehicles = require(script.Parent.Vehicles)

local Carry = {}

local notify: (Player?, string, ...any) -> () = function() end
local objectsFolder: Folder? = nil

-- Gruppi di collisione: l'oggetto appena lanciato, lasciato o scaricato non urta chi l'aveva
-- né il veicolo da cui esce (niente oggetti che rimbalzano in testa o restano incastrati nel cassone).
local GROUP_PLAYERS = "BucoPersonaggi"
local GROUP_FLYING = "BucoInVolo"
local FLYING_TIME = 0.9
for _, name in { GROUP_PLAYERS, GROUP_FLYING } do
	if not PhysicsService:IsCollisionGroupRegistered(name) then
		PhysicsService:RegisterCollisionGroup(name)
	end
end
PhysicsService:CollisionGroupSetCollidable(GROUP_PLAYERS, GROUP_FLYING, false)
PhysicsService:CollisionGroupSetCollidable(Vehicles.GROUP_VEHICLES, GROUP_FLYING, false)
Carry.GROUP_PLAYERS = GROUP_PLAYERS

-- In mano ----------------------------------------------------------------------------------
type Hold = { lifting: boolean, pendingThrow: boolean }
local carrying: { [Player]: Model } = {}
local holds: { [Player]: Hold } = {}
local welds: { [Player]: WeldConstraint } = {}
local LIFT_TIME = 0.4

-- Al gancio della Gru ------------------------------------------------------------------------
type Hook = { model: Model, weld: WeldConstraint?, physics: { [BasePart]: PhysicalProperties? }, crane: Model }
local hooked: { [Player]: Hook } = {}

-- Nei cassoni (Carriola, Pickup, Camion): per ogni veicolo la lista del carico e i metri usati.
type Load = { items: { Model }, meters: number }
local loads: { [Model]: Load } = {}

-- Tempi per i test (Config.DEBUG_TIMING).
local pickedAt: { [Player]: number } = {}
local lastThrowAt: { [Player]: number } = {}
local lastThrowTier: { [Player]: number } = {}
local outbound: { [Player]: number? } = {}

function Carry.init(notifyFn: (Player?, string, ...any) -> (), folder: Folder)
	notify = notifyFn
	objectsFolder = folder
end

local function getRoot(player: Player): BasePart?
	local character = player.Character
	return character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
end

local function forParts(model: Model, fn: (BasePart) -> ())
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			fn(d)
		end
	end
end

local function setPrompt(model: Model, enabled: boolean)
	local prompt = model:FindFirstChildWhichIsA("ProximityPrompt", true)
	if prompt then
		prompt.Enabled = enabled
	end
end

local function tierOf(model: Model): (number, any)
	local index = model:GetAttribute("Tier") or 0
	return index, Config.TIERS[index]
end

-- Sposta il modello in modo che il centro del suo ingombro finisca in "target".
local function placeCenter(model: Model, target: CFrame)
	local primary = model.PrimaryPart :: BasePart
	local boxCFrame = model:GetBoundingBox()
	local relative = primary.CFrame:ToObjectSpace(boxCFrame)
	model:PivotTo(target * relative:Inverse())
end

-- Scia dietro l'oggetto lanciato; sparisce da sola dopo il volo.
local function addTrail(model: Model, primary: BasePart)
	local _, size = model:GetBoundingBox()
	local half = math.clamp(math.max(size.X, size.Z) * 0.3, 0.6, 8)
	local a0 = Instance.new("Attachment")
	a0.Position = primary.CFrame:VectorToObjectSpace(Vector3.new(0, half, 0))
	a0.Parent = primary
	local a1 = Instance.new("Attachment")
	a1.Position = primary.CFrame:VectorToObjectSpace(Vector3.new(0, -half, 0))
	a1.Parent = primary
	local trail = Instance.new("Trail")
	trail.Attachment0 = a0
	trail.Attachment1 = a1
	trail.Lifetime = 0.3
	trail.Color = ColorSequence.new(Color3.fromRGB(230, 230, 230))
	trail.Transparency = NumberSequence.new(0.6, 1)
	trail.FaceCamera = true
	trail.Parent = primary
	task.delay(2, function()
		trail:Destroy()
		a0:Destroy()
		a1:Destroy()
	end)
end

-- Libera un oggetto nel mondo con una spinta: non urta chi lo lancia né il veicolo per un attimo.
local function launch(model: Model, player: Player?, velocity: Vector3, spin: Vector3, thrown: boolean)
	local primary = model.PrimaryPart
	if not model.Parent or not primary then
		return
	end
	model:SetAttribute("Carrier", nil)
	model:SetAttribute("ThrownBy", if player then player.UserId else nil)
	model:SetAttribute("Thrown", thrown)
	model:SetAttribute("HitCreature", nil)
	-- Ancorarlo un istante lo stacca da chi lo simulava: il server lo prende e la spinta non va persa.
	forParts(model, function(p)
		p.Anchored = true
	end)
	forParts(model, function(p)
		p.Massless = false
		p.CanCollide = true
		p.CollisionGroup = GROUP_FLYING
		p.Anchored = false
	end)
	setPrompt(model, true)
	pcall(function()
		primary:SetNetworkOwner(nil)
	end)
	primary.AssemblyLinearVelocity = velocity
	primary.AssemblyAngularVelocity = spin
	task.spawn(function()
		RunService.Heartbeat:Wait()
		if model.Parent and not model:GetAttribute("Carrier") and primary.AssemblyLinearVelocity.Magnitude < velocity.Magnitude * 0.5 then
			primary.AssemblyLinearVelocity = velocity
			primary.AssemblyAngularVelocity = spin
		end
	end)
	task.delay(FLYING_TIME + 0.4, function()
		if model.Parent and not model:GetAttribute("Carrier") then
			forParts(model, function(p)
				p.CollisionGroup = "Default"
			end)
		end
	end)
end

-- Mani ---------------------------------------------------------------------------------------

function Carry.isCarrying(player: Player): boolean
	return carrying[player] ~= nil or hooked[player] ~= nil
end

-- Davanti al petto, all'altezza delle mani.
local function handTarget(root: BasePart, size: Vector3): CFrame
	return root.CFrame * CFrame.new(0, 0.15, -(0.75 + size.Z / 2))
end

local function release(player: Player, throwIt: boolean) end -- definita sotto

local function pickupHands(player: Player, model: Model, tier: any)
	local character = player.Character
	local root = getRoot(player)
	local primary = model.PrimaryPart
	if not character or not root or not primary then
		return
	end
	local _, size = model:GetBoundingBox()

	forParts(model, function(p)
		p.Anchored = true
		p.Massless = true
		p.CanCollide = false
	end)
	setPrompt(model, false)
	model:SetAttribute("Carrier", player.UserId)
	model:SetAttribute("Thrown", nil)
	carrying[player] = model
	player:SetAttribute("Carrying", tier.id)
	player:SetAttribute("ModoCarico", "mani")

	-- Punti delle mani ai lati dell'oggetto (rispetto a chi lo porta) e il riferimento per le braccia (IK).
	local function setGrips()
		local center = model:GetBoundingBox().Position
		for _, a in primary:GetChildren() do
			if a:IsA("Attachment") and (a.Name == "PresaSx" or a.Name == "PresaDx") then
				local side = if a.Name == "PresaSx" then -1 else 1
				local world = center + root.CFrame.RightVector * side * (size.X / 2 * 0.95) + root.CFrame.UpVector * (-size.Y * 0.1)
				a.WorldCFrame = CFrame.lookAlong(world, root.CFrame.LookVector)
			end
		end
	end
	local link = Instance.new("ObjectValue")
	link.Name = "BucoPresa"
	link.Value = primary
	link.Parent = character
	character:SetAttribute("BucoInMano", true)

	local hold: Hold = { lifting = true, pendingThrow = false }
	holds[player] = hold
	if Config.DEBUG_TIMING then
		pickedAt[player] = os.clock()
		outbound[player] = if lastThrowAt[player] then os.clock() - lastThrowAt[player] else nil
	end

	-- La salita: da terra alle mani, con una curva morbida (ti chini e lo sollevi).
	local start = model:GetBoundingBox()
	local t0 = os.clock()
	while true do
		if carrying[player] ~= model or holds[player] ~= hold or not model.Parent then
			return
		end
		local now = getRoot(player)
		if not now then
			release(player, false)
			return
		end
		local t = math.clamp((os.clock() - t0) / LIFT_TIME, 0, 1)
		local eased = 1 - (1 - t) ^ 3
		local goal = handTarget(now, size)
		local current = start:Lerp(goal, eased) + Vector3.new(0, math.sin(t * math.pi) * 0.6, 0)
		placeCenter(model, current)
		setGrips()
		if t >= 1 then
			break
		end
		RunService.Heartbeat:Wait()
	end

	local weld = Instance.new("WeldConstraint")
	weld.Part0 = root
	weld.Part1 = primary
	weld.Parent = primary
	welds[player] = weld
	forParts(model, function(p)
		p.Anchored = false
	end)
	hold.lifting = false
	if hold.pendingThrow then
		release(player, true)
	end
end

release = function(player: Player, throwIt: boolean)
	local model = carrying[player]
	if not model then
		return
	end
	local hold = holds[player]
	if hold and hold.lifting and throwIt then
		hold.pendingThrow = true
		return
	end
	carrying[player] = nil
	holds[player] = nil
	local weld = welds[player]
	welds[player] = nil
	if weld then
		weld:Destroy()
	end
	player:SetAttribute("Carrying", nil)
	player:SetAttribute("ModoCarico", nil)
	local character = player.Character
	if character then
		character:SetAttribute("BucoInMano", nil)
		local link = character:FindFirstChild("BucoPresa")
		if link then
			link:Destroy()
		end
	end

	if Config.DEBUG_TIMING and throwIt and pickedAt[player] then
		local now = os.clock()
		local tierIndex = model:GetAttribute("Tier") or 0
		local back = now - pickedAt[player]
		local out = outbound[player]
		local name = Config.TIERS[tierIndex] and Config.TIERS[tierIndex].id or "?"
		if out and lastThrowTier[player] == tierIndex then
			print(string.format("[TEMPI] %s | andata %.1f s | ritorno %.1f s | giro completo %.1f s", name, out, back, out + back))
		else
			print(string.format("[TEMPI] %s | ritorno %.1f s | (giro non valido: è il primo di questo tipo)", name, back))
		end
		lastThrowAt[player] = now
		lastThrowTier[player] = tierIndex
	end

	local root = getRoot(player)
	local velocity = Vector3.zero
	local spin = Vector3.zero
	if root and throwIt then
		local data = PlayerData.get(player)
		local scale = Progress.throwScale(if data then data.force else 0)
		local carried = Vector3.new(root.AssemblyLinearVelocity.X, 0, root.AssemblyLinearVelocity.Z) * 0.5
		velocity = (root.CFrame.LookVector * Config.THROW_FORWARD + Vector3.new(0, Config.THROW_UP, 0)) * scale + carried
		spin = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 6
		local primary = model.PrimaryPart
		if primary then
			addTrail(model, primary)
		end
		if character then
			character:SetAttribute("BucoLancio", Workspace:GetServerTimeNow())
		end
	end
	launch(model, player, velocity, spin, throwIt)
end

-- Cassoni ----------------------------------------------------------------------------------------

local function cargoPoint(vehicle: Model): Attachment?
	for _, d in vehicle:GetDescendants() do
		if d:IsA("Attachment") and d.Name == "Carico" then
			return d
		end
	end
	return nil
end

local function capacityOf(vehicle: Model): number
	local level = vehicle:GetAttribute("Livello") or 0
	local id = Config.VEHICLES[level] and Config.VEHICLES[level].id
	return id and Config.CAPACITY[id] or 0
end

local function loadOf(vehicle: Model): Load
	local load = loads[vehicle]
	if not load then
		load = { items = {}, meters = 0 }
		loads[vehicle] = load
		vehicle.Destroying:Once(function()
			loads[vehicle] = nil
		end)
	end
	return load
end

-- Il veicolo che il giocatore sta usando per caricare: quello su cui è seduto, oppure la Carriola.
local function loader(player: Player): Model?
	local driving = Vehicles.driving(player)
	if driving then
		return driving
	end
	if Vehicles.level(player) == 2 and player.Character then
		return player.Character:FindFirstChild("BucoVeicolo") :: Model?
	end
	return nil
end

local function refreshLoadAttributes(player: Player)
	local vehicle = loader(player) or Vehicles.model(player)
	local load = vehicle and loads[vehicle]
	local meters = if load then load.meters else 0
	player:SetAttribute("Carico", meters)
	player:SetAttribute("CaricoMax", if vehicle then capacityOf(vehicle) else 0)
end

-- Dove mettere il prossimo oggetto: in fila dal davanti del cassone, poi a fianco, poi sopra.
local function slotFor(point: Attachment, load: Load, size: Vector3): CFrame
	local area = point:GetAttribute("Area") or Vector3.new(4, 3, 4)
	local z = -area.Z / 2
	local x = -area.X / 2
	local y = 0
	local rowWidth = 0
	local layerHeight = 0
	for _, item in load.items do
		local _, s = item:GetBoundingBox()
		if z + s.Z > area.Z / 2 + 0.01 and z > -area.Z / 2 then
			z = -area.Z / 2
			x += rowWidth
			rowWidth = 0
		end
		if x + s.X > area.X / 2 + 0.01 and x > -area.X / 2 then
			x = -area.X / 2
			z = -area.Z / 2
			y += layerHeight
			layerHeight = 0
		end
		z += s.Z
		rowWidth = math.max(rowWidth, s.X)
		layerHeight = math.max(layerHeight, s.Y)
	end
	if z + size.Z > area.Z / 2 + 0.01 and z > -area.Z / 2 then
		z = -area.Z / 2
		x += rowWidth
	end
	if x + size.X > area.X / 2 + 0.01 and x > -area.X / 2 then
		x = -area.X / 2
		z = -area.Z / 2
		y += layerHeight
	end
	-- Un oggetto solo, più grande del cassone (il container sul Camion): al centro.
	local cx = if #load.items == 0 and size.X >= area.X then 0 else x + size.X / 2
	local cz = if #load.items == 0 and size.Z >= area.Z then 0 else z + size.Z / 2
	return point.WorldCFrame * CFrame.new(cx, y + size.Y / 2 + 0.05, cz)
end

-- Mette l'oggetto nel cassone. animate = sale con una curva (caricato con E), altrimenti resta dov'è
-- (ci è caduto dentro da solo).
local function loadInto(player: Player?, vehicle: Model, model: Model, animate: boolean): boolean
	local point = cargoPoint(vehicle)
	local primary = model.PrimaryPart
	if not point or not primary or not model.Parent then
		return false
	end
	local index, tier = tierOf(model)
	local level = vehicle:GetAttribute("Livello") or 0
	if not tier or tier.vehicle > level then
		if player then
			notify(player, "need_vehicle", Config.VEHICLES[tier and tier.vehicle or 1].id)
		end
		return false
	end
	local load = loadOf(vehicle)
	if load.meters + tier.meters > capacityOf(vehicle) then
		if player then
			notify(player, "load_full")
		end
		return false
	end
	local _, size = model:GetBoundingBox()
	local target = slotFor(point, load, size)
	table.insert(load.items, model)
	load.meters += tier.meters
	model:SetAttribute("Carrier", if player then player.UserId else (vehicle:GetAttribute("Proprietario") or 0))
	model:SetAttribute("NelCassone", true)
	model:SetAttribute("Thrown", nil)
	setPrompt(model, false)
	forParts(model, function(p)
		p.Anchored = true
		p.Massless = true
		p.CanCollide = false
	end)

	if animate then
		local start = model:GetBoundingBox()
		local t0 = os.clock()
		local duration = 0.45 + index * 0.12
		while model.Parent and vehicle.Parent do
			local t = math.clamp((os.clock() - t0) / duration, 0, 1)
			local eased = 1 - (1 - t) ^ 3
			local goal = slotFor(point, { items = table.move(load.items, 1, #load.items - 1, 1, {}), meters = 0 }, size)
			local arc = math.sin(t * math.pi) * math.max(2, size.Y)
			placeCenter(model, start:Lerp(goal, eased) + Vector3.new(0, arc, 0))
			if t >= 1 then
				break
			end
			RunService.Heartbeat:Wait()
		end
	else
		placeCenter(model, target)
	end
	if not model.Parent or not vehicle.Parent then
		return false
	end
	local weld = Instance.new("WeldConstraint")
	weld.Name = "SaldaturaCarico"
	weld.Part0 = point.Parent :: BasePart
	weld.Part1 = primary
	weld.Parent = primary
	forParts(model, function(p)
		p.Anchored = false
	end)
	if player then
		refreshLoadAttributes(player)
		notify(player, "loaded", tier.id, load.meters, capacityOf(vehicle))
	end
	return true
end

-- Svuota il cassone: con il Pickup e il Camion il carico esce dietro, con la Carriola davanti.
local function unload(player: Player, vehicle: Model, dumped: boolean)
	local load = loads[vehicle]
	if not load or #load.items == 0 then
		return
	end
	local items = load.items
	loads[vehicle] = nil
	local carriola = vehicle.Name == "BucoVeicolo"
	if dumped and not carriola then
		Vehicles.tip(vehicle)
	end
	local base = vehicle.PrimaryPart or (cargoPoint(vehicle) and (cargoPoint(vehicle) :: Attachment).Parent) :: BasePart?
	task.spawn(function()
		if dumped and not carriola then
			task.wait(0.55) -- il cassone comincia ad alzarsi, poi il carico scivola
		end
		-- Prima quello più vicino all'uscita.
		local frame = if base then base.CFrame else CFrame.new()
		table.sort(items, function(a, b)
			local pa, pb = a:GetPivot().Position, b:GetPivot().Position
			local da, db = frame:PointToObjectSpace(pa).Z, frame:PointToObjectSpace(pb).Z
			return if carriola then da < db else da > db
		end)
		for i, model in items do
			if not model.Parent then
				continue
			end
			model:SetAttribute("NelCassone", nil)
			local weld = model.PrimaryPart and model.PrimaryPart:FindFirstChild("SaldaturaCarico")
			if weld then
				weld:Destroy()
			end
			local carried = if base then base.AssemblyLinearVelocity else Vector3.zero
			local velocity = Vector3.zero
			if dumped then
				local root = getRoot(player)
				if carriola and root then
					velocity = root.CFrame.LookVector * 16 + Vector3.new(0, 12, 0)
				else
					velocity = -frame.LookVector * 34 + Vector3.new(0, 16, 0)
				end
			end
			launch(model, player, velocity + carried, Vector3.new(math.random() - 0.5, 0, math.random() - 0.5) * 2, false)
			if dumped and i < #items then
				task.wait(0.12)
			end
		end
	end)
	refreshLoadAttributes(player)
	if dumped then
		player:SetAttribute("Carico", 0)
	end
end

-- Gru ------------------------------------------------------------------------------------------

local function ropeOf(crane: Model): (RopeConstraint?, BasePart?, Attachment?)
	local rope = crane:FindFirstChild("Fune", true)
	local hook = crane:FindFirstChild("Gancio")
	local tip = rope and rope:IsA("RopeConstraint") and rope.Attachment0
	if rope and rope:IsA("RopeConstraint") and hook and hook:IsA("BasePart") then
		return rope, hook, tip
	end
	return nil, nil, nil
end

local function craneRelease(player: Player)
	local h = hooked[player]
	if not h then
		return
	end
	hooked[player] = nil
	if h.weld then
		h.weld:Destroy()
	end
	for part, props in h.physics do
		if part.Parent then
			part.CustomPhysicalProperties = props
		end
	end
	player:SetAttribute("Carrying", nil)
	player:SetAttribute("ModoCarico", nil)
	local primary = h.model.PrimaryPart
	launch(h.model, player, if primary then primary.AssemblyLinearVelocity else Vector3.zero, Vector3.zero, false)
	local rope, _, tip = ropeOf(h.crane)
	if rope and tip then
		rope.WinchTarget = 18
	end
end

local function craneGrab(player: Player, crane: Model, wanted: Model?)
	if hooked[player] then
		return
	end
	local rope, hook, tip = ropeOf(crane)
	if not rope or not hook or not tip or not objectsFolder then
		return
	end
	-- L'oggetto sotto la punta del braccio (quello indicato, o il più vicino).
	local hookFlat = Vector3.new(tip.WorldPosition.X, 0, tip.WorldPosition.Z)
	local best: Model? = nil
	local bestDistance = math.huge
	for _, child in objectsFolder:GetChildren() do
		local model = child :: Model
		if model:GetAttribute("Carrier") or not model.PrimaryPart then
			continue
		end
		if wanted and model ~= wanted then
			continue
		end
		local boxCFrame, size = model:GetBoundingBox()
		local d = (Vector3.new(boxCFrame.Position.X, 0, boxCFrame.Position.Z) - hookFlat).Magnitude
		if d <= math.max(size.X, size.Z) / 2 + 5 and d < bestDistance then
			best, bestDistance = model, d
		end
	end
	if not best then
		notify(player, "crane_far")
		return
	end
	local model = best :: Model
	local primary = model.PrimaryPart :: BasePart
	local _, tier = tierOf(model)
	if not tier then
		return
	end
	local h: Hook = { model = model, weld = nil, physics = {}, crane = crane }
	hooked[player] = h
	model:SetAttribute("Carrier", player.UserId)
	setPrompt(model, false)
	player:SetAttribute("Carrying", tier.id)
	player:SetAttribute("ModoCarico", "gancio")

	-- Il gancio scende fino alla cima dell'oggetto.
	local boxCFrame, size = model:GetBoundingBox()
	local top = boxCFrame.Position.Y + size.Y / 2
	rope.WinchTarget = math.max(2, tip.WorldPosition.Y - (top + 2.6))
	local t0 = os.clock()
	while os.clock() - t0 < 4 do
		if hooked[player] ~= h or not model.Parent or not crane.Parent then
			return
		end
		local presa = hook:FindFirstChild("Presa") :: Attachment?
		if presa and math.abs(presa.WorldPosition.Y - top) < 1 then
			break
		end
		task.wait(0.05)
	end
	if hooked[player] ~= h or not model.Parent then
		return
	end
	-- Agganciato: l'oggetto diventa leggero (la gru lo regge) e lo simula il client di chi guida.
	forParts(model, function(p)
		h.physics[p] = p.CustomPhysicalProperties
		p.CustomPhysicalProperties = PhysicalProperties.new(0.01, 0.4, 0, 1, 1)
		p.Anchored = false
		p.Massless = false
		p.CanCollide = true
	end)
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = hook
	weld.Part1 = primary
	weld.Parent = hook
	h.weld = weld
	pcall(function()
		primary:SetNetworkOwner(player)
		hook:SetNetworkOwner(player)
	end)
	-- Lo solleva: la base dell'oggetto a 3 stud da terra.
	rope.WinchTarget = math.max(2, tip.WorldPosition.Y - (boxCFrame.Position.Y - size.Y / 2 + 3 + size.Y + 2.6))
	notify(player, "hooked", tier.id)
end

-- Comandi ----------------------------------------------------------------------------------------

-- E su un oggetto (ProximityPrompt).
function Carry.pickup(player: Player, model: Model)
	if not model.Parent or model:GetAttribute("Carrier") then
		return
	end
	local _, tier = tierOf(model)
	local data = PlayerData.get(player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not tier or not data or not humanoid or humanoid.Health <= 0 then
		return
	end
	if data.vehicle < tier.vehicle then
		notify(player, "need_vehicle", Config.VEHICLES[tier.vehicle].id)
		return
	end
	local driving = Vehicles.driving(player)
	if driving and driving:GetAttribute("Guida") == "GruGigante" then
		craneGrab(player, driving, model)
		return
	end
	local vehicle = loader(player)
	if vehicle then
		loadInto(player, vehicle, model, true)
		return
	end
	if Vehicles.driving(player) == nil and humanoid.SeatPart then
		return
	end
	-- A mani nude: solo quello che si porta in braccio.
	if tier.vehicle > 1 then
		notify(player, "use_vehicle", Config.VEHICLES[tier.vehicle].id, tier.vehicle)
		return
	end
	if carrying[player] then
		notify(player, "already_carrying")
		return
	end
	pickupHands(player, model, tier)
end

-- E dalla cabina della Gru (senza puntare un oggetto).
function Carry.action(player: Player)
	local driving = Vehicles.driving(player)
	if driving and driving:GetAttribute("Guida") == "GruGigante" then
		if hooked[player] then
			craneRelease(player)
		else
			craneGrab(player, driving, nil)
		end
	end
end

-- F: lancia, scarica o sgancia, in base a cosa stai usando.
function Carry.throw(player: Player)
	if carrying[player] then
		release(player, true)
		return
	end
	if hooked[player] then
		craneRelease(player)
		return
	end
	local vehicle = loader(player)
	if vehicle then
		unload(player, vehicle, true)
	end
end

-- Sali al posto di guida con un sasso in mano: lo appoggi nel cassone (o a terra, se non c'è posto).
function Carry.onSit(player: Player, vehicle: Model)
	local model = carrying[player]
	if not model then
		return
	end
	release(player, false)
	task.defer(function()
		if model.Parent and not model:GetAttribute("Carrier") then
			loadInto(player, vehicle, model, true)
		end
	end)
end

-- Lascia cadere quello che hai in mano (la creatura, la morte, l'uscita dal gioco).
function Carry.drop(player: Player)
	release(player, false)
	craneRelease(player)
end

-- Cambio di veicolo: cade tutto, anche il carico nei cassoni.
function Carry.dropAll(player: Player)
	Carry.drop(player)
	local carriola = player.Character and player.Character:FindFirstChild("BucoVeicolo") :: Model?
	for _, vehicle in { Vehicles.model(player), carriola } do
		if vehicle and loads[vehicle] then
			unload(player, vehicle, false)
		end
	end
	player:SetAttribute("Carico", 0)
end

-- Personaggi nel loro gruppo di collisione (vedi GROUP_FLYING).
function Carry.watchCharacter(character: Model)
	local function tag(d: Instance)
		if d:IsA("BasePart") then
			d.CollisionGroup = GROUP_PLAYERS
		end
	end
	for _, d in character:GetDescendants() do
		tag(d)
	end
	character.DescendantAdded:Connect(tag)
end

-- Un sasso lanciato a mano che si ferma dentro un cassone viene caricato. Si aggiornano anche
-- i numeri del carico per l'interfaccia quando sali o scendi da un veicolo.
task.spawn(function()
	while true do
		task.wait(0.25)
		local folder = objectsFolder
		if not folder then
			continue
		end
		local beds: { { vehicle: Model, point: Attachment } } = {}
		for _, vehicle in Vehicles.folder:GetChildren() do
			local point = vehicle:IsA("Model") and cargoPoint(vehicle)
			if point then
				table.insert(beds, { vehicle = vehicle :: Model, point = point })
			end
		end
		for _, player in Players:GetPlayers() do
			local carriola = player.Character and player.Character:FindFirstChild("BucoVeicolo")
			local point = carriola and cargoPoint(carriola :: Model)
			if point then
				table.insert(beds, { vehicle = carriola :: Model, point = point })
			end
			refreshLoadAttributes(player)
		end
		if #beds == 0 then
			continue
		end
		for _, child in folder:GetChildren() do
			local model = child :: Model
			local primary = model.PrimaryPart
			if not primary or model:GetAttribute("Carrier") or primary.Anchored then
				continue
			end
			if primary.AssemblyLinearVelocity.Magnitude > 8 then
				continue
			end
			for _, bed in beds do
				local area = bed.point:GetAttribute("Area") or Vector3.new(4, 3, 4)
				local loc = bed.point.WorldCFrame:PointToObjectSpace(primary.Position)
				if math.abs(loc.X) < area.X / 2 + 0.3 and math.abs(loc.Z) < area.Z / 2 + 0.3 and loc.Y > -0.5 and loc.Y < area.Y then
					local owner = Players:GetPlayerByUserId(bed.vehicle:GetAttribute("Proprietario") or 0)
						or Players:GetPlayerFromCharacter(bed.vehicle.Parent)
					local _, tier = tierOf(model)
					local load = loadOf(bed.vehicle)
					if tier and load.meters + tier.meters <= capacityOf(bed.vehicle) and tier.vehicle <= (bed.vehicle:GetAttribute("Livello") or 0) then
						task.spawn(loadInto, owner, bed.vehicle, model, false)
					end
					break
				end
			end
		end
	end
end)

return Carry
