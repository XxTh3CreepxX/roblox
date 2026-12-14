-- Interfaccia: contatore del buco, veicolo, avvisi, tasto Lancia, negozio (veicoli, Forza, rinascita),
-- Bacheca dei Reperti, timer del Gettone d'Oro, scossa della camera e suoni degli eventi dal buco.
-- Testi in italiano o inglese in base alla lingua del giocatore.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local LocalizationService = game:GetService("LocalizationService")
local ContextActionService = game:GetService("ContextActionService")
local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Texts = require(Shared:WaitForChild("Texts"))
local Progress = require(Shared:WaitForChild("Progress"))
local Style = require(Shared:WaitForChild("Style"))
local C = Style.colors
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

-- Gettone d'Oro attivo? Si usa l'ora del server, non quella del dispositivo.
local function goldLeft(): number
	return (player:GetAttribute("GoldUntil") or 0) - Workspace:GetServerTimeNow()
end

local function myCoins(): number
	local stats = player:FindFirstChild("leaderstats")
	local coins = stats and stats:FindFirstChild("Coins")
	return if coins then (coins :: IntValue).Value else 0
end

-- Elementi grafici -------------------------------------------------------------
-- Stile "cartone": pannelli scuri viola-inchiostro con bordo spesso, pulsanti colorati
-- con riflesso in alto che si schiacciano quando li premi, numeri in carattere tondo.

local gui = Instance.new("ScreenGui")
gui.Name = "BucoUI"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

-- Su schermi piccoli (telefono) tutta l'interfaccia si rimpicciolisce in proporzione.
local uiScale = Instance.new("UIScale")
uiScale.Parent = gui
local function rescale()
	local size = Workspace.CurrentCamera.ViewportSize
	uiScale.Scale = math.clamp(math.min(size.X / 1280, size.Y / 720), 0.55, 1.15)
end
Workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(rescale)
rescale()

local function tween(object: Instance, seconds: number, props: { [string]: any }, style: Enum.EasingStyle?)
	TweenService:Create(object, TweenInfo.new(seconds, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out), props):Play()
end

local function rounded(object: GuiObject, radius: number?)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius or Style.corner)
	corner.Parent = object
end

local function border(object: GuiObject, color: Color3?, thickness: number?)
	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Color = color or C.ink
	stroke.Thickness = thickness or Style.stroke
	stroke.Parent = object
end

-- Riflesso: la metà alta un po' più chiara, come un oggetto di plastica.
local function shine(object: GuiObject)
	local gradient = Instance.new("UIGradient")
	gradient.Rotation = 90
	gradient.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
		ColorSequenceKeypoint.new(0.5, Color3.new(1, 1, 1)),
		ColorSequenceKeypoint.new(0.51, Color3.fromRGB(215, 215, 225)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(190, 190, 205)),
	})
	gradient.Parent = object
end

local function label(props: { [string]: any }, parent: Instance): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundColor3 = C.ink
	l.BackgroundTransparency = 0.12
	l.TextColor3 = Color3.new(1, 1, 1)
	l.Font = Style.font
	l.TextScaled = true
	for key, value in props do
		(l :: any)[key] = value
	end
	rounded(l)
	if l.BackgroundTransparency < 1 then
		border(l, C.inkSoft)
		local padding = Instance.new("UIPadding")
		padding.PaddingTop = UDim.new(0, 5)
		padding.PaddingBottom = UDim.new(0, 5)
		padding.PaddingLeft = UDim.new(0, 10)
		padding.PaddingRight = UDim.new(0, 10)
		padding.Parent = l
	end
	l.Parent = parent
	return l
end

local function clickSound()
	local id = Config.SOUNDS.click
	if id and id ~= "" then
		local sound = Instance.new("Sound")
		sound.SoundId = id
		sound.Volume = 0.4
		sound.Parent = SoundService
		sound:Play()
		sound.Ended:Once(function()
			sound:Destroy()
		end)
	end
end

