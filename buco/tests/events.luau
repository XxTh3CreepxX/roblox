-- Prova fuori da Studio, dalla cartella buco: sh tests/run.sh
-- (run.sh unisce Config e Events a questo file, perché Config usa tipi di Roblox finti, definiti qui sotto).
-- Controlla le probabilità 70/20/10 e il Gettone 1 su 2.000 su molti eventi simulati.
-- Config usa tipi di Roblox: qui li sostituiamo con finti valori.
local fake = setmetatable({}, { __index = function(t) return t end, __call = function(t) return t end })
Color3 = { fromRGB = function() return fake end, new = function() return fake end }
Vector3 = { new = function() return fake end, one = fake, zero = fake }
Enum = fake

local Config = (function()
--@@CONFIG@@
end)()
local Events = (function()
--@@EVENTS@@
end)()

local failures = 0
local function check(name: string, ok: boolean, detail: string)
	print((if ok then "OK   " else "FAIL ") .. name .. "  " .. detail)
	if not ok then
		failures += 1
	end
end

math.randomseed(12345)

-- 1. Su 100 eventi (come chiede il piano) e su 200.000 per una misura precisa.
for _, n in { 100, 200000 } do
	local counts = { Gettone = 0, Tesoro = 0, Reperto = 0, Creatura = 0 }
	for _ = 1, n do
		local kind = Events.roll(Config, math.random, false)
		counts[kind] += 1
	end
	local rest = n - counts.Gettone
	local tol = if n == 100 then 0.12 else 0.005
	print(string.format("%d eventi: Tesoro %d, Reperto %d, Creatura %d, Gettone %d", n, counts.Tesoro, counts.Reperto, counts.Creatura, counts.Gettone))
	check("tesoro 70%", math.abs(counts.Tesoro / rest - 0.70) < tol, string.format("%.3f", counts.Tesoro / rest))
	check("reperto 20%", math.abs(counts.Reperto / rest - 0.20) < tol, string.format("%.3f", counts.Reperto / rest))
	check("creatura 10%", math.abs(counts.Creatura / rest - 0.10) < tol, string.format("%.3f", counts.Creatura / rest))
	if n > 1000 then
		local expected = n * Config.GOLD_TOKEN_CHANCE
		check("gettone 1/2000", math.abs(counts.Gettone - expected) < 4 * math.sqrt(expected), string.format("%d (atteso circa %d)", counts.Gettone, expected))
	end
end

-- 2. Con una creatura già fuori non ne esce un'altra.
local creatures = 0
for _ = 1, 20000 do
	if Events.roll(Config, math.random, true) == "Creatura" then
		creatures += 1
	end
end
check("una creatura alla volta", creatures == 0, tostring(creatures))

-- 3. Valori estremi del caso.
check("caso 0 = Gettone", Events.roll(Config, function() return 0 end, false) == "Gettone", "")
local seq = { 0.9, 0.95 }
local i = 0
check("caso alto = Creatura", Events.roll(Config, function() i += 1 return seq[i] end, false) == "Creatura", "")

-- 4. Premi della creatura divisi per colpi.
local shares = Events.creatureShares({ a = 3, b = 2 })
check("quote 3/5 e 2/5", math.abs(shares.a - 0.6) < 1e-9 and math.abs(shares.b - 0.4) < 1e-9, "")
check("nessun colpo, nessuna quota", next(Events.creatureShares({})) == nil, "")

-- 5. Le probabilità sommano a 1.
check("70+20+10 = 100", math.abs(Config.EVENT_CHEST_CHANCE + Config.EVENT_RELIC_CHANCE + Config.EVENT_CREATURE_CHANCE - 1) < 1e-9, "")

print(if failures == 0 then "Tutto OK" else failures .. " prove fallite")
if failures > 0 then
	error("prove fallite")
end
