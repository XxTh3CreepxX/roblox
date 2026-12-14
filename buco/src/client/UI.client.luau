-- Interfaccia: contatore del buco, veicolo, avvisi, tasto Lancia, negozio (veicoli, Forza, rinascita),
-- Bacheca dei Reperti.
-- Testi in italiano o inglese in base alla lingua del giocatore.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local LocalizationService = game:GetService("LocalizationService")
local ContextActionService = game:GetService("ContextActionService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Texts = require(Shared:WaitForChild("Texts"))
local Progress = require(Shared:WaitForChild("Progress"))
local remotes = ReplicatedStorage:WaitForChild("BucoRemotes")
local notifyRemote = remotes:WaitForChild("Notify") :: RemoteEvent
local throwRemote = remotes:WaitForChild("Throw") :: RemoteEvent
local buyRemote = remotes:WaitForChild("Buy") :: RemoteFunction
local buyForceRemote = remotes:WaitForChild("BuyForce") :: RemoteFunction
local rebirthRemote = remotes:WaitForChild("Rebirth") :: RemoteFunction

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

local function myForce(): number
	return player:GetAttribute("Force") or 0
end

local function myRebirths(): number
	return player:GetAttribute("Rebirths") or 0
end

local function myRelics(): { [string]: boolean }
	local owned = {}
	for id in string.gmatch(player:GetAttribute("Relics") or "", "[^,]+") do
		owned[id] = true
	end
	return owned
end

local function relicName(id: string): string
	return T["relic_" .. id] or id
end

local function rarityName(index: number): string
	local rarity = Config.RELIC_RARITIES[index]
	return if rarity then T["rar_" .. rarity.id] or rarity.id else ""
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
local relicsButton = button({ AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 10, 0.5, 64), Size = UDim2.fromOffset(220, 44), BackgroundColor3 = Color3.fromRGB(70, 110, 200), Text = T.relics }, gui)
local multiplierLabel = label({ AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 10, 0.5, 110), Size = UDim2.fromOffset(220, 30), Text = "" }, gui)

-- Negozio
local shop = Instance.new("Frame")
shop.AnchorPoint = Vector2.new(0.5, 0.5)
shop.Position = UDim2.fromScale(0.5, 0.5)
local SHOP_EXTRA_Y = 70 + #Config.VEHICLES * 58 -- dove iniziano le righe Forza e Rinascita
shop.Size = UDim2.fromOffset(520, SHOP_EXTRA_Y + 2 * 58 + 10)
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

-- Forza (riga dopo i veicoli)
label({ Position = UDim2.fromOffset(12, SHOP_EXTRA_Y), Size = UDim2.fromOffset(260, 26), BackgroundTransparency = 1, Text = T.force_title, TextXAlignment = Enum.TextXAlignment.Left }, shop)
local forceInfo = label({ Position = UDim2.fromOffset(12, SHOP_EXTRA_Y + 26), Size = UDim2.fromOffset(300, 22), BackgroundTransparency = 1, TextColor3 = Color3.fromRGB(180, 180, 190), Font = Enum.Font.Gotham, Text = "", TextXAlignment = Enum.TextXAlignment.Left }, shop)
local forceBuy = button({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, SHOP_EXTRA_Y + 4), Size = UDim2.fromOffset(180, 42), Text = "" }, shop)
forceBuy.MouseButton1Click:Connect(function()
	local level = myForce() + 1
	if level <= Config.FORCE_LEVELS then
		buyForceRemote:InvokeServer(level)
	end
end)

-- Rinascita (ultima riga)
local rebirthName = label({ Position = UDim2.fromOffset(12, SHOP_EXTRA_Y + 58), Size = UDim2.fromOffset(260, 26), BackgroundTransparency = 1, Text = "", TextXAlignment = Enum.TextXAlignment.Left }, shop)
label({ Position = UDim2.fromOffset(12, SHOP_EXTRA_Y + 84), Size = UDim2.fromOffset(300, 22), BackgroundTransparency = 1, TextColor3 = Color3.fromRGB(180, 180, 190), Font = Enum.Font.Gotham, Text = T.rebirth_desc, TextXAlignment = Enum.TextXAlignment.Left }, shop)
local rebirthButton = button({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, SHOP_EXTRA_Y + 62), Size = UDim2.fromOffset(180, 42), Text = "" }, shop)
rebirthButton.MouseButton1Click:Connect(function()
	if myVehicle() >= #Config.VEHICLES then
		rebirthRemote:InvokeServer()
	end
end)