local function button(props: { [string]: any }, parent: Instance): TextButton
	local b = Instance.new("TextButton")
	b.BackgroundColor3 = Color3.fromRGB(52, 190, 110)
	b.TextColor3 = Color3.new(1, 1, 1)
	b.Font = Style.font
	b.TextScaled = true
	b.AutoButtonColor = false
	for key, value in props do
		(b :: any)[key] = value
	end
	rounded(b)
	border(b, C.ink)
	shine(b)
	local padding = Instance.new("UIPadding")
	padding.PaddingTop = UDim.new(0, 6)
	padding.PaddingBottom = UDim.new(0, 6)
	padding.PaddingLeft = UDim.new(0, 8)
	padding.PaddingRight = UDim.new(0, 8)
	padding.Parent = b
	local textStroke = Instance.new("UIStroke")
	textStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	textStroke.Color = C.ink
	textStroke.Thickness = 1.5
	textStroke.Transparency = 0.3
	textStroke.Parent = b
	-- Si gonfia sotto il mouse e si schiaccia quando lo premi.
	local scale = Instance.new("UIScale")
	scale.Parent = b
	b.MouseEnter:Connect(function()
		tween(scale, 0.12, { Scale = 1.05 })
	end)
	b.MouseLeave:Connect(function()
		tween(scale, 0.12, { Scale = 1 })
	end)
	b.MouseButton1Down:Connect(function()
		tween(scale, 0.06, { Scale = 0.92 })
	end)
	b.MouseButton1Up:Connect(function()
		tween(scale, 0.18, { Scale = 1 }, Enum.EasingStyle.Back)
	end)
	b.Activated:Connect(clickSound)
	b.Parent = parent
	return b
end

-- Pannello grande (negozio, Reperti): inchiostro con bordo dorato e titolo.
local function panel(frame: Frame)
	frame.BackgroundColor3 = C.ink
	frame.BackgroundTransparency = 0.04
	rounded(frame, 18)
	border(frame, C.gold, 4)
	local gradient = Instance.new("UIGradient")
	gradient.Rotation = 90
	gradient.Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(170, 160, 200))
	gradient.Parent = frame
end

-- Contatore in alto
local counter = label({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 10), Size = UDim2.fromOffset(420, 46), Text = "" }, gui)
-- Barra dello strato sotto il contatore: si riempie man mano che il buco si riempie.
local layerBar = Instance.new("Frame")
layerBar.AnchorPoint = Vector2.new(0.5, 0)
layerBar.Position = UDim2.new(0.5, 0, 0, 58)
layerBar.Size = UDim2.fromOffset(360, 12)
layerBar.BackgroundColor3 = C.ink
layerBar.Parent = gui
rounded(layerBar, 6)
border(layerBar, C.inkSoft, 2)
local layerFill = Instance.new("Frame")
layerFill.Size = UDim2.fromScale(0, 1)
layerFill.BackgroundColor3 = Color3.new(1, 1, 1)
layerFill.Parent = layerBar
rounded(layerFill, 6)
local fillGradient = Instance.new("UIGradient")
fillGradient.Color = ColorSequence.new(C.mint, C.ring)
fillGradient.Parent = layerFill

-- Avviso sotto il contatore
local banner = label({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 80), Size = UDim2.fromOffset(600, 46), Visible = false, Text = "", TextColor3 = C.goldLight }, gui)
local bannerScale = Instance.new("UIScale")
bannerScale.Parent = banner

-- Aiuto in basso
local hint = label({ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -20), Size = UDim2.fromOffset(540, 38), Text = T.pick_hint, Font = Style.fontBody, BackgroundTransparency = 0.3 }, gui)

-- Veicolo e tasto negozio a sinistra
-- Monete in grande, sopra il veicolo: fanno un saltello quando aumentano.
local coinsLabel = label({ AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 10, 0.5, -80), Size = UDim2.fromOffset(220, 48), Text = "🪙 0", TextColor3 = C.gold, TextXAlignment = Enum.TextXAlignment.Left }, gui)
local coinsScale = Instance.new("UIScale")
coinsScale.Parent = coinsLabel
local vehicleLabel = label({ AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 10, 0.5, -30), Size = UDim2.fromOffset(220, 36), Text = "", Font = Style.fontBody }, gui)
local shopButton = button({ AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 10, 0.5, 16), Size = UDim2.fromOffset(220, 48), BackgroundColor3 = C.coral, Text = "🚜  " .. T.shop }, gui)
local relicsButton = button({ AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 10, 0.5, 70), Size = UDim2.fromOffset(220, 48), BackgroundColor3 = C.plum, Text = "💎  " .. T.relics }, gui)
local multiplierLabel = label({ AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 10, 0.5, 118), Size = UDim2.fromOffset(220, 32), Text = "", TextColor3 = C.mint, Font = Style.fontBody }, gui)

