-- Raccogliere un oggetto (lo porti sopra la testa) e lanciarlo con la fisica.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local Progress = require(ReplicatedStorage.Shared.Progress)
local PlayerData = require(script.Parent.PlayerData)

local Carry = {}

local notify: (Player?, string, ...any) -> () = function() end
local carrying: { [Player]: Model } = {}
local welds: { [Player]: WeldConstraint } = {}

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
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if not root or not humanoid or humanoid.Health <= 0 then
		return
	end

	-- Senza peso e senza collisioni mentre lo porti, così non ti rallenta e non ti incastra.
	setParts(model, true, false)
	primary.AssemblyLinearVelocity = Vector3.zero
	primary.AssemblyAngularVelocity = Vector3.zero
	local _, size = model:GetBoundingBox()
	placeCenter(model, root.CFrame * CFrame.new(0, 2.5 + size.Y / 2, 0))

	local weld = Instance.new("WeldConstraint")
	weld.Part0 = root
	weld.Part1 = primary
	weld.Parent = primary

	if Config.DEBUG_TIMING then
		pickedAt[player] = os.clock()
		outbound[player] = if lastThrowAt[player] then os.clock() - lastThrowAt[player] else nil
	end

	carrying[player] = model
	welds[player] = weld
	setPrompt(model, false)
	model:SetAttribute("Carrier", player.UserId)
	player:SetAttribute("Carrying", tier.id)
end

-- Lascia l'oggetto davanti al giocatore; se throwIt è vero lo lancia in avanti e in alto.
local function release(player: Player, throwIt: boolean)
	local model = carrying[player]
	if not model then
		return
	end
	carrying[player] = nil
	local weld = welds[player]
	welds[player] = nil
	if weld then
		weld:Destroy()
	end
	player:SetAttribute("Carrying", nil)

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

	local root = getRoot(player)
	if root then
		local _, size = model:GetBoundingBox()
		placeCenter(model, root.CFrame * CFrame.new(0, 2.5 + size.Y / 2, -(size.Z / 2 + 2)))
	end
	setParts(model, false, true)
	setPrompt(model, true)

	-- Il server prende il controllo della fisica: così il conteggio nel buco è affidabile.
	pcall(function()
		primary:SetNetworkOwner(nil)
	end)
	if root and throwIt then
		local look = root.CFrame.LookVector
		-- La Forza allunga il lancio: stessa traiettoria, velocità più alta.
		local data = PlayerData.get(player)
		local scale = Progress.throwScale(if data then data.force else 0)
		primary.AssemblyLinearVelocity = (look * Config.THROW_FORWARD + Vector3.new(0, Config.THROW_UP, 0)) * scale
		primary.AssemblyAngularVelocity = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 8
		addTrail(model, primary)
	else
		primary.AssemblyLinearVelocity = Vector3.zero
	end
end

function Carry.throw(player: Player)
	release(player, true)
end

function Carry.drop(player: Player)
	release(player, false)
end

return Carry
