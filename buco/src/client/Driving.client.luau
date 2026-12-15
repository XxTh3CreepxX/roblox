-- Guida dei veicoli a motore: quando sei seduto al posto di guida del tuo veicolo, la fisica la fa questo
-- client (VehiclePhysics): gas e sterzo arrivano dal VehicleSeat (WASD, levetta del telefono, controller).
-- Per scendere salta (Spazio). Nella Gru: E cala il gancio e aggancia, F sgancia.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ContextActionService = game:GetService("ContextActionService")
local ProximityPromptService = game:GetService("ProximityPromptService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local VehiclePhysics = require(Shared:WaitForChild("VehiclePhysics"))
local Texts = require(Shared:WaitForChild("Texts"))
local LocalizationService = game:GetService("LocalizationService")
local ok, locale = pcall(function()
	return LocalizationService.RobloxLocaleId
end)
local T = if ok and string.sub(locale, 1, 2) == "it" then Texts.it else Texts.en

local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("BucoRemotes")
local actionRemote = remotes:WaitForChild("Action") :: RemoteEvent

local driving: Model? = nil
local seat: VehicleSeat? = nil
local connection: RBXScriptConnection? = nil

local function onCraneAction(_name: string, state: Enum.UserInputState)
	if state == Enum.UserInputState.Begin then
		actionRemote:FireServer()
	end
	return Enum.ContextActionResult.Sink
end

local function stop()
	if connection then
		connection:Disconnect()
		connection = nil
	end
	if driving then
		local state = VehiclePhysics.get(driving)
		if state then
			VehiclePhysics.idle(state)
		end
	end
	driving = nil
	seat = nil
	ContextActionService:UnbindAction("BucoGru")
	ProximityPromptService.Enabled = true
	player:SetAttribute("BucoAlVolante", nil)
end

local function start(model: Model, vehicleSeat: VehicleSeat)
	stop()
	driving = model
	seat = vehicleSeat
	player:SetAttribute("BucoAlVolante", model:GetAttribute("Guida"))
	connection = RunService.PreSimulation:Connect(function(dt)
		local current = driving
		local s = seat
		if not current or not s or not current.Parent then
			stop()
			return
		end
		local state = VehiclePhysics.get(current)
		if state then
			VehiclePhysics.step(state, dt, s.ThrottleFloat, s.SteerFloat, false)
		end
	end)
	if model:GetAttribute("Guida") == "GruGigante" then
		-- In cabina i prompt degli oggetti sono lontani: E serve al gancio.
		ProximityPromptService.Enabled = false
		ContextActionService:BindAction("BucoGru", onCraneAction, true, Enum.KeyCode.E, Enum.KeyCode.ButtonX)
		ContextActionService:SetTitle("BucoGru", T.hook_button)
		ContextActionService:SetPosition("BucoGru", UDim2.new(1, -170, 1, -150))
	end
end

local function onSeat(humanoid: Humanoid)
	local part = humanoid.SeatPart
	if part and part:IsA("VehicleSeat") and part.Name == "PostoGuida" then
		local model = part.Parent
		if model and model:IsA("Model") and model:GetAttribute("Proprietario") == player.UserId then
			start(model, part)
			return
		end
	end
	stop()
end

local function watch(character: Model)
	stop()
	local humanoid = character:WaitForChild("Humanoid", 10) :: Humanoid?
	if humanoid then
		humanoid:GetPropertyChangedSignal("SeatPart"):Connect(function()
			onSeat(humanoid)
		end)
		onSeat(humanoid)
	end
end

player.CharacterAdded:Connect(watch)
if player.Character then
	task.spawn(watch, player.Character)
end
