-- Raccogliere un oggetto e lanciarlo con la fisica, in modo realistico:
--   a piedi lo tieni in braccio davanti al petto, con la Carriola sta nella vasca, con Pickup e Camion
--   nel cassone, con la Gru resta appeso al cavo sotto il braccio. La presa non è un teletrasporto:
--   l'oggetto sale piano fino al suo posto. Il lancio parte da dove si trova l'oggetto.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local PhysicsService = game:GetService("PhysicsService")
local Workspace = game:GetService("Workspace")
local Config = require(ReplicatedStorage.Shared.Config)
local Progress = require(ReplicatedStorage.Shared.Progress)
local PlayerData = require(script.Parent.PlayerData)

local Carry = {}

local notify: (Player?, string, ...any) -> () = function() end
local carrying: { [Player]: Model } = {}
local welds: { [Player]: WeldConstraint } = {}

-- Gruppi di collisione: l'oggetto appena lanciato o lasciato non urta chi l'aveva in mano
-- (niente oggetti che ti rimbalzano in testa o ti spingono via).
local GROUP_PLAYERS = "BucoPersonaggi"
local GROUP_FLYING = "BucoInVolo"
local FLYING_TIME = 0.9
for _, name in { GROUP_PLAYERS, GROUP_FLYING } do
	if not PhysicsService:IsCollisionGroupRegistered(name) then
		PhysicsService:RegisterCollisionGroup(name)
	end
end
PhysicsService:CollisionGroupSetCollidable(GROUP_PLAYERS, GROUP_FLYING, false)
Carry.GROUP_PLAYERS = GROUP_PLAYERS

-- Stato della presa per ogni giocatore: dove va l'oggetto, se sta ancora salendo, il cavo della gru.
type Hold = {
	kind: string, -- "mani", "pianale" o "gancio"
	lifting: boolean,
	pendingThrow: boolean,
	cable: BasePart?,
	hidden: { BasePart },
}
local holds: { [Player]: Hold } = {}

local LIFT_TIME = { mani = 0.35, pianale = 0.5, gancio = 0.9 }

-- Tempi per i test (Config.DEBUG_TIMING): quando ha raccolto e quando ha lanciato l'ultima volta.
local pickedAt: { [Player]: number } = {}
local lastThrowAt: { [Player]: number } = {}
local lastThrowTier: { [Player]: number } = {}
local outbound: { [Player]: number? } = {}

function Carry.init(notifyFn: (Player?, string, ...any) -> ())
	notify = notifyFn
end

local function getRoot(player: Player): BasePart?
	local character = player.Character
	return character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
end

local function setParts(model: Model, massless: boolean, canCollide: boolean)
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.Massless = massless
			d.CanCollide = canCollide
		end
	end
end

local function setPrompt(model: Model, enabled: boolean)
	local primary = model.PrimaryPart
	local prompt = primary and primary:FindFirstChildOfClass("ProximityPrompt")
	if prompt then
		prompt.Enabled = enabled
	end
end

-- Sposta il modello in modo che il centro del suo ingombro finisca in "target".
local function placeCenter(model: Model, target: CFrame)
	local primary = model.PrimaryPart :: BasePart
	local boxCFrame = model:GetBoundingBox()
	local relative = primary.CFrame:ToObjectSpace(boxCFrame)
	model:PivotTo(target * relative:Inverse())
end

-- Scia bianca dietro l'oggetto lanciato, larga quanto l'oggetto; sparisce da sola dopo il volo.
local function addTrail(model: Model, primary: BasePart)
	local old = primary:FindFirstChild("Scia")
	if old then
		old:Destroy()
	end
	local _, size = model:GetBoundingBox()
	local half = math.clamp(math.max(size.X, size.Z) * 0.3, 0.6, 8)
	local holder = Instance.new("Folder")
	holder.Name = "Scia"
	local a0 = Instance.new("Attachment")
	a0.Position = primary.CFrame:VectorToObjectSpace(Vector3.new(0, half, 0))
	a0.Parent = primary
	local a1 = Instance.new("Attachment")
	a1.Position = primary.CFrame:VectorToObjectSpace(Vector3.new(0, -half, 0))
	a1.Parent = primary
	local trail = Instance.new("Trail")
	trail.Attachment0 = a0
	trail.Attachment1 = a1
	trail.Lifetime = 0.35
	trail.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(96, 230, 236))
	trail.Transparency = NumberSequence.new(0.35, 1)
	trail.LightEmission = 0.5
	trail.FaceCamera = true
	trail.Parent = holder
	holder.Parent = primary
	task.delay(3, function()
		holder:Destroy()
		a0:Destroy()
		a1:Destroy()
	end)
end

function Carry.isCarrying(player: Player): boolean
	return carrying[player] ~= nil
end

local function setGroup(model: Model, group: string)
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.CollisionGroup = group
		end
	end
end

local function setAnchored(model: Model, anchored: boolean)
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = anchored
		end
	end
end