-- Timer del Gettone d'Oro, sotto il contatore (solo quando è attivo)
local goldLabel = label({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 134), Size = UDim2.fromOffset(320, 34), BackgroundColor3 = Color3.fromRGB(120, 86, 10), TextColor3 = C.goldLight, Visible = false, Text = "" }, gui)
border(goldLabel, C.gold, 3)

-- Negozio
local shop = Instance.new("Frame")
shop.AnchorPoint = Vector2.new(0.5, 0.5)
shop.Position = UDim2.fromScale(0.5, 0.5)
local ROW = 84 -- altezza di una riga dei veicoli (con l'anteprima 3D)
local SHOP_EXTRA_Y = 70 + #Config.VEHICLES * ROW -- dove iniziano le righe Forza e Rinascita
shop.Size = UDim2.fromOffset(640, SHOP_EXTRA_Y + 2 * 58 + 10)
shop.Visible = false
shop.Parent = gui
panel(shop)
label({ Position = UDim2.fromOffset(14, 10), Size = UDim2.new(1, -140, 0, 38), BackgroundTransparency = 1, Text = T.shop_title, TextColor3 = C.gold, TextXAlignment = Enum.TextXAlignment.Left }, shop)
local closeButton = button({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 10), Size = UDim2.fromOffset(110, 38), BackgroundColor3 = Color3.fromRGB(220, 70, 70), Text = T.close }, shop)

-- Anteprima 3D che gira piano: una copia del veicolo vero (il server le mette in BucoAnteprime).
local previews: { { model: Model, center: CFrame } } = {}
local function preview(level: number, parent: GuiObject)
	local frame = Instance.new("ViewportFrame")
	frame.Position = UDim2.fromOffset(12, 0)
	frame.Size = UDim2.fromOffset(120, ROW - 8)
	frame.BackgroundColor3 = C.inkSoft
	frame.BackgroundTransparency = 0.2
	frame.Ambient = Color3.fromRGB(150, 140, 170)
	frame.LightColor = Color3.fromRGB(255, 236, 210)
	frame.LightDirection = Vector3.new(-1, -1.5, -0.6)
	rounded(frame, 10)
	frame.Parent = parent
	task.spawn(function()
		local folder = ReplicatedStorage:WaitForChild("BucoAnteprime", 30)
		local source = folder and folder:WaitForChild(tostring(level), 10)
		if not source then
			return
		end
		local model = (source :: Model):Clone()
		local center, size = model:GetBoundingBox()
		model.Parent = frame
		local camera = Instance.new("Camera")
		camera.FieldOfView = 30
		local radius = math.max(size.X, size.Y, size.Z) * 0.62
		local distance = radius / math.tan(math.rad(camera.FieldOfView / 2))
		camera.CFrame = CFrame.lookAt(center.Position + Vector3.new(distance * 0.75, distance * 0.45, -distance * 0.55), center.Position)
		camera.Parent = frame
		frame.CurrentCamera = camera
		table.insert(previews, { model = model, center = CFrame.new(center.Position) })
	end)
end

local rows = {}
for level, vehicle in Config.VEHICLES do
	local y = 60 + (level - 1) * ROW
	local holder = Instance.new("Frame")
	holder.BackgroundTransparency = 1
	holder.Position = UDim2.fromOffset(0, y)
	holder.Size = UDim2.new(1, 0, 0, ROW)
	holder.Parent = shop
	preview(level, holder)
	local name = label({ Position = UDim2.fromOffset(144, y + 8), Size = UDim2.fromOffset(240, 28), BackgroundTransparency = 1, Text = vehicleName(vehicle.id), TextXAlignment = Enum.TextXAlignment.Left }, shop)
	local carries = label({ Position = UDim2.fromOffset(144, y + 38), Size = UDim2.fromOffset(270, 22), BackgroundTransparency = 1, TextColor3 = Color3.fromRGB(180, 180, 190), Font = Enum.Font.Gotham, Text = string.format(T.carries, tierName(Config.TIERS[level].id)), TextXAlignment = Enum.TextXAlignment.Left }, shop)
	local buy = button({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, y + 16), Size = UDim2.fromOffset(180, 46), Text = "" }, shop)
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
board.Visible = false
board.Parent = gui
panel(board)
local boardTitle = label({ Position = UDim2.fromOffset(14, 10), Size = UDim2.new(1, -140, 0, 38), BackgroundTransparency = 1, Text = "", TextColor3 = C.gold, TextXAlignment = Enum.TextXAlignment.Left }, board)
local boardGold = label({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -130, 0, 14), Size = UDim2.fromOffset(240, 28), BackgroundTransparency = 1, TextColor3 = Color3.fromRGB(255, 210, 60), Font = Enum.Font.Gotham, Text = "", Visible = false }, board)
local boardClose = button({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 10), Size = UDim2.fromOffset(110, 38), BackgroundColor3 = Color3.fromRGB(220, 70, 70), Text = T.close }, board)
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

