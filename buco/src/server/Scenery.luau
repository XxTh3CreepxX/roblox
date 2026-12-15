-- Il mondo intorno al buco: luci e cielo all'ora d'oro, terreno con erba che si muove, sentieri,
-- il buco con pareti di roccia, anelli luminosi e un bagliore viola sul fondo, decorazioni
-- (alberi, fiori, lampioni, corde intorno al buco), la piazzetta di partenza con il chiosco
-- e il cartellone dei metri sopra il buco. Solo funzioni di Roblox: niente asset esterni.
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Config = require(ReplicatedStorage.Shared.Config)
local Style = require(ReplicatedStorage.Shared.Style)
local Models = require(script.Parent.Models)

local C = Style.colors
local make = Models.make
local vary = Models.vary

local Scenery = {}

local H = Config.HOLE_SIZE
local GROUND = 1200 -- lato del prato (più grande della zona di gioco: il mondo sembra continuare)
local PATH_WIDTH = 12
local PLAY_RADIUS = 335 -- oltre questo raggio iniziano bosco e montagne

local function setAll(instance: Instance, props: { [string]: any })
	for key, value in props do
		pcall(function()
			(instance :: any)[key] = value
		end)
	end
end

local function effect(className: string, name: string, props: { [string]: any }): Instance
	local existing = Lighting:FindFirstChild(name)
	if existing then
		existing:Destroy()
	end
	local e = Instance.new(className)
	e.Name = name
	setAll(e, props)
	e.Parent = Lighting
	return e
end

-- Luci, cielo, nuvole ----------------------------------------------------------------

local function buildLighting()
	setAll(Lighting, Style.lighting)
	-- Luci e ombre migliori. Con "Unified Lighting" Studio non mostra più Technology:
	-- al suo posto ci sono LightingStyle = Realistic e PrioritizeLightingQuality.
	-- Ogni tentativo è in pcall: se una proprietà non esiste o lo script non ha il permesso, si va avanti.
	pcall(function()
		(Lighting :: any).LightingStyle = (Enum :: any).LightingStyle.Realistic
	end)
	pcall(function()
		(Lighting :: any).PrioritizeLightingQuality = true
	end)
	pcall(function()
		(Lighting :: any).Technology = Enum.Technology.Future
	end)
	-- Tolgo gli effetti del modello Baseplate di Studio, se ci sono, per avere solo i nostri.
	for _, child in Lighting:GetChildren() do
		if child:IsA("Sky") or child:IsA("Atmosphere") or child:IsA("PostEffect") then
			child:Destroy()
		end
	end
	effect("Sky", "Cielo", { SunAngularSize = 16, MoonAngularSize = 9, StarCount = 3000, CelestialBodiesShown = true })
	effect("Atmosphere", "Aria", Style.atmosphere)
	effect("BloomEffect", "Bagliore", Style.bloom)
	effect("ColorCorrectionEffect", "Colori", Style.colorCorrection)
	effect("SunRaysEffect", "RaggiDiSole", Style.sunRays)
	effect("DepthOfFieldEffect", "Diorama", { FarIntensity = 0.12, FocusDistance = 80, InFocusRadius = 160, NearIntensity = 0 })

	local terrain = Workspace.Terrain
	local clouds = terrain:FindFirstChildOfClass("Clouds") or Instance.new("Clouds")
	setAll(clouds, Style.clouds)
	clouds.Parent = terrain
end

-- Terreno ------------------------------------------------------------------------

