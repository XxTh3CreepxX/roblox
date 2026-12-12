-- Prototipo: un garage, un'auto sporca, lavaggio con clic o tocco, monete.
-- Il lavaggio è condiviso: tutti i giocatori del server lavano la stessa auto.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local PlayerData = require(script.Parent.PlayerData)
local Garage = require(script.Parent.Garage)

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

local function newCar()
	local car = spawnCar(Config.CAR_DIRTY_COLOR)
	local dirtLeft = Config.DIRT_PER_CAR
	local done = false
	updateDirtLook(car, dirtLeft)

	-- ClickDetector funziona sia con il mouse sia con il tocco su telefono,
	-- e il server sa sempre chi ha cliccato: il client non può barare sul nome.
	local detector = Instance.new("ClickDetector")
	detector.MaxActivationDistance = 32
	detector.Parent = car:FindFirstChild("Body")

	detector.MouseClick:Connect(function(player: Player)
		if done then
			return
		end
		local now = os.clock()
		if lastHit[player] and now - lastHit[player] < Config.WASH_COOLDOWN then
			return
		end
		lastHit[player] = now

		dirtLeft -= 1
		PlayerData.addCoins(player, Config.COINS_PER_HIT)
		updateDirtLook(car, dirtLeft)

		if dirtLeft <= 0 then
			done = true
			PlayerData.addCoins(player, Config.CAR_CLEAN_BONUS)
			task.delay(Config.NEXT_CAR_DELAY, function()
				car:Destroy()
				newCar()
			end)
		end
	end)
end

newCar()
