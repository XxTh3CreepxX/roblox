-- Veicoli del giocatore.
--   Mani: niente veicolo.
--   Carriola: la spingi a piedi (è saldata al personaggio, senza peso, mani sulle manopole).
--   Pickup, Camion, Gru: veicoli veri con la fisica. Compaiono accanto a te quando li scegli (tasti 1-5
--   o barra in basso), ci sali con E vicino al posto di guida, scendi saltando (Spazio).
--   Li guida il client di chi è seduto (VehiclePhysics); da parcheggiati li tiene fermi il server.
-- Il carico (cassone, gancio) lo gestisce Carry.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")
local PhysicsService = game:GetService("PhysicsService")
local Config = require(ReplicatedStorage.Shared.Config)
local VehiclePhysics = require(ReplicatedStorage.Shared.VehiclePhysics)
local VehicleModels = require(script.Parent.VehicleModels)
local PlayerData = require(script.Parent.PlayerData)

local Vehicles = {}

local CARRIOLA_NAME = "BucoVeicolo"

-- Gruppi di collisione: i fermaruote intorno al buco bloccano solo i veicoli.
Vehicles.GROUP_VEHICLES = "BucoVeicoli"
Vehicles.GROUP_STOPS = "BucoFermaruote"
for _, name in { Vehicles.GROUP_VEHICLES, Vehicles.GROUP_STOPS } do
	if not PhysicsService:IsCollisionGroupRegistered(name) then
		PhysicsService:RegisterCollisionGroup(name)
	end
end
for _, other in { "Default", "BucoPersonaggi", "BucoInVolo" } do
	if not PhysicsService:IsCollisionGroupRegistered(other) then
		PhysicsService:RegisterCollisionGroup(other)
	end
	PhysicsService:CollisionGroupSetCollidable(Vehicles.GROUP_STOPS, other, false)
end

local folder = Instance.new("Folder")
folder.Name = "BucoVeicoli"
folder.Parent = Workspace
Vehicles.folder = folder

type Active = { level: number, model: Model? }
local active: { [Player]: Active } = {}
local upsideDown: { [Model]: number } = {} -- da quanti secondi il veicolo è ribaltato
local still: { [Model]: number } = {} -- da quanti secondi il veicolo parcheggiato è fermo

-- Chiamata da Main: fa cadere il carico quando si cambia veicolo (Carry dipende da noi, non il contrario).
Vehicles.onChange = function(_player: Player) end
-- Chiamata da Main quando sali al posto di guida (quello che hai in mano finisce nel cassone).
Vehicles.onSit = function(_player: Player, _model: Model) end

local function rootOf(player: Player): BasePart?
	local character = player.Character
	return character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
end

local function humanoidOf(player: Player): Humanoid?
	local character = player.Character
	return character and character:FindFirstChildOfClass("Humanoid")
end

function Vehicles.level(player: Player): number
	local a = active[player]
	return if a then a.level else 1
end

function Vehicles.model(player: Player): Model?
	local a = active[player]
	return a and a.model
end

-- Il veicolo su cui il giocatore è seduto al posto di guida (solo il suo).
function Vehicles.driving(player: Player): Model?
	local humanoid = humanoidOf(player)
	local seat = humanoid and humanoid.SeatPart
	if seat and seat:IsA("VehicleSeat") and seat.Name == "PostoGuida" then
		local model = seat.Parent :: Model?
		if model and model:GetAttribute("Proprietario") == player.UserId then
			return model
		end
	end
	return nil
end

-- Altezza del terreno sotto un punto (ignora personaggi, oggetti e veicoli).
local function groundAt(position: Vector3): number
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { Workspace.Terrain, Workspace:FindFirstChild("Mappa") :: Instance }
	local hit = Workspace:Raycast(Vector3.new(position.X, 80, position.Z), Vector3.new(0, -200, 0), params)
	return if hit then hit.Position.Y else 0
end

