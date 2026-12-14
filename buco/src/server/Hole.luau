-- Il buco senza fondo: strati da riempire, metri che mancano, premi.
-- Ogni server ha il suo buco, che parte dallo strato 1: non comunica con gli altri server.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Config = require(ReplicatedStorage.Shared.Config)
local Progress = require(ReplicatedStorage.Shared.Progress)
local PlayerData = require(script.Parent.PlayerData)
local Relics = require(script.Parent.Relics)
local Fill = require(script.Parent.Fill)

local Hole = {}

local notify: (Player?, string, ...any) -> () = function() end
local spawnChest: () -> () = function() end
local spawnGold: () -> () = function() end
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
	-- Il cumulo nel buco sale insieme ai metri riempiti.
	Fill.setProgress(1 - left / math.max(depth, 1))
end

-- Bonus di strato attuale del server (per i tesori).
function Hole.layerBonus(): number
	return Progress.layerBonus(layer)
end

function Hole.init(notifyFn: (Player?, string, ...any) -> (), chestFn: () -> (), label: TextLabel?, goldFn: (() -> ())?)
	notify = notifyFn
	spawnChest = chestFn
	if goldFn then
		spawnGold = goldFn
	end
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
		local multiplier = Progress.layerBonus(layer) * PlayerData.multiplier(player)
		local coins = math.floor(tier.coins * multiplier)
		PlayerData.addCoins(player, coins)
		PlayerData.addMeters(player, tier.meters)
		contributors[player] = true
		notify(player, "filled", tier.meters, coins)
	end

	if left <= 0 then
		notify(nil, "layer_done", layer)
		-- Il cumulo pieno crolla nel vuoto: si riparte dal basso con lo strato nuovo.
		notify(nil, "rumble")
		Fill.collapse()
		local relicLayer = layer % Config.LAYER_RELIC_EVERY == 0
		for contributor in contributors do
			if contributor.Parent then
				PlayerData.addCoins(contributor, math.floor(Config.LAYER_BONUS * layer * PlayerData.multiplier(contributor)))
				if relicLayer then
					task.delay(1.5, Relics.grant, contributor)
				end
			end
		end
		table.clear(contributors)
		for i = 1, Config.LAYER_CHESTS do
			task.delay(i * 0.7, spawnChest)
		end
		-- Dallo strato 10 in su, ogni strato finito ha una possibilità in più di far uscire il Gettone d'Oro.
		if layer >= Config.GOLD_LAYER_MIN and math.random() < Config.GOLD_LAYER_CHANCE then
			task.delay((Config.LAYER_CHESTS + 1) * 0.7, spawnGold)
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
