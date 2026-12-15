-- Modelli del gioco, costruiti dal codice con parti di Roblox (nessun asset esterno, nessuna licenza
-- da controllare). Stile realistico: proporzioni vere, materiali veri, colori naturali e consumati.
--
-- Sostituzione con modelli importati (per esempio Kenney CC0 con "Importa 3D" di Studio):
-- metti in ServerStorage una cartella "Modelli" con dentro un Model che si chiama come l'oggetto
-- (Sasso, Barile, Auto, Casa, Montagna, Tesoro, GettoneOro, Carriola, Pickup, Camion, GruGigante).
-- Se c'è, il gioco usa una sua copia al posto di quello fatto dal codice. Vedi MODELLI_GRATUITI.md.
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
Models.block = block
Models.cylinder = cylinder
Models.wedge = wedge
Models.UPRIGHT = UPRIGHT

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
-- Stile realistico: proporzioni vere (un personaggio è alto circa 5 stud, 1 stud = circa 28 cm),
-- materiali veri (roccia, acciaio arrugginito, lamiera ondulata), colori naturali e un po' consumati.
-- Ogni costruttore crea le parti intorno all'origine (davanti = -Z) e restituisce la parte principale.

local builders = {}

local RUST = Color3.fromRGB(122, 70, 42)

-- Sasso: un blocco di roccia irregolare (più facce ruotate che si compenetrano) e qualche scheggia.
builders.Rock = function(_tier, model)
	local s = 1.8 + math.random() * 0.7 -- lo porti in braccio
	local tone = vary(Color3.fromRGB(118, 112, 104), 0.1)
	local body = block({ Name = "Corpo", Size = Vector3.new(s, s * 0.72, s * 0.95), Color = tone, Material = Enum.Material.Rock }, model,
		CFrame.Angles(math.rad(math.random(-10, 10)), math.rad(math.random(0, 90)), math.rad(math.random(-10, 10))))
	for i = 1, 3 do
		local k = 0.5 + math.random() * 0.25
		block({ Name = "Faccia", Size = Vector3.new(s * k * 1.2, s * k, s * k), Color = vary(tone, 0.06), Material = if i == 2 then Enum.Material.Slate else Enum.Material.Rock }, model,
			CFrame.new((math.random() - 0.5) * s * 0.4, (math.random() - 0.6) * s * 0.25, (math.random() - 0.5) * s * 0.4)
				* CFrame.Angles(math.rad(math.random(10, 50)), math.rad(math.random(0, 90)), math.rad(math.random(10, 50))))
	end
	-- Un po' di terra rimasta attaccata sotto.
	block({ Name = "Terra", Size = Vector3.new(s * 0.7, s * 0.15, s * 0.6), Position = Vector3.new(0, -s * 0.3, 0), Color = Color3.fromRGB(92, 72, 52), Material = Enum.Material.Ground }, model)
	return body
end