-- Un posto libero accanto al giocatore, fuori dal buco, dove far comparire il veicolo.
local function freeSpot(root: BasePart, size: Vector3): CFrame
	local facing = CFrame.lookAlong(Vector3.zero, Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z).Unit)
	local half = Config.HOLE_SIZE / 2 + 12 + size.Z / 2
	local candidates = {
		root.CFrame.RightVector * (size.X / 2 + 5),
		-root.CFrame.RightVector * (size.X / 2 + 5),
		-root.CFrame.LookVector * (size.Z / 2 + 5),
		root.CFrame.LookVector * (size.Z / 2 + 5),
	}
	local overlap = OverlapParams.new()
	overlap.FilterType = Enum.RaycastFilterType.Exclude
	local ignore: { Instance } = { Workspace.Terrain }
	for _, p in Players:GetPlayers() do
		if p.Character then
			table.insert(ignore, p.Character)
		end
	end
	overlap.FilterDescendantsInstances = ignore
	local fallback: CFrame? = nil
	for _, offset in candidates do
		local p = root.Position + Vector3.new(offset.X, 0, offset.Z)
		-- Mai dentro o sul bordo del buco: lo spostiamo verso l'esterno.
		if math.abs(p.X) < half and math.abs(p.Z) < half then
			local out = Vector3.new(p.X, 0, p.Z)
			out = if out.Magnitude > 0.1 then out.Unit else Vector3.new(0, 0, 1)
			p = out * (half * 1.5)
		end
		local cf = CFrame.new(p.X, groundAt(p) + 0.15, p.Z) * facing
		fallback = fallback or cf
		local parts = Workspace:GetPartBoundsInBox(cf * CFrame.new(0, size.Y / 2 + 0.5, 0), size, overlap)
		local blocked = false
		for _, part in parts do
			if part.CanCollide then
				blocked = true
				break
			end
		end
		if not blocked then
			return cf
		end
	end
	return fallback :: CFrame
end

local function setOwner(model: Model, player: Player?)
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") and not d.Anchored and (d == model.PrimaryPart or d:GetAttribute("Libero")) then
			pcall(function()
				d:SetNetworkOwner(player)
			end)
		end
	end
end

local function destroyModel(player: Player)
	local a = active[player]
	if a and a.model then
		local humanoid = humanoidOf(player)
		if humanoid and humanoid.SeatPart and humanoid.SeatPart:IsDescendantOf(a.model) then
			humanoid.Sit = false
		end
		a.model:Destroy()
		a.model = nil
	end
	local character = player.Character
	local old = character and character:FindFirstChild(CARRIOLA_NAME)
	if old then
		old:Destroy()
	end
end

-- La Carriola davanti al personaggio, saldata alla radice (come la si spinge nella realtà).
local function attachCarriola(player: Player)
	local character = player.Character
	local humanoid = humanoidOf(player)
	local root = rootOf(player)
	if not character or not humanoid or not root then
		return
	end
	local old = character:FindFirstChild(CARRIOLA_NAME)
	if old then
		old:Destroy()
	end
	local model = VehicleModels.build("Carriola")
	if not model then
		return
	end
	model.Name = CARRIOLA_NAME
	local hip = humanoid.HipHeight
	local below = if humanoid.RigType == Enum.HumanoidRigType.R6 then 3 else hip + root.Size.Y / 2
	model:PivotTo(root.CFrame * CFrame.new(0, -below, 0))
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			if d:GetAttribute("Ruota") then
				local weld = Instance.new("Weld")
				weld.Name = "AsseRuota"
				weld.Part0 = root
				weld.Part1 = d
				weld.C0 = root.CFrame:ToObjectSpace(d.CFrame)
				weld.Parent = d
			else
				local weld = Instance.new("WeldConstraint")
				weld.Part0 = root
				weld.Part1 = d
				weld.Parent = d
			end
		end
	end
	model.Parent = character
	character:SetAttribute("BucoPosa", "spingi")
end

local function applyWalk(player: Player)
	local humanoid = humanoidOf(player)
	if humanoid then
		local a = active[player]
		humanoid.WalkSpeed = if a and a.level == 2 then Config.CARRIOLA_SPEED else Config.WALK_SPEED
	end