-- Il punto del veicolo dove va il carico (Attachment con attributo "Modo"), se c'è.
local function cargoPoint(character: Model): (Model?, Attachment?)
	local vehicle = character:FindFirstChild("BucoVeicolo") :: Model?
	if not vehicle then
		return nil, nil
	end
	for _, d in vehicle:GetDescendants() do
		if d:IsA("Attachment") and d:GetAttribute("Modo") then
			return vehicle, d
		end
	end
	return vehicle, nil
end

-- Dove deve stare adesso il centro dell'oggetto (si ricalcola a ogni passo, perché il giocatore si muove).
local function holdTarget(player: Player, size: Vector3): (CFrame?, string, Vector3?)
	local character = player.Character
	local root = getRoot(player)
	if not character or not root then
		return nil, "mani", nil
	end
	local facing = root.CFrame.Rotation
	local vehicle, point = cargoPoint(character)
	if point then
		local mode = point:GetAttribute("Modo")
		local at = point.WorldPosition
		if mode == "gancio" and vehicle then
			-- Appeso al cavo: poco sopra il terreno, mai più su del gancio.
			local ground = vehicle:FindFirstChild("Suolo", true)
			local groundY = if ground and ground:IsA("Attachment") then ground.WorldPosition.Y else at.Y - 30
			local y = math.min(at.Y - 1.5 - size.Y / 2, groundY + 1.5 + size.Y / 2)
			return CFrame.new(at.X, y, at.Z) * facing, "gancio", at
		end
		return CFrame.new(at + Vector3.new(0, size.Y / 2 + 0.05, 0)) * facing, "pianale", nil
	end
	if vehicle then
		-- Veicolo importato senza punto di carico: appoggiato sopra il veicolo.
		local box, boxSize = vehicle:GetBoundingBox()
		return CFrame.new(box.Position + Vector3.new(0, boxSize.Y / 2 + size.Y / 2, 0)) * facing, "pianale", nil
	end
	-- In braccio, davanti al petto.
	return root.CFrame * CFrame.new(0, 0.7, -(0.9 + size.Z / 2)), "mani", nil
end

-- Cavo della gru: dal gancio sul braccio fino alla cima dell'oggetto.
local function updateCable(hold: Hold, top: Vector3, hook: Vector3)
	local cable = hold.cable
	if not cable then
		return
	end
	local length = math.max(0.2, hook.Y - top.Y)
	cable.Size = Vector3.new(0.18, length, 0.18)
	cable.CFrame = CFrame.new(hook.X, top.Y + length / 2, hook.Z)
end

local function release(player: Player, throwIt: boolean) end -- definita sotto

