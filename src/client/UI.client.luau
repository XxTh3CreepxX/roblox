-- Interfaccia: aiuto, timer giorno/notte, avvisi e regole notturne, in italiano o inglese.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local LocalizationService = game:GetService("LocalizationService")
local Workspace = game:GetService("Workspace")
local Texts = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Texts"))

local player = Players.LocalPlayer
local notifyRemote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Notify")

local ok, locale = pcall(function()
	return LocalizationService.RobloxLocaleId
end)
local T = if ok and string.sub(locale, 1, 2) == "it" then Texts.it else Texts.en

local gui = Instance.new("ScreenGui")
gui.Name = "GameUI"
gui.ResetOnSpawn = false

local function label(props: { [string]: any }, parent: Instance): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundColor3 = Color3.fromRGB(20, 20, 30)
	l.BackgroundTransparency = 0.3
	l.TextColor3 = Color3.new(1, 1, 1)
	l.Font = Enum.Font.GothamBold
	l.TextScaled = true
	for key, value in props do
		(l :: any)[key] = value
	end
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = l
	l.Parent = parent
	return l
end

-- Aiuto in basso
label({ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -20), Size = UDim2.fromOffset(420, 40), Text = T.hint }, gui)

-- Timer in alto
local timer = label({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 10), Size = UDim2.fromOffset(200, 36), Text = "" }, gui)

-- Avviso al centro
local banner = label({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 60), Size = UDim2.fromOffset(520, 44), Visible = false, Text = "" }, gui)

-- Pannello regole
local rules = Instance.new("Frame")
rules.AnchorPoint = Vector2.new(0.5, 0.5)
rules.Position = UDim2.fromScale(0.5, 0.45)
rules.Size = UDim2.fromOffset(520, 190)
rules.BackgroundColor3 = Color3.fromRGB(10, 10, 15)
rules.BackgroundTransparency = 0.15
rules.Visible = false
rules.Parent = gui
local rulesCorner = Instance.new("UICorner")
rulesCorner.CornerRadius = UDim.new(0, 10)
rulesCorner.Parent = rules
label({ Position = UDim2.fromOffset(10, 10), Size = UDim2.new(1, -20, 0, 40), BackgroundTransparency = 1, TextColor3 = Color3.fromRGB(255, 80, 80), Text = T.rules_title }, rules)
label({ Position = UDim2.fromOffset(10, 65), Size = UDim2.new(1, -20, 0, 50), BackgroundTransparency = 1, Text = T.rule_plate }, rules)
label({ Position = UDim2.fromOffset(10, 125), Size = UDim2.new(1, -20, 0, 50), BackgroundTransparency = 1, Text = T.rule_lights }, rules)

gui.Parent = player:WaitForChild("PlayerGui")

local bannerToken = 0
local function showBanner(text: string, seconds: number)
	bannerToken += 1
	local token = bannerToken
	banner.Text = text
	banner.Visible = true
	task.delay(seconds, function()
		if token == bannerToken then
			banner.Visible = false
		end
	end)
end

local rulesToken = 0
local function showRules(seconds: number)
	rulesToken += 1
	local token = rulesToken
	rules.Visible = true
	task.delay(seconds, function()
		if token == rulesToken then
			rules.Visible = false
		end
	end)
end

notifyRemote.OnClientEvent:Connect(function(key: string)
	local text = T[key]
	if not text then
		return
	end
	if key == "night_start" then
		showRules(10)
	end
	showBanner(text, 3)
end)

-- Chi entra di notte vede subito le regole.
if ReplicatedStorage:GetAttribute("Phase") == "Night" then
	showRules(10)
end

-- Aggiorna il timer due volte al secondo.
while true do
	local phase = ReplicatedStorage:GetAttribute("Phase")
	local endsAt = ReplicatedStorage:GetAttribute("PhaseEndsAt")
	if phase and endsAt then
		local left = math.max(0, math.floor(endsAt - Workspace:GetServerTimeNow()))
		local name = if phase == "Night" then T.night else T.day
		timer.Text = string.format("%s %d:%02d", name, left // 60, left % 60)
		timer.TextColor3 = if phase == "Night" then Color3.fromRGB(150, 170, 255) else Color3.fromRGB(255, 220, 120)
	end
	task.wait(0.5)
end