local function buildTerrain()
	local terrain = Workspace.Terrain
	terrain:SetMaterialColor(Enum.Material.Grass, C.grass)
	terrain:SetMaterialColor(Enum.Material.Ground, C.path)
	terrain:SetMaterialColor(Enum.Material.Basalt, Color3.fromRGB(58, 40, 78))
	terrain:SetMaterialColor(Enum.Material.Rock, C.rock)
	terrain:SetMaterialColor(Enum.Material.Snow, C.snow)
	terrain:SetMaterialColor(Enum.Material.Mud, C.dirt)
	pcall(function()
		(terrain :: any).Decoration = true -- ciuffi d'erba animati sul materiale Grass
	end)

	-- Prato: quattro lastre intorno al buco quadrato. La cima è a quota 0, come prima.
	local side = (GROUND - H) / 2
	local grass = Enum.Material.Grass
	terrain:FillBlock(CFrame.new(0, -4, H / 2 + side / 2), Vector3.new(GROUND, 8, side), grass)
	terrain:FillBlock(CFrame.new(0, -4, -(H / 2 + side / 2)), Vector3.new(GROUND, 8, side), grass)
	terrain:FillBlock(CFrame.new(H / 2 + side / 2, -4, 0), Vector3.new(side, 8, H), grass)
	terrain:FillBlock(CFrame.new(-(H / 2 + side / 2), -4, 0), Vector3.new(side, 8, H), grass)

	-- Pareti del buco: roccia scura violacea che scende nel buio.
	local D = Config.HOLE_WALL_DEPTH
	local basalt = Enum.Material.Basalt
	for _, s in { 1, -1 } do
		terrain:FillBlock(CFrame.new(0, -D / 2, s * (H / 2 + 4)), Vector3.new(H + 16, D, 8), basalt)
		terrain:FillBlock(CFrame.new(s * (H / 2 + 4), -D / 2, 0), Vector3.new(8, D, H + 16), basalt)
	end
	-- Un velo di fango sul bordo, dove la terra si sbriciola nel buco.
	for _, s in { 1, -1 } do
		terrain:FillBlock(CFrame.new(0, -2, s * (H / 2 + 6)), Vector3.new(H + 20, 4, 4), Enum.Material.Mud)
		terrain:FillBlock(CFrame.new(s * (H / 2 + 6), -2, 0), Vector3.new(4, 4, H + 20), Enum.Material.Mud)
	end

	-- Quattro sentieri di terra battuta che portano al buco (nord, sud, est, ovest).
	local length = PLAY_RADIUS - (H / 2 + 8)
	local mid = H / 2 + 8 + length / 2
	terrain:FillBlock(CFrame.new(0, -2, mid), Vector3.new(PATH_WIDTH, 4, length), Enum.Material.Ground)
	terrain:FillBlock(CFrame.new(0, -2, -mid), Vector3.new(PATH_WIDTH, 4, length), Enum.Material.Ground)
	terrain:FillBlock(CFrame.new(mid, -2, 0), Vector3.new(length, 4, PATH_WIDTH), Enum.Material.Ground)
	terrain:FillBlock(CFrame.new(-mid, -2, 0), Vector3.new(length, 4, PATH_WIDTH), Enum.Material.Ground)

	-- Colline e montagne lontane, con la neve in cima: fanno da cornice al mondo.
	for i = 1, 12 do
		local angle = (i / 12) * 2 * math.pi + (math.random() - 0.5) * 0.3
		local radius = 540 + math.random(0, 60)
		local size = 70 + math.random(0, 40)
		local center = Vector3.new(math.cos(angle) * radius, -size * 0.35, math.sin(angle) * radius)
		terrain:FillBall(center, size, Enum.Material.Rock)
		terrain:FillBall(center + Vector3.new(0, size * 0.62, 0), size * 0.42, Enum.Material.Snow)
		terrain:FillBall(center + Vector3.new(0, -size * 0.25, 0) - center.Unit * size * 0.55, size * 0.6, Enum.Material.Grass)
	end
end

-- Il buco ------------------------------------------------------------------------------

local function nonSolid(props: { [string]: any }): { [string]: any }
	props.Anchored = true
	props.CanCollide = false
	props.CanQuery = false
	props.CanTouch = false
	return props
end

