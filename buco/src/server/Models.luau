-- Modelli del gioco, costruiti dal codice con parti di Roblox (nessun asset esterno, nessuna licenza
-- da controllare). Stile "giocattolo low-poly": forme semplici, colori pieni, piccoli dettagli.
--
-- Sostituzione con modelli importati (per esempio Kenney CC0 con "Importa 3D" di Studio):
-- metti in ServerStorage una cartella "Modelli" con dentro un Model che si chiama come l'oggetto
-- (Sasso, Barile, Auto, Casa, Montagna, Tesoro, GettoneOro, Carriola, Pickup, Camion, GruGigante).
-- Se c'è, il gioco usa una sua copia al posto di quello fatto dal codice. Vedi PROVA_STUDIO.md.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Style = require(ReplicatedStorage.Shared.Style)

local C = Style.colors
local Models = {}

local function make(className: string, props: { [string]: any }, parent: Instance?): any
	local p = Instance.new(className)
	if p:IsA("BasePart") then
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.Material = Enum.Material.SmoothPlastic
	end
	for key, value in props do
		(p :: any)[key] = value
	end
	p.Parent = parent
	return p
end
Models.make = make

local function pick<T>(list: { T }): T
	return list[math.random(1, #list)]
end

-- Un colore un po' più chiaro o più scuro, per non avere due oggetti identici.
local function vary(color: Color3, amount: number?): Color3
	local a = amount or 0.08
	local t = (math.random() * 2 - 1) * a
	return if t > 0 then color:Lerp(Color3.new(1, 1, 1), t) else color:Lerp(Color3.new(0, 0, 0), -t)
end
Models.vary = vary

local UPRIGHT = CFrame.Angles(0, 0, math.rad(90)) -- un cilindro (asse X) messo in piedi

local function cylinder(props: { [string]: any }, parent: Instance, cf: CFrame): BasePart
	props.Shape = Enum.PartType.Cylinder
	local p = make("Part", props, parent)
	p.CFrame = cf
	return p
end

local function block(props: { [string]: any }, parent: Instance, cf: CFrame?): BasePart
	local p = make("Part", props, parent)
	if cf then
		p.CFrame = cf
	end
	return p
end

local function wedge(props: { [string]: any }, parent: Instance, cf: CFrame): BasePart
	local p = make("WedgePart", props, parent)
	p.CFrame = cf
	return p
end

-- Ruota: pneumatico scuro con cerchione chiaro (asse X, quindi gira nel verso giusto).
local function wheel(parent: Instance, position: Vector3, diameter: number, width: number, hub: Color3?)
	cylinder({ Name = "Ruota", Size = Vector3.new(width, diameter, diameter), Color = C.ink }, parent, CFrame.new(position))
	cylinder({ Name = "Cerchione", Size = Vector3.new(width + 0.1, diameter * 0.5, diameter * 0.5), Color = hub or C.cream }, parent, CFrame.new(position))
end

-- Sostituto importato in ServerStorage.Modelli, se c'è.
local function override(name: string): Model?
	local folder = ServerStorage:FindFirstChild("Modelli")
	local source = folder and folder:FindFirstChild(name)
	if not source or not source:IsA("Model") then
		return nil
	end
	local copy = source:Clone()
	-- Niente script nei modelli importati: li togliamo per sicurezza.
	for _, d in copy:GetDescendants() do
		if d:IsA("LuaSourceContainer") then
			d:Destroy()
		end
	end
	if not copy.PrimaryPart then
		local biggest, volume = nil, 0
		for _, d in copy:GetDescendants() do
			if d:IsA("BasePart") and d.Size.X * d.Size.Y * d.Size.Z > volume then
				biggest, volume = d, d.Size.X * d.Size.Y * d.Size.Z
			end
		end
		copy.PrimaryPart = biggest
	end
	for _, d in copy:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = false
		end
	end
	return if copy.PrimaryPart then copy else nil
end

-- Oggetti da buttare -----------------------------------------------------------
-- Ogni costruttore crea le parti intorno all'origine (davanti = -Z) e restituisce la parte principale.

local builders = {}

-- Masso low-poly: tre blocchi ruotati che si compenetrano, con un po' di muschio in cima.
builders.Rock = function(_tier, model)
	local s = 1.7 + math.random() * 0.8 -- un sasso che una persona riesce a portare in braccio
	local body = block({ Name = "Corpo", Size = Vector3.new(s, s * 0.78, s * 1.1), Color = vary(C.rock), Material = Enum.Material.Slate }, model,
		CFrame.Angles(math.rad(math.random(-8, 8)), math.rad(math.random(0, 90)), math.rad(math.random(-8, 8))))
	for i = 1, 2 do
		local k = 0.55 + math.random() * 0.2
		block({ Name = "Scheggia", Size = Vector3.new(s * k, s * k * 0.8, s * k), Color = vary(if i == 1 then C.rockDark else C.rock), Material = Enum.Material.Slate }, model,
			CFrame.new((math.random() - 0.5) * s * 0.5, -s * 0.12, (math.random() - 0.5) * s * 0.5) * CFrame.Angles(math.rad(math.random(0, 40)), math.rad(math.random(0, 90)), math.rad(math.random(0, 40))))
	end
	if math.random() < 0.6 then
		block({ Name = "Muschio", Size = Vector3.new(s * 0.62, 0.35, s * 0.6), Color = vary(C.leafLight), Material = Enum.Material.Grass }, model, body.CFrame * CFrame.new(0, s * 0.39, 0))
	end
	return body
end

-- Bidone colorato con anelli in rilievo, fascia chiara e tappo.
builders.Barrel = function(_tier, model)
	local color = vary(pick(Style.barrelColors), 0.05)
	local body = cylinder({ Name = "Corpo", Size = Vector3.new(5, 3.5, 3.5), Color = color, Reflectance = 0.05 }, model, UPRIGHT)
	cylinder({ Name = "Fascia", Size = Vector3.new(1.3, 3.56, 3.56), Color = C.cream }, model, UPRIGHT)
	cylinder({ Name = "Simbolo", Size = Vector3.new(0.5, 3.6, 3.6), Color = C.ink }, model, UPRIGHT)
	for _, y in { -1.9, 1.9 } do
		cylinder({ Name = "Anello", Size = Vector3.new(0.3, 3.75, 3.75), Color = vary(color, 0.15) }, model, CFrame.new(0, y, 0) * UPRIGHT)
	end
	cylinder({ Name = "Coperchio", Size = Vector3.new(0.15, 3.2, 3.2), Color = color:Lerp(Color3.new(0, 0, 0), 0.25) }, model, CFrame.new(0, 2.55, 0) * UPRIGHT)
	cylinder({ Name = "Tappo", Size = Vector3.new(0.4, 0.7, 0.7), Color = C.ink }, model, CFrame.new(0.9, 2.7, 0.4) * UPRIGHT)
	return body
end

-- Utilitaria da cartone: cabina con vetri, parabrezza inclinati, fari, paraurti, ruote con cerchioni.
builders.Car = function(_tier, model)
	local paint = vary(pick(Style.carColors), 0.04)
	local trim = paint:Lerp(Color3.new(0, 0, 0), 0.35)
	local glass = { Color = Color3.fromRGB(70, 110, 150), Material = Enum.Material.Glass, Transparency = 0.25, Reflectance = 0.2 }
	local body = block({ Name = "Corpo", Size = Vector3.new(7, 2.2, 14), Color = paint }, model)
	block({ Name = "Fiancata", Size = Vector3.new(7.1, 0.4, 14.1), Position = Vector3.new(0, -0.6, 0), Color = trim }, model)
	-- Cabina: vetri laterali, montanti e tetto.
	block({ Name = "Vetri", Size = Vector3.new(6.3, 2.1, 5.2), Position = Vector3.new(0, 2.15, 0.6), Color = glass.Color, Material = glass.Material, Transparency = glass.Transparency, Reflectance = glass.Reflectance }, model)
	for _, x in { -3.05, 3.05 } do
		for _, z in { -1.95, 3.15 } do
			block({ Name = "Montante", Size = Vector3.new(0.4, 2.1, 0.4), Position = Vector3.new(x, 2.15, z), Color = paint }, model)
		end
	end
	block({ Name = "Tetto", Size = Vector3.new(6.6, 0.45, 5.6), Position = Vector3.new(0, 3.42, 0.6), Color = paint }, model)
	-- Parabrezza (la faccia inclinata del cuneo guarda avanti) e lunotto.
	wedge({ Name = "Parabrezza", Size = Vector3.new(6.3, 2.1, 1.8), Color = glass.Color, Material = glass.Material, Transparency = glass.Transparency, Reflectance = glass.Reflectance }, model, CFrame.new(0, 2.15, -2.85))
	wedge({ Name = "Lunotto", Size = Vector3.new(6.3, 2.1, 1.4), Color = glass.Color, Material = glass.Material, Transparency = glass.Transparency, Reflectance = glass.Reflectance }, model, CFrame.new(0, 2.15, 4.1) * CFrame.Angles(0, math.pi, 0))
	-- Muso: fari, griglia, paraurti; dietro: luci rosse.
	for _, x in { -2.5, 2.5 } do
		block({ Name = "Faro", Size = Vector3.new(1.3, 0.8, 0.2), Position = Vector3.new(x, 0.3, -7.05), Color = C.goldLight, Material = Enum.Material.Neon }, model)
		block({ Name = "Stop", Size = Vector3.new(1.2, 0.6, 0.2), Position = Vector3.new(x, 0.4, 7.05), Color = C.coral, Material = Enum.Material.Neon }, model)
	end
	block({ Name = "Griglia", Size = Vector3.new(2.6, 0.7, 0.2), Position = Vector3.new(0, 0.2, -7.05), Color = C.ink }, model)
	for _, z in { -7.25, 7.25 } do
		block({ Name = "Paraurti", Size = Vector3.new(7.3, 0.6, 0.5), Position = Vector3.new(0, -0.7, z), Color = C.cream }, model)
	end
	for _, x in { -3.5, 3.5 } do
		block({ Name = "Specchietto", Size = Vector3.new(0.6, 0.5, 0.3), Position = Vector3.new(x * 1.06, 1.6, -2.3), Color = paint }, model)
		for _, z in { -4.4, 4.4 } do
			wheel(model, Vector3.new(x, -1.1, z), 2.8, 1.1)
		end
	end
	return body
end

-- Casetta: tetto a due falde con sporgenza, camino, porta con pomello, finestre con cornice e fioriere.
builders.House = function(_tier, model)
	local wall = vary(pick(Style.houseWalls), 0.04)
	local roofColor = vary(pick(Style.houseRoofs), 0.05)
	local body = block({ Name = "Corpo", Size = Vector3.new(14, 10, 12), Color = wall }, model)
	block({ Name = "Zoccolo", Size = Vector3.new(14.3, 1.2, 12.3), Position = Vector3.new(0, -4.4, 0), Color = C.stone, Material = Enum.Material.Cobblestone }, model)
	-- Falde: due cunei lunghi lungo X, alti al centro.
	wedge({ Name = "Tetto", Size = Vector3.new(15.4, 5.5, 7), Color = roofColor, Material = Enum.Material.Slate }, model, CFrame.new(0, 7.75, -3.5))
	wedge({ Name = "Tetto", Size = Vector3.new(15.4, 5.5, 7), Color = roofColor, Material = Enum.Material.Slate }, model, CFrame.new(0, 7.75, 3.5) * CFrame.Angles(0, math.pi, 0))
	block({ Name = "Colmo", Size = Vector3.new(15.6, 0.5, 0.8), Position = Vector3.new(0, 10.5, 0), Color = roofColor:Lerp(Color3.new(0, 0, 0), 0.3) }, model)
	block({ Name = "Camino", Size = Vector3.new(1.6, 4, 1.6), Position = Vector3.new(4.2, 9.5, 2.2), Color = C.coral:Lerp(C.dirt, 0.5), Material = Enum.Material.Brick }, model)
	block({ Name = "Camino", Size = Vector3.new(2, 0.5, 2), Position = Vector3.new(4.2, 11.6, 2.2), Color = C.ink }, model)
	-- Porta e gradino (davanti = -Z).
	block({ Name = "Porta", Size = Vector3.new(3, 5.2, 0.3), Position = Vector3.new(0, -1.9, -6.1), Color = C.woodDark, Material = Enum.Material.Wood }, model)
	block({ Name = "Cornice", Size = Vector3.new(3.6, 0.5, 0.35), Position = Vector3.new(0, 0.9, -6.1), Color = C.cream }, model)
	make("Part", { Name = "Pomello", Shape = Enum.PartType.Ball, Size = Vector3.new(0.45, 0.45, 0.45), Position = Vector3.new(1, -2, -6.35), Color = C.gold, Material = Enum.Material.Metal }, model)
	block({ Name = "Gradino", Size = Vector3.new(4.2, 0.6, 1.4), Position = Vector3.new(0, -4.7, -6.8), Color = C.stone, Material = Enum.Material.Cobblestone }, model)
	-- Finestre davanti e sui lati, con fioriera davanti.
	local function window(cf: CFrame, flowers: boolean)
		block({ Name = "Cornice", Size = Vector3.new(3, 3, 0.3), Color = C.cream }, model, cf)
		block({ Name = "Finestra", Size = Vector3.new(2.4, 2.4, 0.4), Color = Color3.fromRGB(150, 205, 255), Material = Enum.Material.Glass, Transparency = 0.15, Reflectance = 0.25 }, model, cf)
		block({ Name = "Croce", Size = Vector3.new(2.4, 0.2, 0.45), Color = C.cream }, model, cf)
		block({ Name = "Croce", Size = Vector3.new(0.2, 2.4, 0.45), Color = C.cream }, model, cf)
		if flowers then
			block({ Name = "Fioriera", Size = Vector3.new(3, 0.6, 0.8), Color = C.wood, Material = Enum.Material.Wood }, model, cf * CFrame.new(0, -1.8, -0.4))
			for i = -1, 1 do
				make("Part", { Name = "Fiore", Shape = Enum.PartType.Ball, Size = Vector3.new(0.7, 0.7, 0.7), Color = pick(Style.flowerColors) }, model).CFrame = cf * CFrame.new(i * 0.9, -1.3, -0.4)
			end
		end
	end
	window(CFrame.new(-4.3, 1, -6.1), true)
	window(CFrame.new(4.3, 1, -6.1), true)
	window(CFrame.new(-7.05, 1, 0) * CFrame.Angles(0, math.rad(90), 0), false)
	window(CFrame.new(7.05, 1, 0) * CFrame.Angles(0, math.rad(-90), 0), false)
	return body
end

-- Montagnola low-poly: gradoni ruotati di roccia, cappello di neve e due abeti in miniatura.
builders.Mountain = function(_tier, model)
	local rock = vary(C.rock, 0.05)
	local base = block({ Name = "Corpo", Size = Vector3.new(26, 8, 26), Color = vary(C.grass, 0.05), Material = Enum.Material.Grass }, model)
	block({ Name = "Roccia", Size = Vector3.new(21, 8, 21), Color = rock, Material = Enum.Material.Rock }, model, CFrame.new(0.5, 6.5, -0.5) * CFrame.Angles(math.rad(3), math.rad(25), 0))
	block({ Name = "Roccia", Size = Vector3.new(15, 7, 15), Color = vary(C.rockDark, 0.05), Material = Enum.Material.Rock }, model, CFrame.new(-0.5, 12.5, 0.5) * CFrame.Angles(0, math.rad(55), math.rad(3)))
	block({ Name = "Neve", Size = Vector3.new(15.6, 1.6, 15.6), Color = C.snow, Material = Enum.Material.Snow }, model, CFrame.new(-0.5, 15.6, 0.5) * CFrame.Angles(0, math.rad(55), math.rad(3)))
	block({ Name = "Neve", Size = Vector3.new(8.5, 6, 8.5), Color = C.snow, Material = Enum.Material.Snow }, model, CFrame.new(0, 18.5, 0) * CFrame.Angles(0, math.rad(15), 0))
	-- Abeti sul prato della base.
	for _, corner in { Vector3.new(-10.5, 0, -10.5), Vector3.new(10.5, 0, 10.5), Vector3.new(-10.5, 0, 9.5) } do
		block({ Name = "Tronco", Size = Vector3.new(0.8, 2, 0.8), Position = corner + Vector3.new(0, 5, 0), Color = C.woodDark, Material = Enum.Material.Wood }, model)
		make("Part", { Name = "Chioma", Shape = Enum.PartType.Ball, Size = Vector3.new(3.2, 3.2, 3.2), Position = corner + Vector3.new(0, 7.2, 0), Color = vary(C.leaf), Material = Enum.Material.LeafyGrass }, model)
	end
	return base
end

-- Crea il modello di un oggetto: prima cerca un sostituto in ServerStorage.Modelli, poi lo costruisce.
function Models.object(tier: any): (Model, BasePart)
	local model = override(tier.id)
	if model then
		return model, model.PrimaryPart :: BasePart
	end
	model = Instance.new("Model")
	local primary = builders[tier.shape](tier, model)
	model.PrimaryPart = primary
	return model, primary
end

-- Tesori ------------------------------------------------------------------------

-- Forziere con coperchio bombato, bande e serratura. golden = Gettone d'Oro.
function Models.chest(golden: boolean): (Model, BasePart)
	local model = override(if golden then "GettoneOro" else "Tesoro")
	if model then
		return model, model.PrimaryPart :: BasePart
	end
	model = Instance.new("Model")
	local s = if golden then 1.25 else 1
	local woodColor = if golden then C.gold else C.wood
	local bandColor = if golden then C.goldLight else C.gold
	local mat = if golden then Enum.Material.Foil else Enum.Material.Wood
	local box = block({ Name = "Corpo", Size = Vector3.new(4, 2.4, 3) * s, Color = woodColor, Material = mat, Reflectance = if golden then 0.25 else 0 }, model)
	cylinder({ Name = "Coperchio", Size = Vector3.new(4, 3, 3) * s, Color = if golden then C.goldLight else woodColor:Lerp(Color3.new(1, 1, 1), 0.08), Material = if golden then Enum.Material.Neon else mat }, model, CFrame.new(0, 1.2 * s, 0))
	for _, x in { -1.45, 1.45 } do
		block({ Name = "Banda", Size = Vector3.new(0.45, 2.5, 3.1) * s, Position = Vector3.new(x, 0, 0) * s, Color = bandColor, Material = Enum.Material.Metal }, model)
		cylinder({ Name = "Banda", Size = Vector3.new(0.45, 3.1, 3.1) * s, Color = bandColor, Material = Enum.Material.Metal }, model, CFrame.new(Vector3.new(x, 1.2, 0) * s))
	end
	block({ Name = "Serratura", Size = Vector3.new(0.9, 1.1, 0.3) * s, Position = Vector3.new(0, 0.9, -1.6) * s, Color = bandColor, Material = Enum.Material.Metal }, model)
	block({ Name = "Toppa", Size = Vector3.new(0.25, 0.45, 0.32) * s, Position = Vector3.new(0, 0.85, -1.62) * s, Color = C.ink }, model)
	model.PrimaryPart = box
	return model, box
end

-- Reperto: una gemma luminosa dentro una bolla di energia. relic è la parte da toccare.
function Models.relic(): BasePart
	local relic = make("Part", {
		Name = "Reperto",
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(3.2, 3.2, 3.2),
		Color = C.ring,
		Material = Enum.Material.ForceField,
	}, nil)
	relic.CFrame = CFrame.new(0, -30, 0)
	local gem = make("Part", {
		Name = "Gemma",
		Size = Vector3.new(1.5, 1.5, 1.5),
		Color = C.ring:Lerp(Color3.new(1, 1, 1), 0.3),
		Material = Enum.Material.Neon,
		Massless = true,
		CanCollide = false,
		CanTouch = false,
		CanQuery = false,
	}, relic)
	gem.CFrame = relic.CFrame * CFrame.Angles(math.rad(45), math.rad(35), 0)
	make("WeldConstraint", { Part0 = relic, Part1 = gem }, gem)
	return relic
end

-- Decorazioni --------------------------------------------------------------------

-- Albero tondo da cartone (qualcuno con le foglie d'autunno). position = base del tronco.
function Models.tree(position: Vector3, scale: number, parent: Instance)
	local tree = Instance.new("Model")
	tree.Name = "Albero"
	local autumn = math.random() < 0.15
	local h = 6 * scale
	block({ Name = "Tronco", Anchored = true, Size = Vector3.new(1.4, h, 1.4) * Vector3.new(scale, 1, scale), Position = position + Vector3.new(0, h / 2, 0), Color = C.woodDark, Material = Enum.Material.Wood }, tree)
	local leaf = if autumn then C.leafAutumn else C.leaf
	for i, offset in { Vector3.new(0, h + 2.4 * scale, 0), Vector3.new(1.8, h + 0.8 * scale, 0.6) * Vector3.new(scale, 1, scale), Vector3.new(-1.4, h + 1.2 * scale, -1) * Vector3.new(scale, 1, scale) } do
		local d = (if i == 1 then 7 else 5) * scale
		make("Part", { Name = "Chioma", Anchored = true, Shape = Enum.PartType.Ball, Size = Vector3.new(d, d, d), Position = position + offset, Color = vary(if i == 1 then leaf else leaf:Lerp(C.leafLight, 0.4)), Material = Enum.Material.LeafyGrass }, tree)
	end
	tree.Parent = parent
end

-- Lampione con lanterna calda (si accende da solo: è sempre il tramonto).
function Models.lamp(position: Vector3, parent: Instance)
	local lamp = Instance.new("Model")
	lamp.Name = "Lampione"
	block({ Name = "Palo", Anchored = true, CanCollide = false, Size = Vector3.new(0.5, 9, 0.5), Color = C.ink }, lamp, CFrame.new(position + Vector3.new(0, 4.5, 0)))
	local lantern = block({ Name = "Lanterna", Anchored = true, CanCollide = false, Size = Vector3.new(1.3, 1.6, 1.3), Color = C.goldLight, Material = Enum.Material.Neon }, lamp, CFrame.new(position + Vector3.new(0, 9.6, 0)))
	block({ Name = "Cappello", Anchored = true, CanCollide = false, Size = Vector3.new(1.9, 0.4, 1.9), Color = C.ink }, lamp, CFrame.new(position + Vector3.new(0, 10.6, 0)))
	make("PointLight", { Color = Color3.fromRGB(255, 196, 120), Range = 20, Brightness = 1.3, Shadows = false }, lantern)
	lamp.Parent = parent
end

-- Veicoli visibili -------------------------------------------------------------------
-- Costruiti con l'origine sul terreno, davanti = -Z. Sono solo grafica (niente collisioni, niente peso),
-- saldati al personaggio da Vehicles. Ogni veicolo dice come si usa:
--   attributo "Posa": "spingi" (Carriola: il giocatore cammina dietro e tiene le stanghe)
--                     "guida" (motore: il giocatore siede sulla parte "Sedile" e guida)
--   Attachment "Carico" (Modo "pianale"): l'oggetto si appoggia lì sopra (cassone, vasca)
--   Attachment "Gancio" (Modo "gancio"): l'oggetto resta appeso al cavo sotto quel punto
--   attributo "Ruota" su una parte = raggio: il client la fa girare quando il veicolo si muove.

local vehicleBuilders = {}

local function rolling(part: BasePart, radius: number)
	part:SetAttribute("Ruota", radius)
end

-- Ruota che gira: pneumatico, cerchione e bulloni nello stesso gruppo (asse X).
local function rollingWheel(parent: Instance, position: Vector3, diameter: number, width: number, hub: Color3?)
	local tyre = cylinder({ Name = "Ruota", Size = Vector3.new(width, diameter, diameter), Color = C.ink, Material = Enum.Material.Rubber }, parent, CFrame.new(position))
	local rim = cylinder({ Name = "Cerchione", Size = Vector3.new(width + 0.1, diameter * 0.55, diameter * 0.55), Color = hub or C.cream, Material = Enum.Material.Metal }, parent, CFrame.new(position))
	-- Un raggio scuro sul cerchione: così si vede che la ruota gira.
	local spoke = block({ Name = "Raggio", Size = Vector3.new(width + 0.15, diameter * 0.5, diameter * 0.12), Color = C.inkSoft }, parent, CFrame.new(position))
	rolling(tyre, diameter / 2)
	rolling(rim, diameter / 2)
	rolling(spoke, diameter / 2)
end

local function point(parent: BasePart, name: string, worldPosition: Vector3, mode: string)
	local a = Instance.new("Attachment")
	a.Name = name
	a.Position = parent.CFrame:PointToObjectSpace(worldPosition)
	a:SetAttribute("Modo", mode)
	a.Parent = parent
	return a
end

local GLASS = { Color = Color3.fromRGB(70, 110, 150), Material = Enum.Material.Glass, Transparency = 0.45, Reflectance = 0.2 }
local function glass(name: string, size: Vector3, parent: Instance, cf: CFrame): BasePart
	return block({ Name = name, Size = size, Color = GLASS.Color, Material = GLASS.Material, Transparency = GLASS.Transparency, Reflectance = GLASS.Reflectance }, parent, cf)
end

-- Sedile con schienale e volante davanti. seatTop = altezza del cuscino.
local function seat(model: Model, z: number, seatTop: number, wheelZ: number)
	block({ Name = "Sedile", Size = Vector3.new(2.6, 0.5, 2.2), Color = C.inkSoft, Material = Enum.Material.Fabric }, model, CFrame.new(0, seatTop - 0.25, z))
	block({ Name = "Schienale", Size = Vector3.new(2.6, 2.4, 0.5), Color = C.inkSoft, Material = Enum.Material.Fabric }, model, CFrame.new(0, seatTop + 1.1, z + 1.2) * CFrame.Angles(math.rad(-10), 0, 0))
	cylinder({ Name = "Volante", Size = Vector3.new(0.25, 1.6, 1.6), Color = C.ink }, model, CFrame.new(0, seatTop + 1.4, wheelZ) * CFrame.Angles(0, math.rad(90), 0) * CFrame.Angles(0, 0, math.rad(-30)))
	block({ Name = "Piantone", Size = Vector3.new(0.2, 0.2, 1.4), Color = C.ink }, model, CFrame.new(0, seatTop + 0.9, wheelZ - 0.5) * CFrame.Angles(math.rad(30), 0, 0))
	model:SetAttribute("Posa", "guida")
	model:SetAttribute("SedileY", seatTop)
	model:SetAttribute("SedileZ", z)
end

vehicleBuilders.Carriola = function(model: Model)
	local paint = C.coral
	local dz = -1 -- la carriola sta davanti al giocatore, che la spinge dalle stanghe
	local tray = block({ Name = "Fondo", Size = Vector3.new(3, 0.3, 3.4), Position = Vector3.new(0, 1.9, -3.7 + dz), Color = paint, Material = Enum.Material.Metal }, model)
	for _, x in { -1, 1 } do
		block({ Name = "Sponda", Size = Vector3.new(0.3, 1.4, 3.4), Color = paint, Material = Enum.Material.Metal }, model, CFrame.new(x * 1.65, 2.55, -3.7 + dz) * CFrame.Angles(0, 0, math.rad(-x * 14)))
		block({ Name = "Manico", Size = Vector3.new(0.3, 0.3, 3.6), Color = C.wood, Material = Enum.Material.Wood }, model, CFrame.new(x * 1.1, 2.3, -1.6 + dz) * CFrame.Angles(math.rad(-10), 0, 0))
		block({ Name = "Impugnatura", Size = Vector3.new(0.4, 0.4, 0.7), Color = C.ink, Material = Enum.Material.Rubber }, model, CFrame.new(x * 1.1, 2.62, 0.05 + dz) * CFrame.Angles(math.rad(-10), 0, 0))
		block({ Name = "Piedino", Size = Vector3.new(0.3, 1.6, 0.3), Position = Vector3.new(x * 1.1, 1, -2.4 + dz), Color = C.ink }, model)
	end
	block({ Name = "Sponda", Size = Vector3.new(3.6, 1.4, 0.3), Color = paint, Material = Enum.Material.Metal }, model, CFrame.new(0, 2.55, -5.5 + dz) * CFrame.Angles(math.rad(14), 0, 0))
	block({ Name = "Sponda", Size = Vector3.new(3.6, 1.4, 0.3), Color = paint, Material = Enum.Material.Metal }, model, CFrame.new(0, 2.55, -1.9 + dz) * CFrame.Angles(math.rad(-14), 0, 0))
	rollingWheel(model, Vector3.new(0, 0.95, -5.6 + dz), 1.9, 0.7)
	point(tray, "Carico", Vector3.new(0, 2.05, -3.7 + dz), "pianale")
	model:SetAttribute("Posa", "spingi")
end

vehicleBuilders.Pickup = function(model: Model)
	local paint = C.sky
	local dark = paint:Lerp(Color3.new(0, 0, 0), 0.35)
	local frame = block({ Name = "Telaio", Size = Vector3.new(7.4, 1.4, 15), Position = Vector3.new(0, 1.9, 0), Color = paint, Material = Enum.Material.Metal }, model)
	block({ Name = "Fascia", Size = Vector3.new(7.5, 0.4, 15.1), Position = Vector3.new(0, 1.3, 0), Color = dark }, model)
	for _, x in { -1, 1 } do
		block({ Name = "Fiancata", Size = Vector3.new(0.5, 1.9, 15), Position = Vector3.new(x * 3.45, 3.5, 0), Color = paint, Material = Enum.Material.Metal }, model)
		block({ Name = "Faro", Size = Vector3.new(1.3, 0.8, 0.2), Position = Vector3.new(x * 2.6, 3.4, -7.6), Color = C.goldLight, Material = Enum.Material.Neon }, model)
		block({ Name = "Stop", Size = Vector3.new(0.9, 0.7, 0.2), Position = Vector3.new(x * 3, 3.4, 7.55), Color = C.coral, Material = Enum.Material.Neon }, model)
		for _, z in { -5, 4.4 } do
			rollingWheel(model, Vector3.new(x * 3.75, 1.6, z), 3.2, 1.3)
		end
	end
	block({ Name = "Cofano", Size = Vector3.new(7.4, 1.8, 4.4), Position = Vector3.new(0, 3.5, -5.4), Color = paint, Material = Enum.Material.Metal }, model)
	block({ Name = "Griglia", Size = Vector3.new(4, 1, 0.2), Position = Vector3.new(0, 3.3, -7.65), Color = C.ink }, model)
	block({ Name = "Paraurti", Size = Vector3.new(7.8, 0.7, 0.6), Position = Vector3.new(0, 2.1, -7.8), Color = C.cream, Material = Enum.Material.Metal }, model)
	glass("Parabrezza", Vector3.new(6.6, 2.2, 0.25), model, CFrame.new(0, 5.4, -3.1) * CFrame.Angles(math.rad(-18), 0, 0))
	block({ Name = "Rollbar", Size = Vector3.new(7, 0.5, 0.5), Position = Vector3.new(0, 6, 1.8), Color = C.ink, Material = Enum.Material.Metal }, model)
	for _, x in { -3.2, 3.2 } do
		block({ Name = "Rollbar", Size = Vector3.new(0.5, 2.2, 0.5), Position = Vector3.new(x, 5, 1.8), Color = C.ink, Material = Enum.Material.Metal }, model)
	end
	-- Cassone dietro alla cabina: pavimento del telaio, sponda posteriore.
	block({ Name = "Sponda", Size = Vector3.new(7.4, 1.9, 0.4), Position = Vector3.new(0, 3.5, 7.3), Color = paint, Material = Enum.Material.Metal }, model)
	block({ Name = "Paratia", Size = Vector3.new(6.4, 1.9, 0.3), Position = Vector3.new(0, 3.5, 2.1), Color = dark, Material = Enum.Material.Metal }, model)
	seat(model, -0.6, 4, -2.3)
	point(frame, "Carico", Vector3.new(0, 2.6, 4.7), "pianale")
end

vehicleBuilders.Camion = function(model: Model)
	local paint = C.hazard
	block({ Name = "Telaio", Size = Vector3.new(8.6, 1.4, 20), Position = Vector3.new(0, 2.4, 0.5), Color = C.inkSoft, Material = Enum.Material.Metal }, model)
	-- Cabina vuota dentro: pavimento, tetto, parete dietro, cruscotto, vetri e portiere.
	block({ Name = "Tetto", Size = Vector3.new(8.6, 0.4, 4.8), Position = Vector3.new(0, 7, -6.9), Color = paint, Material = Enum.Material.Metal }, model)
	block({ Name = "Retro", Size = Vector3.new(8.6, 3.8, 0.4), Position = Vector3.new(0, 5, -4.7), Color = paint, Material = Enum.Material.Metal }, model)
	block({ Name = "Cruscotto", Size = Vector3.new(8.6, 1.6, 0.6), Position = Vector3.new(0, 3.9, -9), Color = paint, Material = Enum.Material.Metal }, model)
	glass("Parabrezza", Vector3.new(8.2, 2.2, 0.2), model, CFrame.new(0, 5.8, -9.05))
	for _, x in { -1, 1 } do
		block({ Name = "Portiera", Size = Vector3.new(0.4, 1.8, 4.6), Position = Vector3.new(x * 4.1, 4, -6.9), Color = paint, Material = Enum.Material.Metal }, model)
		glass("Finestrino", Vector3.new(0.2, 2, 4.2), model, CFrame.new(x * 4.1, 5.9, -6.9))
		block({ Name = "Specchio", Size = Vector3.new(0.3, 1.2, 0.8), Position = Vector3.new(x * 4.7, 5.8, -8.6), Color = C.ink }, model)
	end
	block({ Name = "Griglia", Size = Vector3.new(5, 1.6, 0.2), Position = Vector3.new(0, 4.4, -9.35), Color = C.ink }, model)
	block({ Name = "Paraurti", Size = Vector3.new(9, 0.8, 0.7), Position = Vector3.new(0, 2.6, -9.6), Color = C.ink, Material = Enum.Material.Metal }, model)
	block({ Name = "Lampeggiante", Size = Vector3.new(0.8, 0.6, 0.8), Position = Vector3.new(0, 7.5, -6.8), Color = C.coral, Material = Enum.Material.Neon }, model)
	for _, x in { -1, 1 } do
		block({ Name = "Faro", Size = Vector3.new(1.4, 0.9, 0.2), Position = Vector3.new(x * 3.2, 4.2, -9.35), Color = C.goldLight, Material = Enum.Material.Neon }, model)
		for _, z in { -6.2, 4.4, 8.6 } do
			rollingWheel(model, Vector3.new(x * 4.5, 2.1, z), 4.2, 1.6, C.inkSoft)
		end
	end
	cylinder({ Name = "Scarico", Size = Vector3.new(4.2, 0.6, 0.6), Color = C.stone, Material = Enum.Material.Metal }, model, CFrame.new(3.6, 7.3, -4.2) * UPRIGHT)
	-- Cassone aperto dietro: pavimento, due sponde e la parete davanti. Dietro è aperto.
	local bed = block({ Name = "Cassone", Size = Vector3.new(8.6, 0.4, 14), Position = Vector3.new(0, 3.3, 3.3), Color = paint:Lerp(C.inkSoft, 0.3), Material = Enum.Material.DiamondPlate }, model)
	for _, x in { -1, 1 } do
		block({ Name = "Sponda", Size = Vector3.new(0.4, 2.6, 14), Position = Vector3.new(x * 4.1, 4.8, 3.3), Color = paint, Material = Enum.Material.Metal }, model)
	end
	block({ Name = "Sponda", Size = Vector3.new(8.6, 3, 0.4), Position = Vector3.new(0, 5, -3.7), Color = paint, Material = Enum.Material.Metal }, model)
	seat(model, -6.2, 4.6, -7.9)
	point(bed, "Carico", Vector3.new(0, 3.5, 3.6), "pianale")
end

vehicleBuilders.GruGigante = function(model: Model)
	local paint = C.hazard
	for _, x in { -1, 1 } do
		block({ Name = "Cingolo", Size = Vector3.new(2.4, 2.6, 14), Position = Vector3.new(x * 4.4, 1.3, 0), Color = C.ink, Material = Enum.Material.DiamondPlate }, model)
		for _, z in { -5.5, -2.75, 0, 2.75, 5.5 } do
			local roller = cylinder({ Name = "Rullo", Size = Vector3.new(2.5, 1.8, 1.8), Color = C.stone, Material = Enum.Material.Metal }, model, CFrame.new(x * 4.4, 1.3, z))
			rolling(roller, 0.9)
			local bolt = block({ Name = "Raggio", Size = Vector3.new(2.55, 1.5, 0.25), Color = C.inkSoft }, model, CFrame.new(x * 4.4, 1.3, z))
			rolling(bolt, 0.9)
		end
	end
	block({ Name = "Base", Size = Vector3.new(7, 1.6, 10), Position = Vector3.new(0, 2.9, 0), Color = C.inkSoft, Material = Enum.Material.Metal }, model)
	block({ Name = "Torretta", Size = Vector3.new(8, 3, 7), Position = Vector3.new(0, 5, 2.6), Color = paint, Material = Enum.Material.Metal }, model)
	-- Cabina dell'operatore sopra la torretta: vetri davanti e ai lati, tetto.
	glass("Vetro", Vector3.new(5.6, 2.8, 0.2), model, CFrame.new(0, 8, -0.8))
	for _, x in { -1, 1 } do
		glass("Vetro", Vector3.new(0.2, 2.8, 3), model, CFrame.new(x * 2.8, 8, 0.7))
		block({ Name = "Montante", Size = Vector3.new(0.3, 3, 0.3), Position = Vector3.new(x * 2.8, 8, -0.8), Color = C.ink }, model)
	end
	block({ Name = "Tetto", Size = Vector3.new(6, 0.3, 3.4), Position = Vector3.new(0, 9.55, 0.7), Color = paint, Material = Enum.Material.Metal }, model)
	block({ Name = "Contrappeso", Size = Vector3.new(7, 3.2, 2.6), Position = Vector3.new(0, 5.6, 7.3), Color = C.ink, Material = Enum.Material.Metal }, model)
	for i = -1, 1, 2 do
		block({ Name = "Strisce", Size = Vector3.new(0.6, 3.25, 2.65), Position = Vector3.new(i * 2, 5.6, 7.3), Color = paint }, model)
	end
	-- Traliccio: quattro montanti con traversi a zig-zag.
	local mastTop = 34
	for _, x in { -1.2, 1.2 } do
		for _, z in { 3.4, 5.8 } do
			block({ Name = "Traliccio", Size = Vector3.new(0.5, mastTop - 6, 0.5), Position = Vector3.new(x, (mastTop + 6) / 2, z), Color = paint, Material = Enum.Material.Metal }, model)
		end
	end
	for y = 9, mastTop - 2, 4 do
		local tilt = if (y // 4) % 2 == 0 then 25 else -25
		block({ Name = "Traverso", Size = Vector3.new(2.6, 0.3, 0.3), Color = paint }, model, CFrame.new(0, y, 3.4) * CFrame.Angles(0, 0, math.rad(tilt)))
		block({ Name = "Traverso", Size = Vector3.new(2.6, 0.3, 0.3), Color = paint }, model, CFrame.new(0, y, 5.8) * CFrame.Angles(0, 0, math.rad(-tilt)))
	end
	-- Braccio che sporge in avanti, carrucola, cavo e gancio (quando porti qualcosa il cavo scende fino all'oggetto).
	local boom
	for _, x in { -0.8, 0.8 } do
		boom = block({ Name = "Braccio", Size = Vector3.new(0.5, 0.5, 28), Position = Vector3.new(x, mastTop, -7.4), Color = paint, Material = Enum.Material.Metal }, model)
	end
	for z = 4, -20, -4 do
		block({ Name = "Traverso", Size = Vector3.new(1.6, 0.3, 0.3), Position = Vector3.new(0, mastTop, z), Color = paint }, model)
	end
	cylinder({ Name = "Carrucola", Size = Vector3.new(0.6, 1.4, 1.4), Color = C.ink }, model, CFrame.new(0, mastTop - 0.6, -20))
	block({ Name = "Cavo", Size = Vector3.new(0.15, 9, 0.15), Position = Vector3.new(0, mastTop - 5.2, -20), Color = C.ink }, model)
	block({ Name = "Gancio", Size = Vector3.new(1.4, 1.4, 1.4), Position = Vector3.new(0, mastTop - 10.2, -20), Color = paint, Material = Enum.Material.Metal }, model)
	block({ Name = "Gancio", Size = Vector3.new(0.4, 1.4, 1.2), Position = Vector3.new(0, mastTop - 11.5, -20.3), Color = C.ink, Material = Enum.Material.Metal }, model)
	block({ Name = "Lampeggiante", Size = Vector3.new(0.8, 0.8, 0.8), Position = Vector3.new(0, mastTop + 0.7, 4.6), Color = C.coral, Material = Enum.Material.Neon }, model)
	seat(model, 0.6, 7.3, -0.3)
	point(boom :: BasePart, "Gancio", Vector3.new(0, mastTop - 1.3, -20), "gancio")
end

-- Restituisce il modello del veicolo (nil per le Mani), con origine sul terreno sotto il giocatore.
function Models.vehicle(id: string): Model?
	local model = override(id)
	if model then
		model.WorldPivot = CFrame.new()
	else
		local builder = vehicleBuilders[id]
		if not builder then
			return nil
		end
		model = Instance.new("Model")
		builder(model)
		model.WorldPivot = CFrame.new()
	end
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = false
			d.CanCollide = false
			d.CanTouch = false
			d.CanQuery = false
			d.Massless = true
			d.CastShadow = true
		end
	end
	-- Punto a terra sotto il veicolo: si muove con le parti (il pivot di un modello senza PrimaryPart no).
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			local ground = Instance.new("Attachment")
			ground.Name = "Suolo"
			ground.Position = d.CFrame:PointToObjectSpace(Vector3.zero)
			ground.Parent = d
			break
		end
	end
	-- Polvere dietro quando corri (la accende Vehicles).
	local _, size = model:GetBoundingBox()
	local dust = make("Part", { Name = "Polvere", Transparency = 1, Size = Vector3.new(size.X * 0.6, 0.2, 0.2), Position = Vector3.new(0, 0.4, size.Z / 2 - 0.5), Anchored = false, CanCollide = false, CanTouch = false, CanQuery = false, Massless = true }, model)
	make("ParticleEmitter", {
		Name = "Polvere",
		Enabled = false,
		Texture = "rbxasset://textures/particles/smoke_main.dds",
		Color = ColorSequence.new(C.path),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 1) }),
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.2), NumberSequenceKeypoint.new(1, 4) }),
		Lifetime = NumberRange.new(0.6, 1.1),
		Rate = 18,
		Speed = NumberRange.new(2, 5),
		SpreadAngle = Vector2.new(30, 30),
		EmissionDirection = Enum.NormalId.Back,
		LightInfluence = 1,
	}, dust)
	return model
end

return Models
