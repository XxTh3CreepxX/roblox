-- Raccogliere un oggetto (lo porti sopra la testa) e lanciarlo con la fisica.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local PlayerData = require(script.Parent.PlayerData)

local Carry = {}

local notify: (Player?, string, ...any) -> () = function() end
local carrying: { [Player]: Model } = {}
local welds: { [Player]: WeldConstraint } = {}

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

	local primary = model.PrimaryPart
	if not model.Parent or not primary then
		return
	end
	model:SetAttribute("Carrier", nil)
	model:SetAttribute("ThrownBy", player.UserId)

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
		primary.AssemblyLinearVelocity = look * Config.THROW_FORWARD + Vector3.new(0, Config.THROW_UP, 0)
		primary.AssemblyAngularVelocity = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 8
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
