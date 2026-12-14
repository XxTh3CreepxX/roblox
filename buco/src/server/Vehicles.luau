-- Veicoli visibili: la Carriola, il Pickup, il Camion e la Gru Gigante compaiono intorno al giocatore.
-- Sono solo grafica (niente collisioni né peso): la velocità resta quella di Config.VEHICLES.
-- Quando corri si alza la polvere dietro al veicolo.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local Models = require(script.Parent.Models)

local Vehicles = {}

local NAME = "BucoVeicolo"

-- Quota del terreno rispetto al centro del personaggio.
local function groundOffset(humanoid: Humanoid, root: BasePart): number
	if humanoid.RigType == Enum.HumanoidRigType.R6 then
		return 3
	end
	return humanoid.HipHeight + root.Size.Y / 2
end

-- Mette (o cambia) il veicolo del livello indicato sul personaggio del giocatore.
function Vehicles.apply(player: Player, level: number)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not character or not humanoid or not root then
		return
	end
	local old = character:FindFirstChild(NAME)
	if old then
		old:Destroy()
	end
	local vehicle = Config.VEHICLES[level]
	local model = vehicle and Models.vehicle(vehicle.id)
	if not model then
		return
	end
	model.Name = NAME
	model:PivotTo(root.CFrame * CFrame.new(0, -groundOffset(humanoid, root), 0))
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			local weld = Instance.new("WeldConstraint")
			weld.Part0 = root
			weld.Part1 = d
			weld.Parent = d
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