-- Le anteprime 3D girano piano mentre il negozio è aperto.
RunService.RenderStepped:Connect(function(dt)
	if not shop.Visible then
		return
	end
	local turn = CFrame.Angles(0, dt * 0.6, 0)
	for _, item in previews do
		item.model:PivotTo(item.center * turn * item.center:Inverse() * item.model:GetPivot())
	end
end)

-- Cartelli della vetrina 3D accanto alla piazzetta: nome e prezzo nella lingua del giocatore.
local signs: { SurfaceGui } = {}
local function addSign(d: Instance)
	if d:IsA("SurfaceGui") and d:GetAttribute("VehicleLevel") then
		table.insert(signs, d)
	end
end
for _, d in Workspace:GetDescendants() do
	addSign(d)
end
Workspace.DescendantAdded:Connect(addSign)

-- Aggiornamenti ----------------------------------------------------------------

local function refreshCounter()
	local layer = ReplicatedStorage:GetAttribute("HoleLayer") or 1
	local left = ReplicatedStorage:GetAttribute("HoleLeft") or 0
	counter.Text = string.format(T.counter, layer, left)
	local depth = ReplicatedStorage:GetAttribute("HoleDepth") or 1
	tween(layerFill, 0.3, { Size = UDim2.fromScale(math.clamp(1 - left / math.max(depth, 1), 0, 1), 1) })
end

local GREEN = Color3.fromRGB(60, 170, 90)
local GOLD = Color3.fromRGB(120, 100, 40)
local GREY = Color3.fromRGB(70, 70, 80)

local function refreshShop()
	local level = myVehicle()
	local coins = myCoins()
	local free = goldLeft() > 0
	coinsLabel.Text = "🪙 " .. tostring(coins)
	vehicleLabel.Text = string.format(T.vehicle, vehicleName(Config.VEHICLES[level].id))
	multiplierLabel.Text = string.format(T.multiplier, player:GetAttribute("Multiplier") or 1)

	local force = myForce()
	forceInfo.Text = string.format(T.force_level, force, Config.FORCE_LEVELS, force * Config.FORCE_RANGE_PER_LEVEL)
	if force >= Config.FORCE_LEVELS then
		forceBuy.Text = T.force_max
		forceBuy.BackgroundColor3 = GREY
	else
		local price = Progress.forcePrice(force + 1)
		forceBuy.Text = if free then T.free else string.format(T.buy, price)
		forceBuy.BackgroundColor3 = if free or coins >= price then GREEN else GOLD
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

	for _, sign in signs do
		local i = sign:GetAttribute("VehicleLevel")
		local vehicle = Config.VEHICLES[i]
		local text = sign:FindFirstChild("Testo") :: TextLabel?
		if vehicle and text then
			local state = if i <= level then T.owned elseif free then T.free else string.format(T.buy, vehicle.price)
			text.Text = vehicleName(vehicle.id) .. "\n" .. state
			text.TextColor3 = if i <= level then C.mint elseif free or coins >= vehicle.price then C.gold else Color3.fromRGB(200, 190, 210)
		end
	end

	for i, row in rows do
		local vehicle = Config.VEHICLES[i]
		if i <= level then
			row.buy.Text = T.owned
			row.buy.BackgroundColor3 = Color3.fromRGB(70, 70, 80)
		elseif i == level + 1 then
			row.buy.Text = if free then T.free else string.format(T.buy, vehicle.price)
			row.buy.BackgroundColor3 = if free or coins >= vehicle.price then Color3.fromRGB(60, 170, 90) else Color3.fromRGB(120, 100, 40)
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
	local golds = player:GetAttribute("GoldFound") or 0
	boardGold.Visible = golds > 0
	boardGold.Text = string.format(T.gold_count, golds)
end