end

-- Fa comparire il veicolo a motore accanto al giocatore.
local function spawnMotor(player: Player, level: number): Model?
	local root = rootOf(player)
	local id = Config.VEHICLES[level].id
	local model = VehicleModels.build(id)
	if not root or not model then
		return nil
	end
	local _, size = model:GetBoundingBox()
	model:PivotTo(freeSpot(root, Vector3.new(size.X, math.min(size.Y, 12), size.Z)))
	model:SetAttribute("Proprietario", player.UserId)
	model.Name = player.Name .. "_" .. id
	local chassis = model.PrimaryPart :: BasePart
	chassis.CollisionGroup = Vehicles.GROUP_VEHICLES
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") and d:GetAttribute("Solido") then
			d.CollisionGroup = Vehicles.GROUP_VEHICLES
		end
	end

	local seat = model:FindFirstChild("PostoGuida") :: VehicleSeat
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "Sali"
	prompt.ActionText = "Drive"
	prompt.ObjectText = id
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 11
	prompt.RequiresLineOfSight = false
	prompt:SetAttribute("Guida", level)
	prompt:SetAttribute("Proprietario", player.UserId)
	prompt.Parent = seat
	prompt.Triggered:Connect(function(who: Player)
		local humanoid = humanoidOf(who)
		if who ~= player or not humanoid or humanoid.Health <= 0 or seat.Occupant then
			return
		end
		humanoid.Sit = false
		Vehicles.onSit(player, model)
		task.defer(function()
			seat:Sit(humanoid)
		end)
	end)
	seat:GetPropertyChangedSignal("Occupant"):Connect(function()
		local occupant = seat.Occupant
		if occupant then
			local who = Players:GetPlayerFromCharacter(occupant.Parent)
			if who ~= player then
				occupant.Sit = false
				return
			end
			prompt.Enabled = false
			occupant.Parent:SetAttribute("BucoPosa", "guida")
			local chassis = model.PrimaryPart
			if chassis then
				chassis.Anchored = false
			end
			setOwner(model, player)
		else
			prompt.Enabled = true
			if player.Character then
				player.Character:SetAttribute("BucoPosa", nil)
			end
			setOwner(model, nil)
		end
	end)

	model.Parent = folder
	setOwner(model, nil)
	model.Destroying:Once(function()
		still[model] = nil
		upsideDown[model] = nil
	end)
	return model
end

-- Sceglie il veicolo da usare (1 = Mani ... 5 = Gru). Serve averlo comprato.
function Vehicles.select(player: Player, level: number): boolean
	local data = PlayerData.get(player)
	if not data or level < 1 or level > data.vehicle or not Config.VEHICLES[level] then
		return false
	end
	Vehicles.onChange(player)
	destroyModel(player)
	local a: Active = { level = level, model = nil }
	active[player] = a
	player:SetAttribute("VeicoloAttivo", level)
	if player.Character then
		player.Character:SetAttribute("BucoPosa", nil)
	end
	if level == 2 then
		attachCarriola(player)
	elseif level >= 3 then
		a.model = spawnMotor(player, level)
	end
	applyWalk(player)
	return true
end

-- Nuovo personaggio (rinascita o morte): la Carriola torna in mano, il veicolo a motore resta dov'era.
function Vehicles.onCharacter(player: Player)
	local a = active[player]
	if not a then
		local data = PlayerData.get(player)
		Vehicles.select(player, if data then data.vehicle else 1)
		return
	end
	if a.level == 2 then
		attachCarriola(player)
	elseif a.level >= 3 and not (a.model and a.model.Parent) then
		a.model = spawnMotor(player, a.level)
	end
	applyWalk(player)
end

-- Riporta il veicolo accanto al giocatore (caduto nel buco, ribaltato, troppo lontano).
function Vehicles.recall(player: Player)
	local a = active[player]
	if a and a.level >= 3 then
		Vehicles.onChange(player)
		destroyModel(player)
		a.model = spawnMotor(player, a.level)
	end
