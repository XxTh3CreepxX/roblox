-- Prototipo: garage, lavaggio condiviso, ciclo giorno e notte, regole notturne.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local Upgrades = require(ReplicatedStorage.Shared.Upgrades)
local PlayerData = require(script.Parent.PlayerData)
local Garage = require(script.Parent.Garage)
local DayNight = require(script.Parent.DayNight)
local NightRules = require(script.Parent.NightRules)

-- Messaggi dal server ai client: il server manda solo la chiave del testo.
local remotes = Instance.new("Folder")
remotes.Name = "Remotes"
local notifyRemote = Instance.new("RemoteEvent")
notifyRemote.Name = "Notify"
notifyRemote.Parent = remotes
-- Negozio: il client chiede di comprare un upgrade, il server decide.
local buyRemote = Instance.new("RemoteFunction")
buyRemote.Name = "BuyUpgrade"
buyRemote.Parent = remotes
remotes.Parent = ReplicatedStorage

buyRemote.OnServerInvoke = function(player: Player, id: unknown)
	if typeof(id) ~= "string" then
		return false, "shop_error"
	end
	return PlayerData.buyUpgrade(player, id)
end

local function notify(target: Player?, key: string)
	if target then
		notifyRemote:FireClient(target, key)
	else
		notifyRemote:FireAllClients(key)
	end
end
NightRules.init(notify)

local spawnCar = Garage.setup()
local lastHit: { [Player]: number } = {}

Players.PlayerAdded:Connect(function(player)
	PlayerData.load(player)
end)

-- Nel caso un giocatore sia entrato prima che lo script partisse (test in Studio).
for _, player in Players:GetPlayers() do
	task.spawn(PlayerData.load, player)
end

Players.PlayerRemoving:Connect(function(player)
	lastHit[player] = nil
end)

local function updateDirtLook(car: Model, dirtLeft: number)
	local body = car:FindFirstChild("Body") :: BasePart?
	if not body then
		return
	end
	local dirtiness = dirtLeft / Config.DIRT_PER_CAR -- 1 = sporca, 0 = pulita
	body.Color = Config.CAR_CLEAN_COLOR:Lerp(Config.CAR_DIRTY_COLOR, dirtiness)
	body.Material = if dirtiness > 0.5 then Enum.Material.Sand else Enum.Material.SmoothPlastic
end

-- Controlli comuni a ogni clic: rispetto del buio, giocatore mandato a casa, autoclicker.
local function acceptClick(player: Player): boolean
	if NightRules.areLightsOff() then
		NightRules.catchInDark(player)
		return false
	end
	if not NightRules.canWash(player) then
		return false
	end
	local now = os.clock()
	if lastHit[player] and now - lastHit[player] < Config.WASH_COOLDOWN then
		return false
	end
	lastHit[player] = now
	return true
end

local newCar

local function finishCar(car: Model)
	task.delay(Config.NEXT_CAR_DELAY, function()
		car:Destroy()
		newCar()
	end)
end

newCar = function()
	local isNight = DayNight.getPhase() == "Night"
	local hasPlate = not (isNight and math.random() < Config.NO_PLATE_CHANCE)
	local car = spawnCar(Config.CAR_DIRTY_COLOR, hasPlate)
	local dirtLeft = Config.DIRT_PER_CAR
	local done = false
	updateDirtLook(car, dirtLeft)

	-- ClickDetector funziona sia con il mouse sia con il tocco su telefono,
	-- e il server sa sempre chi ha cliccato: il client non può barare sul nome.
	local detector = Instance.new("ClickDetector")
	detector.MaxActivationDistance = 32
	detector.Parent = car:FindFirstChild("Body")

	if not hasPlate then
		-- Cliente notturno: chi lo lava infrange la regola 1.
		detector.MouseClick:Connect(function(player: Player)
			if done or not acceptClick(player) then
				return
			end
			done = true
			NightRules.strike(player, "strike_plate")
			finishCar(car)
		end)
		-- Se nessuno lo tocca, se ne va e tutti prendono il bonus.
		task.delay(Config.NO_PLATE_WAIT, function()
			if done then
				return
			end
			done = true
			for _, player in Players:GetPlayers() do
				if NightRules.canWash(player) then
					PlayerData.addCoins(player, Config.RULE_BONUS)
				end
			end
			notify(nil, "rule_kept_plate")
			finishCar(car)
		end)
		return
	end

	detector.MouseClick:Connect(function(player: Player)
		if done or not acceptClick(player) then
			return
		end

		-- Con la Spugna potente un colpo vale di più, ma mai oltre lo sporco rimasto.
		local power = math.min(Upgrades.washPower(PlayerData.getUpgrade(player, "sponge")), dirtLeft)
		dirtLeft -= power
		PlayerData.addCoins(player, Config.COINS_PER_HIT * power)
		updateDirtLook(car, dirtLeft)

		if dirtLeft <= 0 then
			done = true
			PlayerData.addCoins(player, Upgrades.cleanBonus(Config.CAR_CLEAN_BONUS, PlayerData.getUpgrade(player, "tips")))
			finishCar(car)
		end
	end)
end

DayNight.Changed:Connect(function(phase: string)
	if phase == "Night" then
		NightRules.startNight()
		notify(nil, "night_start")
	else
		NightRules.endNight()
		notify(nil, "day_start")
	end
end)

DayNight.start()
newCar()