function Carry.pickup(player: Player, model: Model)
	if carrying[player] then
		notify(player, "already_carrying")
		return
	end
	if not model.Parent or model:GetAttribute("Carrier") then
		return
	end
	local tier = Config.TIERS[model:GetAttribute("Tier") or 0]
	local data = PlayerData.get(player)
	local primary = model.PrimaryPart
	if not tier or not data or not primary then
		return
	end
	if data.vehicle < tier.vehicle then
		notify(player, "need_vehicle", Config.VEHICLES[tier.vehicle].id)
		return
	end
	local root = getRoot(player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not root or not character or not humanoid or humanoid.Health <= 0 then
		return
	end

	local _, size = model:GetBoundingBox()
	local target, kind = holdTarget(player, size)
	if not target then
		return
	end

	-- Fermo e senza collisioni mentre sale al suo posto, così non ti spinge e non ti incastra.
	setAnchored(model, true)
	setParts(model, true, false)
	setPrompt(model, false)
	model:SetAttribute("Carrier", player.UserId)
	model:SetAttribute("Thrown", nil)
	carrying[player] = model
	player:SetAttribute("Carrying", tier.id)

	local hold: Hold = { kind = kind, lifting = true, pendingThrow = false, cable = nil, hidden = {} }
	holds[player] = hold
	if kind == "mani" then
		character:SetAttribute("BucoInMano", true)
	elseif kind == "gancio" then
		-- Il cavo fisso della gru sparisce: al suo posto uno che scende fino all'oggetto.
		local vehicle = character:FindFirstChild("BucoVeicolo")
		if vehicle then
			for _, d in vehicle:GetDescendants() do
				if d:IsA("BasePart") and (d.Name == "Cavo" or d.Name == "Gancio") and d.Transparency < 1 then
					d.Transparency = 1
					table.insert(hold.hidden, d)
				end
			end
		end
		local cable = Instance.new("Part")
		cable.Name = "CavoGru"
		cable.Anchored = true
		cable.CanCollide = false
		cable.CanTouch = false
		cable.CanQuery = false
		cable.Massless = true
		cable.Material = Enum.Material.Metal
		cable.Color = Color3.fromRGB(30, 18, 52)
		cable.Size = Vector3.new(0.18, 1, 0.18)
		cable.Parent = character
		hold.cable = cable
	end

	if Config.DEBUG_TIMING then
		pickedAt[player] = os.clock()
		outbound[player] = if lastThrowAt[player] then os.clock() - lastThrowAt[player] else nil
	end

	-- La salita: dall'appoggio a terra al posto di carico, con una curva morbida.
	local start = model:GetBoundingBox()
	local duration = LIFT_TIME[kind] or 0.4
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
		local goal, _, hook = holdTarget(player, size)
		if not goal then
			release(player, false)
			return
		end
		local t = math.clamp((os.clock() - t0) / duration, 0, 1)
		local eased = 1 - (1 - t) ^ 3
		-- Un piccolo arco verso l'alto a metà salita: si vede che lo sollevi.
		local arc = math.sin(t * math.pi) * math.min(2, size.Y * 0.4)
		local current = start:Lerp(goal, eased) + Vector3.new(0, arc, 0)
		placeCenter(model, current)
		if hook then
			updateCable(hold, current.Position + Vector3.new(0, size.Y / 2, 0), hook)
		end
		if t >= 1 then
			break
		end
		RunService.Heartbeat:Wait()
	end

	-- Arrivato: lo saldiamo al personaggio (si muove con lui) e lo sblocchiamo.
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = root
	weld.Part1 = primary
	weld.Parent = primary
	welds[player] = weld
	if hold.cable then
		local cableWeld = Instance.new("WeldConstraint")
		cableWeld.Part0 = root
		cableWeld.Part1 = hold.cable
		cableWeld.Parent = hold.cable
		hold.cable.Anchored = false
	end
	setAnchored(model, false)
	hold.lifting = false
	if hold.pendingThrow then
		release(player, true)
	end
end

-- Lascia l'oggetto dove si trova; se throwIt è vero lo lancia in avanti e in alto.
release = function(player: Player, throwIt: boolean)
	local model = carrying[player]
	if not model then
		return
	end
	local hold = holds[player]
	-- F premuto mentre l'oggetto sta ancora salendo: lo lanciamo appena arriva.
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
	local character = player.Character
	if character then
		character:SetAttribute("BucoInMano", nil)
	end
	if hold then
		if hold.cable then
			hold.cable:Destroy()
		end
		for _, part in hold.hidden do
			part.Transparency = 0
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

	local primary = model.PrimaryPart
	if not model.Parent or not primary then
		return
	end
	model:SetAttribute("Carrier", nil)
	model:SetAttribute("ThrownBy", player.UserId)
	model:SetAttribute("Thrown", throwIt) -- lanciato davvero (conta per colpire la creatura) o solo lasciato cadere
	model:SetAttribute("HitCreature", nil) -- un oggetto rilanciato può colpire di nuovo

	-- Ancorarlo un istante lo stacca subito dal personaggio (che è simulato dal client del giocatore):
	-- così il server ha l'oggetto tutto per sé e la spinta del lancio non va persa.
	-- Era il motivo per cui a volte l'oggetto restava sospeso in aria dopo F.
	setAnchored(model, true)
	setParts(model, false, true)
	setGroup(model, GROUP_FLYING)
	setPrompt(model, true)
	setAnchored(model, false)
	pcall(function()
		primary:SetNetworkOwner(nil)
	end)

	local root = getRoot(player)
	local velocity = Vector3.zero
	local spin = Vector3.zero
	if root and throwIt then
		local look = root.CFrame.LookVector
		-- La Forza allunga il lancio: stessa traiettoria, velocità più alta.
		local data = PlayerData.get(player)
		local scale = Progress.throwScale(if data then data.force else 0)
		-- Parte anche con la velocità del giocatore: se corri, l'oggetto va più lontano.
		local carried = Vector3.new(root.AssemblyLinearVelocity.X, 0, root.AssemblyLinearVelocity.Z) * 0.5
		velocity = (look * Config.THROW_FORWARD + Vector3.new(0, Config.THROW_UP, 0)) * scale + carried
		spin = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 6
		addTrail(model, primary)
		if hold and hold.kind == "mani" and character then
			character:SetAttribute("BucoLancio", Workspace:GetServerTimeNow())
		end
	end
	primary.AssemblyLinearVelocity = velocity
	primary.AssemblyAngularVelocity = spin

	-- Controllo al passo di fisica successivo: se la spinta non ha preso, la ridiamo.
	if throwIt then
		task.spawn(function()
			RunService.Heartbeat:Wait()
			if model.Parent and not model:GetAttribute("Carrier") and primary.AssemblyLinearVelocity.Magnitude < velocity.Magnitude * 0.5 then
				primary.AssemblyLinearVelocity = velocity
				primary.AssemblyAngularVelocity = spin
			end
		end)
	end
	task.delay(FLYING_TIME, function()
		if model.Parent and not model:GetAttribute("Carrier") then
			setGroup(model, "Default")
		end
	end)
end

function Carry.throw(player: Player)
	release(player, true)
end

function Carry.drop(player: Player)
	release(player, false)
end

-- Tutte le parti dei personaggi nel loro gruppo di collisione (vedi GROUP_FLYING).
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

return Carry