-- Bacheca dei Reperti: 30 caselle, 6 per riga
local COLUMNS = 6
local board = Instance.new("Frame")
board.AnchorPoint = Vector2.new(0.5, 0.5)
board.Position = UDim2.fromScale(0.5, 0.5)
board.Size = UDim2.fromOffset(12 + COLUMNS * 112, 60 + math.ceil(#Config.RELICS / COLUMNS) * 66 + 6)
board.BackgroundColor3 = Color3.fromRGB(15, 15, 22)
board.BackgroundTransparency = 0.1
board.Visible = false
board.Parent = gui
rounded(board)
local boardTitle = label({ Position = UDim2.fromOffset(12, 10), Size = UDim2.new(1, -140, 0, 36), BackgroundTransparency = 1, Text = "", TextXAlignment = Enum.TextXAlignment.Left }, board)
local boardClose = button({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 10), Size = UDim2.fromOffset(110, 36), BackgroundColor3 = Color3.fromRGB(170, 60, 60), Text = T.close }, board)
local cells = {}
for i, relic in Config.RELICS do
	local column = (i - 1) % COLUMNS
	local row = (i - 1) // COLUMNS
	local cell = label({
		Position = UDim2.fromOffset(12 + column * 112, 56 + row * 66),
		Size = UDim2.fromOffset(104, 60),
		Font = Enum.Font.GothamBold,
		Text = "",
	}, board)
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 2
	stroke.Color = Config.RELIC_RARITIES[relic.rarity].color
	stroke.Parent = cell
	cells[i] = cell
end

gui.Parent = player:WaitForChild("PlayerGui")

-- Aggiornamenti ----------------------------------------------------------------

local function refreshCounter()
	local layer = ReplicatedStorage:GetAttribute("HoleLayer") or 1
	local left = ReplicatedStorage:GetAttribute("HoleLeft") or 0
	counter.Text = string.format(T.counter, layer, left)
end

local GREEN = Color3.fromRGB(60, 170, 90)
local GOLD = Color3.fromRGB(120, 100, 40)
local GREY = Color3.fromRGB(70, 70, 80)

local function refreshShop()
	local level = myVehicle()
	local coins = myCoins()
	vehicleLabel.Text = string.format(T.vehicle, vehicleName(Config.VEHICLES[level].id))
	multiplierLabel.Text = string.format(T.multiplier, player:GetAttribute("Multiplier") or 1)

	local force = myForce()
	forceInfo.Text = string.format(T.force_level, force, Config.FORCE_LEVELS, force * Config.FORCE_RANGE_PER_LEVEL)
	if force >= Config.FORCE_LEVELS then
		forceBuy.Text = T.force_max
		forceBuy.BackgroundColor3 = GREY
	else
		local price = Progress.forcePrice(force + 1)
		forceBuy.Text = string.format(T.buy, price)
		forceBuy.BackgroundColor3 = if coins >= price then GREEN else GOLD
	end

	local rebirths = myRebirths()
	local cost = Progress.rebirthCost(rebirths)
	rebirthName.Text = string.format(T.rebirth_title, rebirths)
	if level < #Config.VEHICLES then
		rebirthButton.Text = T.rebirth_locked
		rebirthButton.BackgroundColor3 = GREY
	else
		rebirthButton.Text = string.format(T.rebirth_button, cost)
		rebirthButton.BackgroundColor3 = if coins >= cost then Color3.fromRGB(200, 90, 200) else GOLD
	end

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

local function refreshBoard()
	local owned = myRelics()
	local count = 0
	for i, relic in Config.RELICS do
		local cell = cells[i]
		if owned[relic.id] then
			count += 1
			cell.Text = relicName(relic.id)
			cell.TextColor3 = Config.RELIC_RARITIES[relic.rarity].color
			cell.BackgroundTransparency = 0.1
		else
			cell.Text = T.unknown
			cell.TextColor3 = Color3.fromRGB(110, 110, 120)
			cell.BackgroundTransparency = 0.5
		end
	end
	boardTitle.Text = string.format(T.relics_title, count, #Config.RELICS)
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
	elseif key == "layer_done" or key == "chest" or key == "force_bought" then
		text = string.format(text, a)
	elseif key == "rebirth_need_vehicle" then
		text = string.format(text, vehicleName(a))
	elseif key == "relic_new" then
		text = string.format(text, rarityName(b), relicName(a))
	elseif key == "relic_dupe" then
		text = string.format(text, relicName(a), b)
	elseif key == "rebirth_done" then
		text = string.format(text, a, b)
	end
	local long = key == "layer_done" or key == "relic_new" or key == "rebirth_done" or key == "relic_out"
	showBanner(text, if long then 5 else 2.5)
end)

shopButton.MouseButton1Click:Connect(function()
	shop.Visible = not shop.Visible
	board.Visible = false
	refreshShop()
end)
closeButton.MouseButton1Click:Connect(function()
	shop.Visible = false
end)
relicsButton.MouseButton1Click:Connect(function()
	board.Visible = not board.Visible
	shop.Visible = false
	refreshBoard()
end)
boardClose.MouseButton1Click:Connect(function()
	board.Visible = false
end)

ReplicatedStorage:GetAttributeChangedSignal("HoleLeft"):Connect(refreshCounter)
ReplicatedStorage:GetAttributeChangedSignal("HoleLayer"):Connect(refreshCounter)
player:GetAttributeChangedSignal("Carrying"):Connect(refreshCarry)
player:GetAttributeChangedSignal("Vehicle"):Connect(function()
	refreshShop()
	localizeAll()
end)
player:GetAttributeChangedSignal("Force"):Connect(refreshShop)
player:GetAttributeChangedSignal("Rebirths"):Connect(refreshShop)
player:GetAttributeChangedSignal("Multiplier"):Connect(refreshShop)
player:GetAttributeChangedSignal("Relics"):Connect(refreshBoard)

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
refreshBoard()
refreshCarry()
localizeAll()
