-- Menu di prova: si accende con Config.TEST_MENU = true e funziona solo in Studio.
-- Pulsante "TEST" a destra: monete, veicolo, eventi dal buco, Gettone d'Oro, tempi nell'Output.
-- Strumento per chi sviluppa, quindi solo in italiano.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
if not Config.TEST_MENU or not RunService:IsStudio() then
	return
end

local remotes = ReplicatedStorage:WaitForChild("BucoRemotes")
local testRemote = remotes:WaitForChild("TestMenu", 10) :: RemoteEvent?
if not testRemote then
	return
end
local player = Players.LocalPlayer

local gui = Instance.new("ScreenGui")
gui.Name = "BucoTestMenu"
gui.ResetOnSpawn = false
gui.DisplayOrder = 10

local function button(text: string, parent: Instance, color: Color3?): TextButton
	local b = Instance.new("TextButton")
	b.Size = UDim2.new(1, 0, 0, 30)
	b.BackgroundColor3 = color or Color3.fromRGB(70, 70, 90)
	b.TextColor3 = Color3.new(1, 1, 1)
	b.Font = Enum.Font.GothamBold
	b.TextScaled = true
	b.Text = text
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 6)
	corner.Parent = b
	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0, 5)
	pad.PaddingBottom = UDim.new(0, 5)
	pad.Parent = b
	b.Parent = parent
	return b
end

local function title(text: string, parent: Instance)
	local l = Instance.new("TextLabel")
	l.Size = UDim2.new(1, 0, 0, 20)
	l.BackgroundTransparency = 1
	l.TextColor3 = Color3.fromRGB(255, 210, 80)
	l.Font = Enum.Font.GothamBold
	l.TextScaled = true
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.Text = text
	l.Parent = parent
end

local toggle = button("TEST", gui, Color3.fromRGB(200, 60, 60))
toggle.AnchorPoint = Vector2.new(1, 0.5)
toggle.Position = UDim2.new(1, -10, 0.5, -200)
toggle.Size = UDim2.fromOffset(90, 36)

local panel = Instance.new("ScrollingFrame")
panel.AnchorPoint = Vector2.new(1, 0.5)
panel.Position = UDim2.new(1, -10, 0.5, 20)
panel.Size = UDim2.fromOffset(230, 400)
panel.BackgroundColor3 = Color3.fromRGB(15, 15, 22)
panel.BackgroundTransparency = 0.1
panel.ScrollBarThickness = 6
panel.AutomaticCanvasSize = Enum.AutomaticSize.Y
panel.CanvasSize = UDim2.new()
panel.Visible = false
panel.Parent = gui
local list = Instance.new("UIListLayout")
list.Padding = UDim.new(0, 5)
list.SortOrder = Enum.SortOrder.LayoutOrder
list.Parent = panel
local padding = Instance.new("UIPadding")
padding.PaddingTop = UDim.new(0, 8)
padding.PaddingBottom = UDim.new(0, 8)
padding.PaddingLeft = UDim.new(0, 8)
padding.PaddingRight = UDim.new(0, 14)
padding.Parent = panel

toggle.MouseButton1Click:Connect(function()
	panel.Visible = not panel.Visible
end)

title("Monete", panel)
for _, amount in { 1000, 10000, 100000 } do
	button("+" .. amount, panel, Color3.fromRGB(60, 140, 80)).MouseButton1Click:Connect(function()
		testRemote:FireServer("coins", amount)
	end)
end

title("Veicolo", panel)
for level, vehicle in Config.VEHICLES do
	button(level .. " · " .. vehicle.id, panel).MouseButton1Click:Connect(function()
		testRemote:FireServer("vehicle", level)
	end)
end

title("Evento dal buco, subito", panel)
for _, kind in { "Creatura", "Gettone", "Tesoro", "Reperto" } do
	button(kind, panel, Color3.fromRGB(110, 80, 160)).MouseButton1Click:Connect(function()
		testRemote:FireServer("event", kind)
	end)
end
button("Togli Gettone d'Oro", panel, Color3.fromRGB(120, 90, 20)).MouseButton1Click:Connect(function()
	testRemote:FireServer("clear_gold")
end)

title("Output", panel)
local timing = button("Tempi [TEMPI]: " .. (if Config.DEBUG_TIMING then "ON" else "OFF"), panel, Color3.fromRGB(50, 100, 160))
timing.MouseButton1Click:Connect(function()
	testRemote:FireServer("timing")
end)
testRemote.OnClientEvent:Connect(function(what: string, on: boolean)
	if what == "timing" then
		timing.Text = "Tempi [TEMPI]: " .. (if on then "ON" else "OFF")
	end
end)

gui.Parent = player:WaitForChild("PlayerGui")
