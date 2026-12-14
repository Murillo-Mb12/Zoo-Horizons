-- BadgeManager: conquistas de lançamento. Só o servidor concede, sempre a partir de eventos que ele
-- mesmo validou (o cliente nunca pede badge).
-- Como configurar: crie cada badge no Creator Hub (sua experiência > Associated Items > Badges) e cole
-- o ID abaixo. ID 0 = ainda não criado: nada é chamado na API e, quando o ID existir, quem já cumpriu
-- a conquista recebe o badge ao entrar (CheckData confere o save).
local BadgeService = game:GetService("BadgeService")
local RunService = game:GetService("RunService")

local BadgeManager = {}

BadgeManager.IDS = {
	FirstAdoption = 0,        -- adotou o primeiro animal
	FirstHabitat = 0,         -- construiu o primeiro habitat
	FirstClimateMutation = 0, -- primeiro animal com mutação de clima
	FirstWingUnlocked = 0,    -- liberou a primeira ala do terreno
	Club100K = 0,             -- chegou a 100.000 moedas
	BiomeMaster = 0,          -- completou todos os animais de um bioma na ZooDex
}
BadgeManager.ORDER = { "FirstAdoption", "FirstHabitat", "FirstClimateMutation", "FirstWingUnlocked", "Club100K", "BiomeMaster" }
BadgeManager.CLUB_COINS = 100000

local owned = {}   -- [userId] = { [chave] = true } já conferido nesta sessão do servidor
local pending = {} -- [userId .. chave] = true enquanto a chamada à API está em andamento

local function mark(player, key)
	if player.Parent then player:SetAttribute("Badge_" .. key, true) end
end

function BadgeManager.Award(player, key)
	local id = BadgeManager.IDS[key]
	if id == nil or not player or not player.Parent then return end
	local uid = player.UserId
	owned[uid] = owned[uid] or {}
	if owned[uid][key] or pending[uid .. key] then return end
	if id == 0 then
		owned[uid][key] = true
		mark(player, key)
		if RunService:IsStudio() then print(string.format("[Badges] %s cumpriu %s (ID ainda não configurado)", player.Name, key)) end
		return
	end
	pending[uid .. key] = true
	task.spawn(function()
		for attempt = 1, 3 do
			local okHas, has = pcall(BadgeService.UserHasBadgeAsync, BadgeService, uid, id)
			if okHas and has then owned[uid][key] = true break end
			if okHas then
				local okAward, awarded = pcall(BadgeService.AwardBadge, BadgeService, uid, id)
				if okAward then
					if awarded then owned[uid][key] = true end
					break -- false = badge desativado ou de outra experiência: não insiste
				end
				warn(string.format("[Badges] AwardBadge %s falhou (%d/3): %s", key, attempt, tostring(awarded)))
			end
			task.wait(2 ^ attempt)
		end
		pending[uid .. key] = nil
		if owned[uid] and owned[uid][key] then mark(player, key) end
	end)
end

-- Confere o save: concede o que o jogador já tinha cumprido (jogadores antigos, IDs criados depois)
function BadgeManager.CheckData(player, data, Config)
	local anyAnimal, anyWeather = #data.inventory > 0, false
	for _, a in ipairs(data.inventory) do if a.weather and #a.weather > 0 then anyWeather = true end end
	local anyHabitat = false
	for _, enc in pairs(data.enclosures) do
		anyHabitat = true
		for _, a in ipairs(enc.animals) do
			anyAnimal = true
			if a.weather and #a.weather > 0 then anyWeather = true end
		end
	end
	if anyAnimal then BadgeManager.Award(player, "FirstAdoption") end
	if anyHabitat then BadgeManager.Award(player, "FirstHabitat") end
	if anyWeather then BadgeManager.Award(player, "FirstClimateMutation") end
	if next(data.expansions or {}) then BadgeManager.Award(player, "FirstWingUnlocked") end
	if (data.coins or 0) >= BadgeManager.CLUB_COINS then BadgeManager.Award(player, "Club100K") end
	BadgeManager.CheckBiomes(player, data, Config)
end

function BadgeManager.CheckBiomes(player, data, Config)
	for _, biome in ipairs(Config.BiomeOrder) do
		if Config.DexBiomeComplete(data.dex, biome) then
			BadgeManager.Award(player, "BiomeMaster")
			return
		end
	end
end

function BadgeManager.Forget(player)
	owned[player.UserId] = nil
end

return BadgeManager
