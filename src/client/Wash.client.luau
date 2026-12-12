-- Prototipo: clic sull'auto per lavarla.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local washRemote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Wash")

local player = Players.LocalPlayer
local mouse = player:GetMouse()

mouse.Button1Down:Connect(function()
	local target = mouse.Target
	if target and target:GetAttribute("Car") then
		washRemote:FireServer()
	end
end)
