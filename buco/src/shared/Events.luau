-- Sceglie cosa esce dal buco. Funzione pura (niente servizi di Roblox), così si prova anche fuori da Studio:
-- vedi tests/events.luau.
local Events = {}

export type Kind = "Gettone" | "Tesoro" | "Reperto" | "Creatura"

-- config: la tabella Config. random: funzione che dà un numero tra 0 e 1 (math.random).
-- creatureOut: vero se una creatura è già fuori (allora esce un tesoro al suo posto).
function Events.roll(config, random: () -> number, creatureOut: boolean): Kind
	-- Il Gettone d'Oro si controlla prima degli altri; le altre percentuali valgono sul resto.
	if random() < config.GOLD_TOKEN_CHANCE then
		return "Gettone"
	end
	local r = random()
	if r < config.EVENT_CHEST_CHANCE then
		return "Tesoro"
	elseif r < config.EVENT_CHEST_CHANCE + config.EVENT_RELIC_CHANCE then
		return "Reperto"
	elseif creatureOut then
		return "Tesoro"
	else
		return "Creatura"
	end
end

-- Quote dei premi della creatura: hits = { [chiave] = colpi }. Restituisce { [chiave] = frazione }, somma 1.
function Events.creatureShares<K>(hits: { [K]: number }): { [K]: number }
	local total = 0
	for _, n in hits do
		total += n
	end
	local shares = {}
	if total > 0 then
		for key, n in hits do
			shares[key] = n / total
		end
	end
	return shares
end

return Events
