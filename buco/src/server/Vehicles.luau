-- Veicoli del giocatore: la Carriola si spinge a piedi, Pickup, Camion e Gru si guidano seduti al posto
-- di guida. Il veicolo è saldato al personaggio (niente collisioni né peso): la velocità resta quella di
-- Config.VEHICLES. La guida vera (accelerazione, sterzo, retromarcia) la fa il client in Driving.client.
-- Le ruote che girano e le pose di braccia e gambe le disegna ogni client (Pose.client).
-- Quando corri si alza la polvere dietro al veicolo.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local Models = require(script.Parent.Models)
local Carry = require(script.Parent.Carry)

local Vehicles = {}

local NAME = "BucoVeicolo"

-- Distanza tra il centro del personaggio e il sedile, come fanno i sedili di Roblox.
local SEAT_TO_ROOT = 1.5

-- Altezza "da in piedi" del personaggio: la salviamo prima di alzarlo sul sedile.
-- Se Roblox la ricalcola (aspetto caricato, scala) la riprendiamo da capo.
local function baseHipHeight(humanoid: Humanoid): number
	local set = humanoid:GetAttribute("BucoHipSet")
	local base = humanoid:GetAttribute("BucoHipBase")
	if base == nil or set == nil or math.abs(humanoid.HipHeight - set) > 0.01 then
		base = humanoid.HipHeight
		humanoid:SetAttribute("BucoHipBase", base)
	end
	return base
end

local function setHipHeight(humanoid: Humanoid, value: number)
	humanoid.HipHeight = value
	humanoid:SetAttribute("BucoHipSet", value)
end

-- Quota del terreno rispetto al centro del personaggio, da in piedi.
local function groundOffset(humanoid: Humanoid, root: BasePart, hip: number): number
	if humanoid.RigType == Enum.HumanoidRigType.R6 then
		return 3 + hip
	end
	return hip + root.Size.Y / 2
end

-- Mette (o cambia) il veicolo del livello indicato sul personaggio del giocatore.
function Vehicles.apply(player: Player, level: number)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not character or not humanoid or not root then
		return
	end
	-- Cambiando veicolo il carico non può restare dov'era: lo lasci cadere.
	Carry.drop(player)
	local old = character:FindFirstChild(NAME)
	if old then
		old:Destroy()
	end
	local hip = baseHipHeight(humanoid)
	-- Altezza attuale (seduto o in piedi) e terreno sotto il personaggio adesso.
	local currentHip = humanoid.HipHeight
	local ground = root.CFrame * CFrame.new(0, -groundOffset(humanoid, root, currentHip), 0)
	local r15 = humanoid.RigType == Enum.HumanoidRigType.R15
	humanoid.UseJumpPower = false
	humanoid.JumpHeight = 7.2
	character:SetAttribute("BucoPosa", nil)

	local vehicle = Config.VEHICLES[level]
	local model = vehicle and Models.vehicle(vehicle.id)
	local pose = model and model:GetAttribute("Posa")
	local seatY = model and model:GetAttribute("SedileY")
	local seated = model ~= nil and pose == "guida" and seatY ~= nil and r15
	local targetHip = hip
	if seated then
		-- Seduto al posto di guida: il personaggio si alza fino al sedile, il veicolo resta a terra.
		targetHip = seatY + SEAT_TO_ROOT - root.Size.Y / 2
	end
	humanoid:SetAttribute("BucoSeduto", seated)
	humanoid:SetAttribute("BucoHipSeduto", if seated then targetHip else nil)
	if math.abs(targetHip - currentHip) > 0.01 then
		setHipHeight(humanoid, targetHip)
	end
	if not model then
		return
	end
	model.Name = NAME
	-- Il veicolo è saldato al personaggio, che sta per salire o scendere di (targetHip - currentHip):
	-- lo spostiamo al contrario adesso, così dopo resta con le ruote a terra.
	local seatZ = if model:GetAttribute("SedileY") then model:GetAttribute("SedileZ") or 0 else 0
	model:PivotTo(ground * CFrame.new(0, currentHip - targetHip, -seatZ))
	if seated then
		humanoid.JumpHeight = 0 -- dal sedile non si salta
		character:SetAttribute("BucoPosa", "guida")
	elseif pose == "spingi" then
		character:SetAttribute("BucoPosa", "spingi")
	end

	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			if d:GetAttribute("Ruota") then
				-- Le ruote hanno una saldatura che il client può far girare.
				local weld = Instance.new("Weld")
				weld.Name = "AsseRuota"
				weld.Part0 = root
				weld.Part1 = d
				weld.C0 = root.CFrame:ToObjectSpace(d.CFrame)
				weld.C1 = CFrame.new()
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
end

-- Polvere accesa solo quando il giocatore si muove (5 controlli al secondo).
task.spawn(function()
	while true do
		task.wait(0.2)
		for _, player in Players:GetPlayers() do
			local character = player.Character
			local model = character and character:FindFirstChild(NAME)
			local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
			if model and root then
				local moving = Vector3.new(root.AssemblyLinearVelocity.X, 0, root.AssemblyLinearVelocity.Z).Magnitude > 4
				for _, d in model:GetDescendants() do
					if d:IsA("ParticleEmitter") and d.Name == "Polvere" then
						d.Enabled = moving
					end
				end
			end
		end
	end
end)

return Vehicles
