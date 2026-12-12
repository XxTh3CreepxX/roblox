-- Prototipo: un garage, un'auto, lavaggio e monete.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local PlayerData = require(script.Parent.PlayerData)

local remotes = Instance.new("Folder")
remotes.Name = "Remotes"
remotes.Parent = ReplicatedStorage
local washRemote = Instance.new("RemoteEvent")
washRemote.Name = "Wash"
washRemote.Parent = remotes

local dirtLeft = {} -- sporco rimasto per giocatore

Players.PlayerAdded:Connect(function(player)
	PlayerData.load(player)
	dirtLeft[player] = Config.DIRT_PER_CAR
end)

Players.PlayerRemoving:Connect(function(player)
	dirtLeft[player] = nil
end)

-- Il client dice "ho lavato": il server controlla e assegna la ricompensa.
washRemote.OnServerEvent:Connect(function(player)
	local left = dirtLeft[player]
	if not left then
		return
	end
	left -= 1
	if left <= 0 then
		PlayerData.addCoins(player, Config.WASH_REWARD * Config.DIRT_PER_CAR)
		left = Config.DIRT_PER_CAR
	end
	dirtLeft[player] = left
end)
