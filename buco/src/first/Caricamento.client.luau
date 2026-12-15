-- Schermata di caricamento: titolo del gioco, barra che avanza mentre arrivano mappa, oggetti,
-- veicoli e personaggio, un consiglio sotto. Poi sfuma via. Gira subito (ReplicatedFirst).
local Players = game:GetService("Players")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")
local LocalizationService = game:GetService("LocalizationService")

local player = Players.LocalPlayer
local ok, locale = pcall(function()
	return LocalizationService.RobloxLocaleId
end)
local italian = ok and string.sub(locale, 1, 2) == "it"

local TEXT = if italian
	then {
		title = "RIEMPI IL BUCO",
		steps = { "Scavo il buco...", "Porto i sassi e i container...", "Parcheggio i veicoli...", "Arriva il tuo operaio..." },
		tips = {
			"I sassi si portano in braccio. Per il resto ti serve un veicolo.",
			"Con il Camion fai retromarcia fino al buco e premi F: il cassone si ribalta.",
			"La Gru solleva i massi giganti con la fune: portali sopra il buco e sganciali.",
			"Tasti 1-5: scegli il veicolo. B: negozio. R: Reperti.",
		},
	}
	else {
		title = "FILL THE HOLE",
		steps = { "Digging the hole...", "Bringing rocks and containers...", "Parking the vehicles...", "Your worker is coming..." },
		tips = {
			"You carry rocks in your arms. For everything else you need a vehicle.",
			"With the Truck, back up to the hole and press F: the bed tips over.",
			"The Crane lifts giant boulders with its rope: bring them over the hole and release.",
			"Keys 1-5: pick a vehicle. B: shop. R: relics.",
		},
	}

local gui = Instance.new("ScreenGui")
gui.Name = "BucoCaricamento"
gui.IgnoreGuiInset = true
gui.DisplayOrder = 100
gui.ResetOnSpawn = false

local back = Instance.new("Frame")
back.Size = UDim2.fromScale(1, 1)
back.BackgroundColor3 = Color3.fromRGB(14, 18, 28)
back.Parent = gui
local gradient = Instance.new("UIGradient")
gradient.Rotation = 90
gradient.Color = ColorSequence.new(Color3.fromRGB(34, 46, 70), Color3.fromRGB(8, 10, 16))
gradient.Parent = back

local function text(props: { [string]: any }): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.TextColor3 = Color3.new(1, 1, 1)
	l.TextScaled = true
	l.Font = Enum.Font.BuilderSansExtraBold
	for key, value in props do
		(l :: any)[key] = value
	end
	l.Parent = back
	return l
end

local title = text({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.4), Size = UDim2.fromScale(0.7, 0.13), Text = TEXT.title })
local status = text({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.58), Size = UDim2.fromScale(0.5, 0.035), Font = Enum.Font.BuilderSansBold, TextColor3 = Color3.fromRGB(170, 186, 210), Text = TEXT.steps[1] })
local tip = text({ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 0.92), Size = UDim2.fromScale(0.7, 0.03), Font = Enum.Font.BuilderSansBold, TextColor3 = Color3.fromRGB(130, 146, 170), Text = TEXT.tips[math.random(1, #TEXT.tips)] })

local barBack = Instance.new("Frame")
barBack.AnchorPoint = Vector2.new(0.5, 0)
barBack.Position = UDim2.fromScale(0.5, 0.53)
barBack.Size = UDim2.fromScale(0.42, 0.016)
barBack.BackgroundColor3 = Color3.fromRGB(40, 50, 70)
barBack.Parent = back
local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(1, 0)
corner.Parent = barBack
local fill = Instance.new("Frame")
fill.Size = UDim2.fromScale(0, 1)
fill.BackgroundColor3 = Color3.fromRGB(44, 122, 232)
fill.Parent = barBack
corner:Clone().Parent = fill

gui.Parent = player:WaitForChild("PlayerGui")
ReplicatedFirst:RemoveDefaultLoadingScreen()

local function progress(value: number, step: number)
	status.Text = TEXT.steps[math.clamp(step, 1, #TEXT.steps)]
	TweenService:Create(fill, TweenInfo.new(0.5, Enum.EasingStyle.Quad), { Size = UDim2.fromScale(value, 1) }):Play()
end

local started = os.clock()
progress(0.1, 1)
if not game:IsLoaded() then
	game.Loaded:Wait()
end
Workspace:WaitForChild("Mappa", 30)
progress(0.4, 2)
local objects = Workspace:WaitForChild("Oggetti", 30)
local waited = 0
while objects and #objects:GetChildren() < 20 and waited < 8 do
	waited += task.wait(0.2)
end
progress(0.7, 3)
ReplicatedStorage:WaitForChild("BucoAnteprime", 20)
progress(0.85, 4)
if not player.Character then
	player.CharacterAdded:Wait()
end
progress(1, 4)
-- Almeno un attimo, così il titolo si legge.
task.wait(math.max(0.6, 2.2 - (os.clock() - started)))

local fade = TweenInfo.new(0.8, Enum.EasingStyle.Quad)
TweenService:Create(back, fade, { BackgroundTransparency = 1 }):Play()
for _, l in { title, status, tip } do
	TweenService:Create(l, fade, { TextTransparency = 1 }):Play()
end
TweenService:Create(barBack, fade, { BackgroundTransparency = 1 }):Play()
TweenService:Create(fill, fade, { BackgroundTransparency = 1 }):Play()
task.wait(0.85)
gui:Destroy()