local function buildHole(map: Model)
	local hole = Instance.new("Model")
	hole.Name = "Buco"

	-- Cordolo di pietra intorno al bordo, con una linea luminosa sul filo del vuoto.
	for _, s in { 1, -1 } do
		make("Part", { Name = "Cordolo", Anchored = true, Size = Vector3.new(H + 6, 0.8, 3), Position = Vector3.new(0, 0.4, s * (H / 2 + 1.5)), Color = C.stone, Material = Enum.Material.Cobblestone }, hole)
		make("Part", { Name = "Cordolo", Anchored = true, Size = Vector3.new(3, 0.8, H), Position = Vector3.new(s * (H / 2 + 1.5), 0.4, 0), Color = C.stone, Material = Enum.Material.Cobblestone }, hole)
		make("Part", nonSolid({ Name = "Filo", Size = Vector3.new(H, 0.25, 0.25), Position = Vector3.new(0, 0.7, s * H / 2), Color = C.ring, Material = Enum.Material.Neon, CastShadow = false }), hole)
		make("Part", nonSolid({ Name = "Filo", Size = Vector3.new(0.25, 0.25, H), Position = Vector3.new(s * H / 2, 0.7, 0), Color = C.ring, Material = Enum.Material.Neon, CastShadow = false }), hole)
	end

	-- Fermaruote di cemento a strisce gialle e nere appena fuori dal cordolo: fermano i veicoli
	-- (fai retromarcia finché il camion tocca), ma non le persone né gli oggetti lanciati o scaricati.
	local stops = Instance.new("Model")
	stops.Name = "Fermaruote"
	stops.Parent = hole
	local stopRadius = H / 2 + 1.8 -- sopra il cordolo: il cassone arriva quasi al filo del buco
	local stripeColors = { Color3.fromRGB(230, 180, 30), Color3.fromRGB(32, 32, 34) }
	for _, s in { 1, -1 } do
		for axis = 1, 2 do
			local length = H + 4.8
			local beam = make("Part", {
				Name = "Fermaruote",
				Anchored = true,
				Size = if axis == 1 then Vector3.new(length, 3.2, 1.2) else Vector3.new(1.2, 3.2, length),
				Position = if axis == 1 then Vector3.new(0, 1.6, s * stopRadius) else Vector3.new(s * stopRadius, 1.6, 0),
				Color = Color3.fromRGB(150, 148, 142),
				Material = Enum.Material.Concrete,
				CollisionGroup = "BucoFermaruote",
				CanQuery = false,
			}, stops)
			local _ = beam
			-- Strisce di vernice sul lato verso l'esterno.
			local count = math.floor(length / 2.4)
			for i = 0, count - 1 do
				local offset = -length / 2 + 1.2 + i * 2.4
				local pos = if axis == 1 then Vector3.new(offset, 1.8, s * (stopRadius + 0.61)) else Vector3.new(s * (stopRadius + 0.61), 1.8, offset)
				make("Part", nonSolid({
					Name = "Striscia",
					Size = if axis == 1 then Vector3.new(1.2, 2.2, 0.05) else Vector3.new(0.05, 2.2, 1.2),
					Position = pos,
					Color = stripeColors[i % 2 + 1],
					Material = Enum.Material.SmoothPlastic,
				}), stops)
			end
		end
	end

	-- Anelli luminosi sulle pareti, sempre più fitti e viola verso il fondo: il client li fa "respirare".
	local rings = Instance.new("Folder")
	rings.Name = "AnelliBuco"
	rings.Parent = hole
	local depths = { 6, 16, 28, 42, 58, 76, 96 }
	local inner = H / 2 - 0.9
	for i, depth in depths do
		local t = (i - 1) / (#depths - 1)
		local color = C.ring:Lerp(C.ringDeep, t)
		local props = { Color = color, Material = Enum.Material.Neon, Transparency = 0.1 + t * 0.5, CastShadow = false }
		for _, s in { 1, -1 } do
			local a = make("Part", nonSolid(table.clone(props)), rings)
			a.Name = "Anello"
			a.Size = Vector3.new(H - 2, 0.5, 0.4)
			a.Position = Vector3.new(0, -depth, s * inner)
			a:SetAttribute("Index", i)
			local b = make("Part", nonSolid(table.clone(props)), rings)
			b.Name = "Anello"
			b.Size = Vector3.new(0.4, 0.5, H - 2)
			b.Position = Vector3.new(s * inner, -depth, 0)
			b:SetAttribute("Index", i)
		end
	end

	-- Veli di buio: ogni velo scurisce quello che c'è sotto. Gli oggetti che cadono "affondano" nel nero.
	-- Il velo più in basso è sotto la cima del cumulo pieno (Fill): Fill lo spegne quando il cumulo lo supera.
	for i, depth in { 30, 75, 95 } do
		make("Part", nonSolid({ Name = "Buio", Size = Vector3.new(H + 2, 0.2, H + 2), Position = Vector3.new(0, -depth, 0), Color = C.abyss, Transparency = 0.6 - i * 0.07, CastShadow = false }), hole)
	end

	-- Fondo: bagliore viola, luce che sale sulle pareti e scintille che risalgono il buco.
	local bottom = make("Part", nonSolid({ Name = "Fondo", Size = Vector3.new(H + 2, 1, H + 2), Position = Vector3.new(0, -Config.HOLE_WALL_DEPTH + 2, 0), Color = Color3.fromRGB(120, 60, 230), Material = Enum.Material.Neon, CastShadow = false }), hole)
	make("SurfaceLight", { Face = Enum.NormalId.Top, Color = C.ringDeep, Range = 60, Angle = 120, Brightness = 4 }, bottom)
	local motes = make("Part", nonSolid({ Name = "Scintille", Size = Vector3.new(H - 6, 0.2, H - 6), Position = Vector3.new(0, -60, 0), Transparency = 1 }), hole)
	make("ParticleEmitter", {
		Name = "Scintille",
		Color = ColorSequence.new(C.ring, C.ringDeep),
		LightEmission = 1,
		LightInfluence = 0,
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 0) }),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(0.8, 0.4), NumberSequenceKeypoint.new(1, 1) }),
		Lifetime = NumberRange.new(3, 4.5),
		Rate = 30,
		Speed = NumberRange.new(10, 16),
		SpreadAngle = Vector2.new(12, 12),
		EmissionDirection = Enum.NormalId.Top,
		RotSpeed = NumberRange.new(-90, 90),
	}, motes)
	-- Un respiro di nebbia viola che sale piano dal fondo.
	make("ParticleEmitter", {
		Name = "Nebbia",
		Texture = "rbxasset://textures/particles/smoke_main.dds",
		Color = ColorSequence.new(C.abyssGlow),
		LightEmission = 0.4,
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 8), NumberSequenceKeypoint.new(1, 18) }),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.4, 0.75), NumberSequenceKeypoint.new(1, 1) }),
		Lifetime = NumberRange.new(5, 7),
		Rate = 4,
		Speed = NumberRange.new(5, 8),
		EmissionDirection = Enum.NormalId.Top,
		RotSpeed = NumberRange.new(-20, 20),
	}, motes)

	-- Paletti di legno con una corda gialla che pende tra uno e l'altro (non bloccano niente).
	local ropeRadius = H / 2 + 6
	local corners = {
		Vector3.new(-ropeRadius, 0, -ropeRadius),
		Vector3.new(ropeRadius, 0, -ropeRadius),
		Vector3.new(ropeRadius, 0, ropeRadius),
		Vector3.new(-ropeRadius, 0, ropeRadius),
	}
	local posts: { Attachment } = {}
	for c = 1, 4 do
		local a, b = corners[c], corners[c % 4 + 1]
		local steps = 5
		for k = 0, steps - 1 do
			local p = a:Lerp(b, k / steps)
			-- Niente paletti sui sentieri: lì si passa.
			if math.abs(p.X) < PATH_WIDTH / 2 + 1 or math.abs(p.Z) < PATH_WIDTH / 2 + 1 then
				table.insert(posts, false :: any)
				continue
			end
			local post = make("Part", nonSolid({ Name = "Paletto", Size = Vector3.new(0.6, 3.6, 0.6), Position = p + Vector3.new(0, 1.8, 0), Color = C.wood, Material = Enum.Material.Wood }), hole)
			make("Part", nonSolid({ Name = "Punta", Size = Vector3.new(0.7, 0.4, 0.7), Position = p + Vector3.new(0, 3.7, 0), Color = C.coral }), hole)
			local attachment = Instance.new("Attachment")
			attachment.Position = Vector3.new(0, 1.4, 0)
			-- Asse X verso il basso: con CurveSize la corda si incurva verso terra.
			attachment.CFrame = CFrame.fromMatrix(Vector3.new(0, 1.4, 0), Vector3.new(0, -1, 0), Vector3.new(1, 0, 0))
			attachment.Parent = post
			table.insert(posts, attachment)
		end
	end
	for i, a0 in posts do
		local a1 = posts[i % #posts + 1]
		if a0 and a1 then
			make("Beam", {
				Attachment0 = a0,
				Attachment1 = a1,
				Color = ColorSequence.new(C.hazard),
				Width0 = 0.3,
				Width1 = 0.3,
				CurveSize0 = 1.4,
				CurveSize1 = -1.4,
				Segments = 12,
				FaceCamera = true,
				LightInfluence = 1,
				Transparency = NumberSequence.new(0),
			}, a0)
		end
	end

	hole.Parent = map
end

-- Cartellone dei metri sopra il buco: numero grande, numero dello strato in un cerchio, barra di avanzamento.
-- Solo numeri e simboli: vale in ogni lingua.
local function buildCounter(map: Model): TextLabel
	local anchor = make("Part", nonSolid({ Name = "Contatore", Transparency = 1, Size = Vector3.one, Position = Vector3.new(0, 30, 0) }), map)
	local billboard = make("BillboardGui", { Size = UDim2.fromScale(46, 17), LightInfluence = 0, MaxDistance = 2000, AlwaysOnTop = false }, anchor)

	local badge = make("TextLabel", {
		Name = "Strato",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0),
		Size = UDim2.fromScale(0.2, 0.36),
		BackgroundColor3 = C.ink,
		TextColor3 = C.gold,
		Font = Style.font,
		TextScaled = true,
		Text = "1",
	}, billboard)
	make("UIAspectRatioConstraint", { AspectRatio = 1 }, badge)
	make("UICorner", { CornerRadius = UDim.new(1, 0) }, badge)
	make("UIStroke", { Thickness = 5, Color = C.gold, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, badge)
	make("UIPadding", { PaddingTop = UDim.new(0.15, 0), PaddingBottom = UDim.new(0.15, 0) }, badge)

	local label = make("TextLabel", {
		Name = "Metri",
		Position = UDim2.fromScale(0, 0.36),
		Size = UDim2.fromScale(1, 0.46),
		BackgroundTransparency = 1,
		TextScaled = true,
		Font = Style.font,
		TextColor3 = Color3.new(1, 1, 1),
		Text = "",
	}, billboard)
	make("UIStroke", { Thickness = 6, Color = C.ink }, label)
	make("UIGradient", { Color = ColorSequence.new(Color3.new(1, 1, 1), C.goldLight), Rotation = 90 }, label)

	local bar = make("Frame", {
		Name = "Barra",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0.86),
		Size = UDim2.fromScale(0.7, 0.11),
		BackgroundColor3 = C.ink,
	}, billboard)
	make("UICorner", { CornerRadius = UDim.new(1, 0) }, bar)
	make("UIStroke", { Thickness = 4, Color = C.ink }, bar)
	local fill = make("Frame", { Name = "Pieno", Size = UDim2.fromScale(0, 1), BackgroundColor3 = Color3.new(1, 1, 1) }, bar)
	make("UICorner", { CornerRadius = UDim.new(1, 0) }, fill)
	make("UIGradient", { Color = ColorSequence.new(C.mint, C.ring) }, fill)

	local function refresh()
		local layer = ReplicatedStorage:GetAttribute("HoleLayer") or 1
		local left = ReplicatedStorage:GetAttribute("HoleLeft") or 0
		local depth = ReplicatedStorage:GetAttribute("HoleDepth") or 1
		badge.Text = tostring(layer)
		fill.Size = UDim2.fromScale(math.clamp(1 - left / math.max(depth, 1), 0, 1), 1)
	end
	ReplicatedStorage:GetAttributeChangedSignal("HoleLayer"):Connect(refresh)
	ReplicatedStorage:GetAttributeChangedSignal("HoleLeft"):Connect(refresh)
	refresh()
	return label