-- Fusto d'acciaio da 200 litri: due nervature a rotolamento, bordi, tappi, vernice consumata e ruggine.
builders.Barrel = function(_tier, model)
	local paint = vary(pick(Style.barrelColors), 0.06)
	local h, d = 3.2, 2.1
	local body = cylinder({ Name = "Corpo", Size = Vector3.new(h, d, d), Color = paint, Material = Enum.Material.Metal }, model, UPRIGHT)
	for _, y in { -h * 0.18, h * 0.18 } do
		cylinder({ Name = "Nervatura", Size = Vector3.new(0.14, d + 0.1, d + 0.1), Color = paint:Lerp(Color3.new(0, 0, 0), 0.15), Material = Enum.Material.Metal }, model, CFrame.new(0, y, 0) * UPRIGHT)
	end
	for _, y in { -h / 2, h / 2 } do
		cylinder({ Name = "Bordo", Size = Vector3.new(0.16, d + 0.06, d + 0.06), Color = paint:Lerp(RUST, 0.4), Material = Enum.Material.CorrodedMetal }, model, CFrame.new(0, y, 0) * UPRIGHT)
	end
	cylinder({ Name = "Coperchio", Size = Vector3.new(0.05, d - 0.15, d - 0.15), Color = paint:Lerp(Color3.new(0, 0, 0), 0.25), Material = Enum.Material.Metal }, model, CFrame.new(0, h / 2 + 0.01, 0) * UPRIGHT)
	cylinder({ Name = "Tappo", Size = Vector3.new(0.12, 0.45, 0.45), Color = Color3.fromRGB(70, 70, 72), Material = Enum.Material.Metal }, model, CFrame.new(0.55, h / 2 + 0.05, 0.2) * UPRIGHT)
	cylinder({ Name = "Tappo", Size = Vector3.new(0.12, 0.3, 0.3), Color = Color3.fromRGB(70, 70, 72), Material = Enum.Material.Metal }, model, CFrame.new(-0.6, h / 2 + 0.05, -0.1) * UPRIGHT)
	-- Etichetta di pericolo e colature di ruggine sul fianco.
	block({ Name = "Etichetta", Size = Vector3.new(0.75, 0.75, 0.05), Color = Color3.fromRGB(240, 196, 40), Material = Enum.Material.SmoothPlastic }, model, CFrame.new(0, 0.35, -d / 2 - 0.01) * CFrame.Angles(0, 0, math.rad(45)))
	for _ = 1, 3 do
		local a = math.random() * 2 * math.pi
		block({ Name = "Ruggine", Size = Vector3.new(0.25 + math.random() * 0.3, 0.6 + math.random() * 1.2, 0.05), Color = RUST, Material = Enum.Material.CorrodedMetal }, model,
			CFrame.Angles(0, a, 0) * CFrame.new(0, -0.6 + math.random() * 0.8, -d / 2 - 0.005))
	end
	return body
end

-- Auto pressata: il blocco che esce dalla pressa dello sfasciacarrozze. Strati di lamiera di colori diversi,
-- un cerchione schiacciato, pezzi di vetro e di paraurti che spuntano.
builders.Car = function(_tier, model)
	local size = Vector3.new(4.6, 3.4, 6.4)
	local body = block({ Name = "Corpo", Size = size, Color = Color3.fromRGB(70, 66, 62), Material = Enum.Material.CorrodedMetal }, model)
	local paint = vary(pick(Style.carColors), 0.08)
	local y = -size.Y / 2
	while y < size.Y / 2 - 0.2 do
		local t = 0.3 + math.random() * 0.45
		local color = if math.random() < 0.55 then paint:Lerp(Color3.new(0, 0, 0), math.random() * 0.3) else vary(pick({ RUST, Color3.fromRGB(150, 150, 150), Color3.fromRGB(40, 40, 42) }), 0.08)
		local material = if math.random() < 0.5 then Enum.Material.Metal else Enum.Material.CorrodedMetal
		block({ Name = "Lamiera", Size = Vector3.new(size.X + 0.12 + math.random() * 0.15, t, size.Z + 0.12 + math.random() * 0.15), Color = color, Material = material }, model,
			CFrame.new((math.random() - 0.5) * 0.15, y + t / 2, (math.random() - 0.5) * 0.15) * CFrame.Angles(0, math.rad((math.random() - 0.5) * 3), math.rad((math.random() - 0.5) * 3)))
		y += t
	end
	cylinder({ Name = "Cerchione", Size = Vector3.new(0.3, 1.8, 1.8), Color = Color3.fromRGB(170, 170, 175), Material = Enum.Material.Metal }, model, CFrame.new(size.X / 2 + 0.05, -0.4, 1.4) * CFrame.Angles(0, 0, math.rad(8)))
	cylinder({ Name = "Gomma", Size = Vector3.new(0.25, 2.3, 2.3), Color = Color3.fromRGB(28, 28, 30), Material = Enum.Material.Rubber }, model, CFrame.new(size.X / 2 - 0.02, -0.4, 1.4) * CFrame.Angles(0, 0, math.rad(8)))
	block({ Name = "Vetro", Size = Vector3.new(1.6, 0.9, 0.1), Color = Color3.fromRGB(150, 180, 190), Material = Enum.Material.Glass, Transparency = 0.3 }, model, CFrame.new(-0.8, 0.9, -size.Z / 2 - 0.05) * CFrame.Angles(0, 0, math.rad(12)))
	block({ Name = "Paraurti", Size = Vector3.new(3.4, 0.4, 0.4), Color = Color3.fromRGB(35, 35, 38), Material = Enum.Material.Plastic }, model, CFrame.new(0.2, -1.1, size.Z / 2 + 0.15) * CFrame.Angles(0, math.rad(6), math.rad(-5)))
	block({ Name = "Faro", Size = Vector3.new(0.9, 0.5, 0.15), Color = Color3.fromRGB(230, 120, 60), Material = Enum.Material.Glass, Transparency = 0.2 }, model, CFrame.new(1.4, -0.2, size.Z / 2 + 0.1))
	return body