end

function Vehicles.remove(player: Player)
	destroyModel(player)
	active[player] = nil
end

-- Il cassone del Camion si alza e torna giù; la sponda del Pickup si abbassa e si richiude.
function Vehicles.tip(model: Model)
	if model:GetAttribute("Ribaltando") then
		return
	end
	model:SetAttribute("Ribaltando", true)
	-- Le saldature con la cerniera: "Ribaltabile" (cassone del Camion) o "Portellone" (sponda del Pickup).
	local bed: Weld? = nil
	local gate: Weld? = nil
	for _, d in model:GetDescendants() do
		if d:IsA("Weld") and d.Name == "Ribaltabile" then
			bed = d
		elseif d:IsA("Weld") and d.Name == "Portellone" then
			gate = d
		end
	end
	local joint = bed or gate
	if not joint then
		model:SetAttribute("Ribaltando", nil)
		return
	end
	local part = joint.Part1 :: BasePart
	local base = part:GetAttribute("Cerniera") :: CFrame
	local angle = if joint == bed then math.rad(48) else math.rad(95)
	local up = TweenService:Create(joint, TweenInfo.new(1.1, Enum.EasingStyle.Sine), { C0 = base * CFrame.Angles(angle, 0, 0) })
	up:Play()
	task.delay(2.8, function()
		if joint.Parent then
			TweenService:Create(joint, TweenInfo.new(1.3, Enum.EasingStyle.Sine), { C0 = base }):Play()
		end
		task.wait(1.3)
		model:SetAttribute("Ribaltando", nil)
	end)
end

-- Server: tiene fermi i veicoli parcheggiati (freno a mano); appena sono fermi e dritti li blocca
-- (ancorati: niente fisica né traffico di rete finché qualcuno non sale). Recupera quelli caduti o ribaltati.
RunService.Heartbeat:Connect(function(dt)
	for _, a in active do
		local model = a.model
		local chassis = model and model.PrimaryPart
		if not model or not chassis or not model.Parent or chassis.Anchored then
			continue
		end
		local seat = model:FindFirstChild("PostoGuida") :: VehicleSeat?
		local state = VehiclePhysics.get(model)
		if state and seat and not seat.Occupant then
			VehiclePhysics.step(state, dt, 0, 0, true)
			local calm = chassis.AssemblyLinearVelocity.Magnitude < 0.5 and chassis.AssemblyAngularVelocity.Magnitude < 0.3 and chassis.CFrame.UpVector.Y > 0.9
			still[model] = if calm then (still[model] or 0) + dt else 0
			if (still[model] or 0) > 1 then
				still[model] = nil
				VehiclePhysics.idle(state)
				chassis.Anchored = true
			end
		end
	end
end)

task.spawn(function()
	while true do
		task.wait(0.5)
		for player, a in active do
			local model = a.model
			local chassis = model and model.PrimaryPart
			if not model or not chassis then
				continue
			end
			if chassis.Position.Y < -18 then
				Vehicles.recall(player)
				continue
			end
			if chassis.CFrame.UpVector.Y < 0.35 then
				upsideDown[model] = (upsideDown[model] or 0) + 0.5
				if upsideDown[model] > 3 then
					upsideDown[model] = nil
					-- Rimesso dritto dove si trova, sollevato di poco.
					local p = chassis.Position
					local look = chassis.CFrame.LookVector
					local flat = Vector3.new(look.X, 0, look.Z)
					flat = if flat.Magnitude > 0.1 then flat.Unit else Vector3.new(0, 0, -1)
					model:PivotTo(CFrame.lookAlong(Vector3.new(p.X, groundAt(p) + 1.5, p.Z), flat))
					chassis.AssemblyLinearVelocity = Vector3.zero
					chassis.AssemblyAngularVelocity = Vector3.zero
				end
			else
				upsideDown[model] = nil
			end
		end
	end
end)

return Vehicles