end

-- Piazzetta di partenza, chiosco del negozio e decorazioni -----------------------------

local function buildPlaza(map: Model)
	local center = Config.SPAWN_POSITION
	local plaza = Instance.new("Model")
	plaza.Name = "Piazzetta"
	make("Part", { Name = "Selciato", Anchored = true, Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.4, 34, 34), CFrame = CFrame.new(center.X, 0.15, center.Z) * CFrame.Angles(0, 0, math.rad(90)), Color = C.stone, Material = Enum.Material.Cobblestone }, plaza)
	make("Part", { Name = "Bordo", Anchored = true, Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.3, 36, 36), CFrame = CFrame.new(center.X, 0.1, center.Z) * CFrame.Angles(0, 0, math.rad(90)), Color = C.rockDark, Material = Enum.Material.Cobblestone }, plaza)
	-- Mosaico al centro: un cerchio viola con un anello ciano, come il buco.
	make("Part", { Name = "Mosaico", Anchored = true, Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.45, 9, 9), CFrame = CFrame.new(center.X, 0.16, center.Z) * CFrame.Angles(0, 0, math.rad(90)), Color = C.ring, Material = Enum.Material.Neon }, plaza)
	make("Part", { Name = "Mosaico", Anchored = true, Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.5, 8, 8), CFrame = CFrame.new(center.X, 0.17, center.Z) * CFrame.Angles(0, 0, math.rad(90)), Color = C.abyss }, plaza)

	-- Chiosco del negozio, a destra di chi nasce: bancone, tendone a strisce, insegna.
	local kiosk = Instance.new("Model")
	kiosk.Name = "Chiosco"
	local base = CFrame.new(center.X + 13, 0, center.Z + 4) * CFrame.Angles(0, math.rad(90), 0) -- guarda verso la piazza
	local counter = make("Part", { Name = "Bancone", Anchored = true, Size = Vector3.new(9, 3.6, 3), CFrame = base * CFrame.new(0, 1.8, 0), Color = C.wood, Material = Enum.Material.WoodPlanks }, kiosk)
	make("Part", { Name = "Piano", Anchored = true, Size = Vector3.new(9.6, 0.4, 3.6), CFrame = base * CFrame.new(0, 3.8, 0), Color = C.cream }, kiosk)
	for _, x in { -4.3, 4.3 } do
		make("Part", { Name = "Palo", Anchored = true, Size = Vector3.new(0.5, 8, 0.5), CFrame = base * CFrame.new(x, 4, 1.2), Color = C.woodDark, Material = Enum.Material.Wood }, kiosk)
	end
	for i = 0, 7 do
		local color = if i % 2 == 0 then C.coral else C.cream
		make("Part", { Name = "Tendone", Anchored = true, Size = Vector3.new(1.2, 0.3, 4.6), CFrame = base * CFrame.new(-4.2 + i * 1.2, 7.6, -0.6) * CFrame.Angles(math.rad(-18), 0, 0), Color = color }, kiosk)
	end
	local sign = make("Part", { Name = "Insegna", Anchored = true, Size = Vector3.new(6, 2.2, 0.3), CFrame = base * CFrame.new(0, 9.4, 1.2), Color = C.ink }, kiosk)
	local surface = make("SurfaceGui", { Face = Enum.NormalId.Front, LightInfluence = 0, SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud, PixelsPerStud = 40 }, sign)
	make("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "🛒  🚜", TextScaled = true, Font = Style.font, TextColor3 = C.gold }, surface)
	local prompt = make("ProximityPrompt", { Name = "Negozio", ActionText = "Shop", ObjectText = "", KeyboardKeyCode = Enum.KeyCode.E, HoldDuration = 0, MaxActivationDistance = 12, RequiresLineOfSight = false }, counter)
	prompt:SetAttribute("Shop", true)
	kiosk.Parent = plaza

	plaza.Parent = map
end

local function onPath(p: Vector3, margin: number): boolean
	return math.abs(p.X) < PATH_WIDTH / 2 + margin or math.abs(p.Z) < PATH_WIDTH / 2 + margin
end

local function buildDecor(map: Model)
	local decor = Instance.new("Folder")
	decor.Name = "Decorazioni"
	decor.Parent = map

	-- Bosco che circonda la zona di gioco.
	for _ = 1, 170 do
		local angle = math.random() * 2 * math.pi
		local radius = PLAY_RADIUS + 12 + math.random() * 130
		local p = Vector3.new(math.cos(angle) * radius, 0, math.sin(angle) * radius)
		Models.tree(p, 0.9 + math.random() * 0.9, decor)
	end
	-- Qualche albero vicino alla piazzetta di partenza.
	local s = Config.SPAWN_POSITION
	for _, offset in { Vector3.new(-24, 0, -6), Vector3.new(-21, 0, 14), Vector3.new(26, 0, 18), Vector3.new(-30, 0, 4) } do
		Models.tree(Vector3.new(s.X, 0, s.Z) + offset, 1.1, decor)
	end

	-- Fiori e cespugli sparsi nel prato (non si toccano e non bloccano gli oggetti).
	for _ = 1, 260 do
		local angle = math.random() * 2 * math.pi
		local radius = H / 2 + 12 + math.random() * (PLAY_RADIUS - H / 2 - 12)
		local p = Vector3.new(math.cos(angle) * radius, 0.25, math.sin(angle) * radius)
		if not onPath(p, 1) then
			local size = 0.5 + math.random() * 0.4
			make("Part", nonSolid({ Name = "Fiore", Shape = Enum.PartType.Ball, Size = Vector3.new(size, size, size), Position = p, Color = Style.flowerColors[math.random(1, #Style.flowerColors)], CastShadow = false }), decor)
		end
	end
	for _ = 1, 50 do
		local angle = math.random() * 2 * math.pi
		local radius = H / 2 + 20 + math.random() * (PLAY_RADIUS - H / 2 - 20)
		local p = Vector3.new(math.cos(angle) * radius, 0.6, math.sin(angle) * radius)
		if not onPath(p, 3) then
			for k = 1, 2 do
				local d = 2.4 + math.random() * 1.4
				make("Part", nonSolid({ Name = "Cespuglio", Shape = Enum.PartType.Ball, Size = Vector3.new(d, d, d), Position = p + Vector3.new(k * 1.2, 0, (math.random() - 0.5) * 1.5), Color = vary(C.leafLight), Material = Enum.Material.LeafyGrass }), decor)
			end
		end
	end

	-- Lampioni lungo i sentieri, alternati a destra e a sinistra.
	for i, r in { 60, 110, 165, 225, 290 } do
		local side = if i % 2 == 0 then 1 else -1
		local o = (PATH_WIDTH / 2 + 2) * side
		Models.lamp(Vector3.new(o, 0, r), decor)
		Models.lamp(Vector3.new(-o, 0, -r), decor)
		Models.lamp(Vector3.new(r, 0, -o), decor)
		Models.lamp(Vector3.new(-r, 0, o), decor)
	end
end

-- Costruisce tutto e restituisce l'etichetta dei metri (la aggiorna Hole).
function Scenery.build(): TextLabel
	-- Il Baseplate del modello di Studio coprirebbe il buco: lo togliamo (solo durante il gioco).
	local baseplate = Workspace:FindFirstChild("Baseplate")
	if baseplate and baseplate:IsA("BasePart") then
		baseplate:Destroy()
	end

	buildLighting()
	buildTerrain()

	local map = Instance.new("Model")
	map.Name = "Mappa"
	buildHole(map)
	buildPlaza(map)
	buildDecor(map)
	local label = buildCounter(map)

	-- Punto di nascita al centro della piazzetta: invisibile, si vede il mosaico.
	local found = false
	for _, d in Workspace:GetDescendants() do
		if d:IsA("SpawnLocation") then
			d.Anchored = true
			d.CFrame = CFrame.new(Config.SPAWN_POSITION)
			d.Transparency = 1
			d.CanCollide = false
			for _, child in d:GetChildren() do
				if child:IsA("Decal") then
					child:Destroy()
				end
			end
			found = true
		end
	end
	if not found then
		make("SpawnLocation", { Anchored = true, Size = Vector3.new(12, 1, 12), Position = Config.SPAWN_POSITION, Duration = 0, Transparency = 1, CanCollide = false }, map)
	end

	map.Parent = Workspace
	return label
end

return Scenery
