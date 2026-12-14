-- Direzione artistica "Diorama al tramonto": tutti i colori, i caratteri e le luci in un posto solo.
-- Sopra: un mondo giocattolo caldo e allegro, all'ora d'oro. Sotto: il buco, un abisso viola
-- con anelli ciano che respirano. Il contrasto caldo/freddo è la firma del gioco.
-- Cambia qui un colore e cambia in tutto il gioco (modelli, mappa e interfaccia).
local Style = {}

local rgb = Color3.fromRGB

Style.colors = {
	-- Superficie
	grass = rgb(98, 178, 82),
	grassLight = rgb(140, 205, 96),
	path = rgb(214, 182, 128),
	dirt = rgb(142, 100, 68),
	rock = rgb(132, 126, 120),
	rockDark = rgb(96, 92, 90),
	snow = rgb(246, 248, 255),
	wood = rgb(150, 98, 58),
	woodDark = rgb(102, 64, 38),
	leaf = rgb(76, 158, 74),
	leafLight = rgb(122, 192, 86),
	leafAutumn = rgb(232, 150, 60),
	stone = rgb(176, 168, 156),

	-- Buco
	abyss = rgb(16, 8, 32),
	abyssGlow = rgb(92, 40, 170),
	ring = rgb(96, 230, 236),
	ringDeep = rgb(150, 90, 255),

	-- Accenti
	gold = rgb(255, 200, 60),
	goldLight = rgb(255, 232, 140),
	coral = rgb(255, 106, 92),
	mint = rgb(84, 222, 160),
	sky = rgb(98, 168, 255),
	sun = rgb(255, 214, 72),
	plum = rgb(150, 84, 200),
	cream = rgb(255, 246, 228),
	ink = rgb(30, 18, 52),
	inkSoft = rgb(52, 36, 84),
	hazard = rgb(255, 196, 40),
}

-- Varianti di colore per gli oggetti (scelte a caso a ogni comparsa)
Style.carColors = { rgb(255, 106, 92), rgb(98, 168, 255), rgb(255, 214, 72), rgb(84, 222, 160), rgb(246, 240, 228), rgb(150, 84, 200) }
Style.barrelColors = { rgb(255, 128, 48), rgb(222, 64, 64), rgb(60, 140, 230), rgb(70, 180, 110) }
Style.houseWalls = { rgb(255, 238, 206), rgb(255, 196, 164), rgb(186, 220, 255), rgb(196, 236, 196), rgb(255, 226, 150) }
Style.houseRoofs = { rgb(196, 70, 56), rgb(70, 96, 150), rgb(214, 120, 64), rgb(110, 70, 120) }
Style.flowerColors = { rgb(255, 106, 92), rgb(255, 214, 72), rgb(255, 255, 255), rgb(200, 140, 255), rgb(255, 160, 200) }

-- Interfaccia
Style.font = Enum.Font.FredokaOne -- titoli e numeri: tondo, da cartone
Style.fontBody = Enum.Font.GothamBold -- testi lunghi
Style.corner = 14
Style.stroke = 3

-- Luci e cielo (applicati da Scenery all'avvio)
Style.lighting = {
	ClockTime = 16.9,
	GeographicLatitude = 32,
	Brightness = 2.8,
	Ambient = rgb(78, 64, 92),
	OutdoorAmbient = rgb(150, 128, 136),
	EnvironmentDiffuseScale = 0.7,
	EnvironmentSpecularScale = 0.6,
	ShadowSoftness = 0.25,
	ExposureCompensation = 0.15,
	GlobalShadows = true,
}
Style.atmosphere = { Density = 0.3, Offset = 0.2, Color = rgb(255, 212, 168), Decay = rgb(124, 92, 168), Glare = 0.45, Haze = 1.4 }
Style.bloom = { Intensity = 0.7, Size = 30, Threshold = 1.5 }
Style.colorCorrection = { Saturation = 0.2, Contrast = 0.08, Brightness = 0.02, TintColor = rgb(255, 246, 236) }
Style.sunRays = { Intensity = 0.07, Spread = 0.6 }
Style.clouds = { Cover = 0.55, Density = 0.55, Color = rgb(255, 240, 232) }

-- Camera
Style.cameraFov = 72
-- Distanza della camera per ogni veicolo (1 = Mani ... 5 = Gru): più grande il veicolo, più ampia la vista.
Style.cameraZoom = { 16, 20, 26, 34, 48 }
Style.cameraMaxZoom = 160

return Style
