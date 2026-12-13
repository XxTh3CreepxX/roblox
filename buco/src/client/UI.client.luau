-- Interfaccia: contatore del buco, veicolo, avvisi, tasto Lancia, negozio veicoli.
-- Testi in italiano o inglese in base alla lingua del giocatore.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local LocalizationService = game:GetService("LocalizationService")
local ContextActionService = game:GetService("ContextActionService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Texts = require(Shared:WaitForChild("Texts"))
local remotes = ReplicatedStorage:WaitForChild("BucoRemotes")
local notifyRemote = remotes:WaitForChild("Notify") :: RemoteEvent
local throwRemote = remotes:WaitForChild("Throw") :: RemoteEvent
local buyRemote = remotes:WaitForChild("Buy") :: RemoteFunction

local player = Players.LocalPlayer

local ok, locale = pcall(function()
	return LocalizationService.RobloxLocaleId
end)
local T = if ok and string.sub(locale, 1, 2) == "it" then Texts.it else Texts.en

local function tierName(id: string): string
	return T["tier_" .. id] or id
end

local function vehicleName(id: string): string
	return T["veh_" .. id] or id
end

local function myVehicle(): number
	return player:GetAttribute("Vehicle") or 1
end

local function myCoins(): number
	local stats = player:FindFirstChild("leaderstats")
	local coins = stats and stats:FindFirstChild("Coins")
	return if coins then (coins :: IntValue).Value else 0
end

-- Elementi grafici -------------------------------------------------------------

local gui = Instance.new("ScreenGui")
gui.Name = "BucoUI"
gui.ResetOnSpawn = false

local function rounded(object: GuiObject)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = object
end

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
	rounded(l)
	l.Parent = parent
	return l
end

local function button(props: { [string]: any }, parent: Instance): TextButton
	local b = Instance.new("TextButton")
	b.BackgroundColor3 = Color3.fromRGB(60, 170, 90)
	b.TextColor3 = Color3.new(1, 1, 1)
	b.Font = Enum.Font.GothamBold
	b.TextScaled = true
	b.AutoButtonColor = true
	for key, value in props do
		(b :: any)[key] = value
	end
	rounded(b)
	b.Parent = parent
	return b
end

-- Contatore in alto
local counter = label({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 10), Size = UDim2.fromOffset(360, 40), Text = "" }, gui)

-- Avviso sotto il contatore
local banner = label({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 60), Size = UDim2.fromOffset(560, 40), Visible = false, Text = "" }, gui)

-- Aiuto in basso
local hint = label({ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -20), Size = UDim2.fromOffset(520, 36), Text = T.pick_hint }, gui)

-- Veicolo e tasto negozio a sinistra
local vehicleLabel = label({ AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 10, 0.5, -30), Size = UDim2.fromOffset(220, 34), Text = "" }, gui)
local shopButton = button({ AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 10, 0.5, 14), Size = UDim2.fromOffset(220, 44), Text = T.shop }, gui)

-- Negozio
local shop = Instance.new("Frame")
shop.AnchorPoint = Vector2.new(0.5, 0.5)
shop.Position = UDim2.fromScale(0.5, 0.5)
shop.Size = UDim2.fromOffset(520, 80 + #Config.VEHICLES * 58)
shop.BackgroundColor3 = Color3.fromRGB(15, 15, 22)
shop.BackgroundTransparency = 0.1
shop.Visible = false
shop.Parent = gui
rounded(shop)
label({ Position = UDim2.fromOffset(12, 10), Size = UDim2.new(1, -140, 0, 36), BackgroundTransparency = 1, Text = T.shop_title, TextXAlignment = Enum.TextXAlignment.Left }, shop)
local closeButton = button({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 10), Size = UDim2.fromOffset(110, 36), BackgroundColor3 = Color3.fromRGB(170, 60, 60), Text = T.close }, shop)

local rows = {}
for level, vehicle in Config.VEHICLES do
	local y = 60 + (level - 1) * 58
	local name = label({ Position = UDim2.fromOffset(12, y), Size = UDim2.fromOffset(200, 26), BackgroundTransparency = 1, Text = vehicleName(vehicle.id), TextXAlignment = Enum.TextXAlignment.Left }, shop)
	local carries = label({ Position = UDim2.fromOffset(12, y + 26), Size = UDim2.fromOffset(300, 22), BackgroundTransparency = 1, TextColor3 = Color3.fromRGB(180, 180, 190), Font = Enum.Font.Gotham, Text = string.format(T.carries, tierName(Config.TIERS[level].id)), TextXAlignment = Enum.TextXAlignment.Left }, shop)
	local buy = button({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, y + 4), Size = UDim2.fromOffset(180, 42), Text = "" }, shop)
	buy.MouseButton1Click:Connect(function()
		if level == myVehicle() + 1 then
			buyRemote:InvokeServer(level)
		end
	end)
	rows[level] = { name = name, carries = carries, buy = buy }
