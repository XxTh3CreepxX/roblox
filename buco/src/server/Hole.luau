-- Il buco senza fondo: strati da riempire, metri che mancano, premi.
-- Per ora lo stato è per server; più avanti si può condividere tra server.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Config = require(ReplicatedStorage.Shared.Config)
local PlayerData = require(script.Parent.PlayerData)

local Hole = {}

local notify: (Player?, string, ...any) -> () = function() end
local spawnChest: () -> () = function() end
local counterLabel: TextLabel? = nil

local layer = 1
local depth = Config.FIRST_LAYER_METERS
local left = depth
local contributors: { [Player]: boolean } = {}

-- Attributi su ReplicatedStorage: il client li legge per il contatore in alto.
local function publish()
	local shown = math.max(0, math.ceil(left))
	ReplicatedStorage:SetAttribute("HoleLayer", layer)
	ReplicatedStorage:SetAttribute("HoleLeft", shown)
	ReplicatedStorage:SetAttribute("HoleDepth", depth)
	if counterLabel then
		counterLabel.Text = string.format("▼ %d m ▼", shown)
	end
end

function Hole.init(notifyFn: (Player?, string, ...any) -> (), chestFn: () -> (), label: TextLabel?)
	notify = notifyFn
	spawnChest = chestFn
	counterLabel = label
	publish()
end

-- Un oggetto del livello tierIndex è caduto nel buco. player è chi l'ha lanciato (se c'è).
function Hole.fill(tierIndex: number, player: Player?)
	local tier = Config.TIERS[tierIndex]
	if not tier then
		return
	end
	left -= tier.meters

	if player then
		local multiplier = 1 + Config.LAYER_COIN_BONUS * (layer - 1)
		local coins = math.floor(tier.coins * multiplier)
		PlayerData.addCoins(player, coins)
		PlayerData.addMeters(player, tier.meters)
		contributors[player] = true
		notify(player, "filled", tier.meters, coins)
	end

	if left <= 0 then
		notify(nil, "layer_done", layer)
		for contributor in contributors do
			if contributor.Parent then
				PlayerData.addCoins(contributor, Config.LAYER_BONUS * layer)
			end
		end
		table.clear(contributors)
		for i = 1, Config.LAYER_CHESTS do
			task.delay(i * 0.7, spawnChest)
		end
		layer += 1
		depth = math.floor(Config.FIRST_LAYER_METERS * Config.LAYER_GROWTH ^ (layer - 1))
		-- I metri in più dell'ultimo oggetto passano al nuovo strato.
		left = math.max(1, depth + left)
	end
	publish()
end

Players.PlayerRemoving:Connect(function(player)
	contributors[player] = nil
end)

return Hole