-- Timer in alto: "Gettone d'Oro: 6 g 14 h" (sotto un giorno: ore e minuti).
local function refreshGold()
	local left = goldLeft()
	goldLabel.Visible = left > 0
	if left > 0 then
		local days = left // 86400
		local hours = (left % 86400) // 3600
		if days >= 1 then
			goldLabel.Text = string.format(T.gold_timer, days, hours)
		else
			goldLabel.Text = string.format(T.gold_timer_short, hours, (left % 3600) // 60)
		end
	end
end

-- Scossa della camera: sposta di poco la visuale per qualche decimo di secondo.
local shakeUntil, shakeStrength = 0, 0
local function shake(strength: number, seconds: number)
	shakeStrength = math.max(if os.clock() < shakeUntil then shakeStrength else 0, strength)
	shakeUntil = math.max(shakeUntil, os.clock() + seconds)
end
RunService.RenderStepped:Connect(function()
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return
	end
	local left = shakeUntil - os.clock()
	if left > 0 then
		local s = shakeStrength * math.min(1, left * 2)
		humanoid.CameraOffset = Vector3.new((math.random() - 0.5) * s, (math.random() - 0.5) * s, 0)
	elseif humanoid.CameraOffset ~= Vector3.zero then
		humanoid.CameraOffset = Vector3.zero
	end
end)

-- Suoni degli eventi: gli ID sono in Config.SOUNDS (vuoti = nessun suono).
local function playSound(name: string)
	local id = Config.SOUNDS[name]
	if not id or id == "" then
		return
	end
	local sound = Instance.new("Sound")
	sound.SoundId = id
	sound.Parent = SoundService
	sound:Play()
	sound.Ended:Once(function()
		sound:Destroy()
	end)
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
	elseif prompt:GetAttribute("Shop") then
		prompt.ActionText = T.shop
		prompt.ObjectText = ""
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
	bannerScale.Scale = 0.6
	tween(bannerScale, 0.35, { Scale = 1 }, Enum.EasingStyle.Back)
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
	elseif key == "rebirth_done" or key == "creature_hit" then
		text = string.format(text, a, b)
	elseif key == "creature_out" or key == "creature_reward" or key == "gold_found" or key == "gold_mine" then
		text = string.format(text, a)
	elseif key == "creature_drop" then
		text = string.format(text, tierName(a))
	end

	-- Effetti degli eventi dal buco.
	if key == "rumble" then
		shake(0.6, 1.2)
		playSound("rumble")
	elseif key == "creature_drop" then
		shake(0.8, 0.4)
	elseif key == "gold_found" then
		shake(1.2, 2)
		playSound("gold")
	end

	local long = key == "layer_done" or key == "relic_new" or key == "rebirth_done" or key == "relic_out"
		or key == "creature_out" or key == "gold_out" or key == "gold_found" or key == "gold_mine"
	showBanner(text, if long then 5 else 2.5)
end)

-- Il chiosco nella piazzetta apre il negozio.
game:GetService("ProximityPromptService").PromptTriggered:Connect(function(prompt: ProximityPrompt)
	if prompt:GetAttribute("Shop") then
		shop.Visible = true
		board.Visible = false
		refreshShop()
	end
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
player:GetAttributeChangedSignal("GoldFound"):Connect(refreshBoard)
player:GetAttributeChangedSignal("GoldUntil"):Connect(function()
	refreshGold()
	refreshShop()
end)

-- Il timer del Gettone scende da solo: lo aggiorniamo ogni 10 secondi (e il negozio quando scade).
task.spawn(function()
	local wasActive = goldLeft() > 0
	while true do
		task.wait(10)
		refreshGold()
		local active = goldLeft() > 0
		if active ~= wasActive then
			wasActive = active
			refreshShop()
		end
	end
end)

-- Le monete arrivano nella leaderstats: aggiorniamo i colori del negozio.
task.spawn(function()
	local stats = player:WaitForChild("leaderstats", 30)
	local coins = stats and stats:WaitForChild("Coins", 30)
	if coins then
		local coinValue = coins :: IntValue
		local last = coinValue.Value
		coinValue.Changed:Connect(function(value)
			if value > last then
				coinsScale.Scale = 1.18
				tween(coinsScale, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
			end
			last = value
			refreshShop()
		end)
	end
	refreshShop()
end)

refreshCounter()
refreshShop()
refreshBoard()
refreshGold()
refreshCarry()
localizeAll()
