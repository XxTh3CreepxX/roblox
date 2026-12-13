-- Regole del turno di notte: errori, blackout e giocatori mandati a casa.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Config = require(ReplicatedStorage.Shared.Config)
local Upgrades = require(ReplicatedStorage.Shared.Upgrades)
local PlayerData = require(script.Parent.PlayerData)

local NightRules = {}

local notify: (Player?, string) -> () = function() end
local strikes: { [Player]: number } = {}
local sentHome: { [Player]: boolean } = {}
local caughtInDark: { [Player]: boolean } = {}
local lightsOff = false
local nightId = 0 -- cambia a ogni notte, per fermare i blackout della notte precedente

local HOME_POSITION = CFrame.new(0, 5, 45) -- fuori dal garage

function NightRules.init(notifyFn: (Player?, string) -> ())
	notify = notifyFn
end

function NightRules.canWash(player: Player): boolean
	return not sentHome[player]
end

function NightRules.areLightsOff(): boolean
	return lightsOff
end

local function setLights(on: boolean)
	local garage = Workspace:FindFirstChild("Garage")
	local lamp = garage and garage:FindFirstChild("Lamp") :: BasePart?
	if not lamp then
		return
	end
	local light = lamp:FindFirstChildOfClass("PointLight")
	if light then
		light.Enabled = on
	end
	lamp.Material = if on then Enum.Material.Neon else Enum.Material.SmoothPlastic
	lamp.Color = if on then Color3.new(1, 1, 0.9) else Color3.fromRGB(40, 40, 40)
end

-- Un errore: perde monete, e al terzo errore viene mandato a casa fino al mattino.
function NightRules.strike(player: Player, reasonKey: string)
	if sentHome[player] then
		return
	end
	strikes[player] = (strikes[player] or 0) + 1
	PlayerData.removeCoins(player, Upgrades.strikePenalty(Config.STRIKE_PENALTY, PlayerData.getUpgrade(player, "charm")))
	notify(player, reasonKey)

	if strikes[player] >= Config.MAX_STRIKES then
		sentHome[player] = true
		notify(player, "sent_home")
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root then
			root.CFrame = HOME_POSITION
		end
	end
end

-- Chi si muove o clicca al buio prende un solo errore per blackout.
function NightRules.catchInDark(player: Player)
	if caughtInDark[player] or sentHome[player] then
		return
	end
	caughtInDark[player] = true
	NightRules.strike(player, "strike_lights")
end

local function blackout(id: number)
	-- Sfarfallio di avviso
	local warnEnd = os.clock() + Config.LIGHTS_WARNING
	while os.clock() < warnEnd do
		setLights(false)
		task.wait(0.08)
		setLights(true)
		task.wait(0.05 + math.random() * 0.2)
	end
	if id ~= nightId then
		return
	end

	table.clear(caughtInDark)
	setLights(false)
	lightsOff = true
	notify(nil, "lights_off")

	task.wait(Config.LIGHTS_OFF_GRACE)
	local darkEnd = os.clock() + Config.LIGHTS_OFF_DURATION - Config.LIGHTS_OFF_GRACE
	while os.clock() < darkEnd and id == nightId do
		for _, player in Players:GetPlayers() do
			local character = player.Character
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			if humanoid and humanoid.MoveDirection.Magnitude > 0.1 then
				NightRules.catchInDark(player)
			end
		end
		task.wait(0.2)
	end

	lightsOff = false
	setLights(true)
	if id == nightId then
		notify(nil, "lights_back")
	end
end

function NightRules.startNight()
	nightId += 1
	local id = nightId
	table.clear(strikes)
	table.clear(sentHome)
	task.spawn(function()
		while id == nightId do
			task.wait(math.random(Config.LIGHTS_OFF_MIN_GAP, Config.LIGHTS_OFF_MAX_GAP))
			if id ~= nightId then
				break
			end
			blackout(id)
		end
	end)
end

function NightRules.endNight()
	nightId += 1 -- ferma i blackout in corso
	lightsOff = false
	setLights(true)
	table.clear(strikes)
	table.clear(sentHome)
end

Players.PlayerRemoving:Connect(function(player)
	strikes[player] = nil
	sentHome[player] = nil
	caughtInDark[player] = nil
end)

return NightRules