end

-- Container marittimo: lamiera ondulata (nervature verticali), montanti e blocchi d'angolo, porte con le
-- barre di chiusura dietro. Lo porta il Camion.
builders.House = function(_tier, model)
	local W, H, L = 7.6, 7.4, 14
	local paint = vary(pick(Style.containerColors), 0.05)
	local dark = paint:Lerp(Color3.new(0, 0, 0), 0.25)
	local body = block({ Name = "Corpo", Size = Vector3.new(W - 0.2, H - 0.2, L - 0.2), Color = paint, Material = Enum.Material.Metal }, model)
	-- Nervature sui fianchi.
	local ribs = math.floor(L / 0.9)
	for i = 0, ribs - 1 do
		local z = -L / 2 + 0.6 + i * ((L - 1.2) / (ribs - 1))
		for _, x in { -1, 1 } do
			block({ Name = "Nervatura", Size = Vector3.new(0.2, H - 0.9, 0.42), Position = Vector3.new(x * (W / 2 - 0.02), 0, z), Color = if i % 7 == 3 then paint:Lerp(RUST, 0.5) else paint, Material = Enum.Material.Metal }, model)
		end
	end
	for _, x in { -2.2, -0.75, 0.75, 2.2 } do
		block({ Name = "Nervatura", Size = Vector3.new(0.42, H - 0.9, 0.2), Position = Vector3.new(x, 0, -L / 2 + 0.02), Color = paint, Material = Enum.Material.Metal }, model)
	end
	-- Telaio: correnti sopra e sotto, montanti e blocchi d'angolo.
	for _, y in { -1, 1 } do
		for _, x in { -1, 1 } do
			block({ Name = "Corrente", Size = Vector3.new(0.4, 0.45, L), Position = Vector3.new(x * (W / 2 - 0.1), y * (H / 2 - 0.22), 0), Color = dark, Material = Enum.Material.Metal }, model)
		end
		for _, z in { -1, 1 } do
			block({ Name = "Corrente", Size = Vector3.new(W, 0.45, 0.4), Position = Vector3.new(0, y * (H / 2 - 0.22), z * (L / 2 - 0.1)), Color = dark, Material = Enum.Material.Metal }, model)
			for _, x in { -1, 1 } do
				block({ Name = "Angolo", Size = Vector3.new(0.6, 0.55, 0.6), Position = Vector3.new(x * (W / 2 - 0.2), y * (H / 2 - 0.2), z * (L / 2 - 0.2)), Color = Color3.fromRGB(60, 58, 56), Material = Enum.Material.CorrodedMetal }, model)
			end
		end
	end
	for _, x in { -1, 1 } do
		for _, z in { -1, 1 } do
			block({ Name = "Montante", Size = Vector3.new(0.45, H, 0.45), Position = Vector3.new(x * (W / 2 - 0.12), 0, z * (L / 2 - 0.12)), Color = dark, Material = Enum.Material.Metal }, model)
		end
	end
	-- Porte dietro (+Z): due ante, quattro barre di chiusura con maniglie.
	block({ Name = "Porta", Size = Vector3.new(W - 0.6, H - 0.8, 0.12), Position = Vector3.new(0, 0, L / 2 + 0.02), Color = paint:Lerp(Color3.new(1, 1, 1), 0.04), Material = Enum.Material.Metal }, model)
	block({ Name = "Fuga", Size = Vector3.new(0.08, H - 0.8, 0.16), Position = Vector3.new(0, 0, L / 2 + 0.04), Color = dark }, model)
	for _, x in { -2.6, -1.1, 1.1, 2.6 } do
		cylinder({ Name = "Barra", Size = Vector3.new(H - 0.7, 0.18, 0.18), Color = Color3.fromRGB(150, 150, 150), Material = Enum.Material.Metal }, model, CFrame.new(x, 0, L / 2 + 0.16) * UPRIGHT)
		block({ Name = "Maniglia", Size = Vector3.new(0.14, 0.9, 0.12), Position = Vector3.new(x + 0.2, -0.6, L / 2 + 0.28), Color = Color3.fromRGB(150, 150, 150), Material = Enum.Material.Metal }, model)
	end
	-- Ruggine e sporco sul fondo.
	block({ Name = "Sporco", Size = Vector3.new(W + 0.05, 0.6, L + 0.05), Position = Vector3.new(0, -H / 2 + 0.6, 0), Color = paint:Lerp(RUST, 0.6), Material = Enum.Material.CorrodedMetal, Transparency = 0.15 }, model)
	return body