end

gui.Parent = player:WaitForChild("PlayerGui")

-- Aggiornamenti ----------------------------------------------------------------

local function refreshCounter()
	local layer = ReplicatedStorage:GetAttribute("HoleLayer") or 1
	local left = ReplicatedStorage:GetAttribute("HoleLeft") or 0
	counter.Text = string.format(T.counter, layer, left)
end

local function refreshShop()
	local level = myVehicle()
	local coins = myCoins()
	vehicleLabel.Text = string.format(T.vehicle, vehicleName(Config.VEHICLES[level].id))
	for i, row in rows do
		local vehicle = Config.VEHICLES[i]
		if i <= level then
			row.buy.Text = T.owned
			row.buy.BackgroundColor3 = Color3.fromRGB(70, 70, 80)
		elseif i == level + 1 then
			row.buy.Text = string.format(T.buy, vehicle.price)
			row.buy.BackgroundColor3 = if coins >= vehicle.price then Color3.fromRGB(60, 170, 90) else Color3.fromRGB(120, 100, 40)
		else
			row.buy.Text = T.locked
			row.buy.BackgroundColor3 = Color3.fromRGB(50, 50, 60)
		end
	end
end

-- I testi dei ProximityPrompt arrivano dal server in inglese: qui li traduciamo
-- e diciamo subito se ti serve un veicolo più grande.
local function localizePrompt(prompt: ProximityPrompt)
	local tierIndex = prompt:GetAttribute("Tier")
	if tierIndex then
		local tier = Config.TIERS[tierIndex]
		prompt.ActionText = T.pickup
		if myVehicle() >= tier.vehicle then
			prompt.ObjectText = tierName(tier.id)
		else
			prompt.ObjectText = string.format(T.needs, tierName(tier.id), vehicleName(Config.VEHICLES[tier.vehicle].id))
		end
	elseif prompt:GetAttribute("Chest") then
		prompt.ActionText = T.open
		prompt.ObjectText = T.treasure
	end
end

local function localizeAll()
	for _, d in Workspace:GetDescendants() do
		if d:IsA("ProximityPrompt") then
			localizePrompt(d)
		end
	end
end

Workspace.DescendantAdded:Connect(function(d)
	if d:IsA("ProximityPrompt") then
		task.defer(localizePrompt, d)
	end
end)

-- Tasto Lancia: F sulla tastiera, R2 sul controller, un pulsante sullo schermo del telefono.
local function onThrow(_name: string, state: Enum.UserInputState)
	if state == Enum.UserInputState.Begin then
		throwRemote:FireServer()
	end
	return Enum.ContextActionResult.Sink
end

local function refreshCarry()
	local carrying = player:GetAttribute("Carrying")
	if carrying then
		ContextActionService:BindAction("BucoThrow", onThrow, true, Enum.KeyCode.F, Enum.KeyCode.ButtonR2)
		ContextActionService:SetTitle("BucoThrow", T.throw)
		hint.Text = string.format(T.carry_hint, tierName(carrying))
	else
		ContextActionService:UnbindAction("BucoThrow")
		hint.Text = T.pick_hint
	end
end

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

notifyRemote.OnClientEvent:Connect(function(key: string, a: any, b: any)
	local text = T[key]
	if not text then
		return
	end
	if key == "need_vehicle" or key == "bought" then
		text = string.format(text, vehicleName(a))
	elseif key == "filled" then
		text = string.format(text, a, b)
	elseif key == "layer_done" or key == "chest" then
		text = string.format(text, a)
	end
	showBanner(text, if key == "layer_done" then 5 else 2.5)
end)

shopButton.MouseButton1Click:Connect(function()
	shop.Visible = not shop.Visible
	refreshShop()
end)
closeButton.MouseButton1Click:Connect(function()
	shop.Visible = false
end)

ReplicatedStorage:GetAttributeChangedSignal("HoleLeft"):Connect(refreshCounter)
ReplicatedStorage:GetAttributeChangedSignal("HoleLayer"):Connect(refreshCounter)
player:GetAttributeChangedSignal("Carrying"):Connect(refreshCarry)
player:GetAttributeChangedSignal("Vehicle"):Connect(function()
	refreshShop()
	localizeAll()
end)

-- Le monete arrivano nella leaderstats: aggiorniamo i colori del negozio.
task.spawn(function()
	local stats = player:WaitForChild("leaderstats", 30)
	local coins = stats and stats:WaitForChild("Coins", 30)
	if coins then
		(coins :: IntValue).Changed:Connect(refreshShop)
	end
	refreshShop()
end)

refreshCounter()
refreshShop()
refreshCarry()
localizeAll()