end

-- Masso gigante: un blocco di roccia alto quasi tre piani, fatto di facce ruotate, con terra e muschio
-- dove toccava il terreno. Lo solleva solo la Gru.
builders.Mountain = function(_tier, model)
	local s = 13 + math.random() * 3
	local tone = vary(Color3.fromRGB(112, 106, 98), 0.06)
	local body = block({ Name = "Corpo", Size = Vector3.new(s, s * 0.7, s * 0.9), Color = tone, Material = Enum.Material.Rock }, model,
		CFrame.Angles(math.rad(math.random(-6, 6)), math.rad(math.random(0, 90)), math.rad(math.random(-6, 6))))
	for i = 1, 6 do
		local k = 0.45 + math.random() * 0.3
		block({ Name = "Faccia", Size = Vector3.new(s * k * 1.1, s * k * 0.9, s * k), Color = vary(tone, 0.05), Material = if i % 3 == 0 then Enum.Material.Slate else Enum.Material.Rock }, model,
			CFrame.new((math.random() - 0.5) * s * 0.45, (math.random() - 0.4) * s * 0.3, (math.random() - 0.5) * s * 0.45)
				* CFrame.Angles(math.rad(math.random(15, 60)), math.rad(math.random(0, 90)), math.rad(math.random(15, 60))))
	end
	block({ Name = "Terra", Size = Vector3.new(s * 0.8, s * 0.12, s * 0.7), Position = Vector3.new(0, -s * 0.3, 0), Color = Color3.fromRGB(86, 66, 46), Material = Enum.Material.Ground }, model)
	for _ = 1, 3 do
		block({ Name = "Muschio", Size = Vector3.new(s * 0.25, 0.35, s * 0.2), Color = vary(Color3.fromRGB(78, 98, 52), 0.1), Material = Enum.Material.Grass }, model,
			CFrame.new((math.random() - 0.5) * s * 0.5, -s * 0.22 + math.random() * s * 0.2, (math.random() - 0.5) * s * 0.5) * CFrame.Angles(math.rad(math.random(-20, 20)), math.rad(math.random(0, 90)), math.rad(math.random(-20, 20))))
	end
	return body
end

-- Punti di presa per le mani (IK): due Attachment ai lati dell'oggetto, a metà altezza, verso chi lo porta.
local function addGrips(model: Model, primary: BasePart)
	local boxCFrame, size = model:GetBoundingBox()
	local center = primary.CFrame:PointToObjectSpace(boxCFrame.Position)
	local half = math.max(size.X, size.Z) / 2
	for name, side in { PresaSx = -1, PresaDx = 1 } do
		local a = Instance.new("Attachment")
		a.Name = name
		a.Position = center
		a:SetAttribute("Lato", side)
		a:SetAttribute("Mezzo", half)
		a.Parent = primary
	end
end

-- Crea il modello di un oggetto: prima cerca un sostituto in ServerStorage.Modelli, poi lo costruisce.
function Models.object(tier: any): (Model, BasePart)
	local model = override(tier.id)
	if not model then
		model = Instance.new("Model")
		local primary = builders[tier.shape](tier, model)
		model.PrimaryPart = primary
	end
	addGrips(model :: Model, (model :: Model).PrimaryPart :: BasePart)
	return model :: Model, (model :: Model).PrimaryPart :: BasePart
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

-- I veicoli li costruisce VehicleModels (veicoli veri con telaio fisico, ruote, sedile di guida).
Models.override = override

return Models
