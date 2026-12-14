-- Calcula a felicidade de cada espécie em cada recinto, com o motivo de cada ponto,
-- e a atratividade do zoológico (decoração fora dos recintos).

local Config = require(game:GetService("ReplicatedStorage"):WaitForChild("Zoo"):WaitForChild("Config"))
local MAX = Config.HappinessMax

local Happiness = {}

function Happiness.Gap(a, b)
	local dx = math.max(0, math.max(a.x, b.x) - math.min(a.x + a.w, b.x + b.w))
	local dz = math.max(0, math.max(a.z, b.z) - math.min(a.z + a.d, b.z + b.d))
	return math.max(dx, dz)
end

function Happiness.PredatorNear(enc, enclosures)
	for _, other in pairs(enclosures) do
		if other ~= enc and Happiness.Gap(enc, other) <= Config.PREDATOR_RANGE then
			for _, a in ipairs(other.animals) do
				if Config.Species[a.species].predator then return a.species end
			end
		end
	end
	return nil
end

local function issue(list, key, text)
	table.insert(list, { key = key, text = text })
end

function Happiness.Enclosure(enc, enclosures, funItems)
	local area = enc.w * enc.d
	local counts, order, needed = {}, {}, 0
	for _, a in ipairs(enc.animals) do
		if not counts[a.species] then
			counts[a.species] = 0
			table.insert(order, a.species)
		end
		counts[a.species] += 1
		needed += Config.Species[a.species].space
	end

	local spaceRatio = needed > 0 and math.min(area / needed, 1) or 1
	local predatorId = Happiness.PredatorNear(enc, enclosures)
	local fun = math.min(MAX.Fun, (funItems or 0) * Config.ENRICHMENT_PER_ITEM)
	local result = { species = {}, average = 0, count = #enc.animals, area = area, needed = needed, funItems = funItems or 0 }
	local sum = 0

	for _, id in ipairs(order) do
		local s = Config.Species[id]
		local count = counts[id]
		local parts, issues = {}, {}

		parts.Habitat = enc.biome == s.biome and MAX.Habitat or 0
		if parts.Habitat == 0 then
			issue(issues, "habitat", string.format("%s need a %s habitat.", s.plural, Config.Biomes[s.biome].name))
		end

		parts.Neighbors = 0
		if s.prey and predatorId then
			parts.Neighbors = -20
			issue(issues, "predator", string.format("Stressed: there are %s next door.", Config.Species[predatorId].plural:lower()))
		end

		parts.Space = math.floor(MAX.Space * spaceRatio + 0.5)
		if spaceRatio < 1 then
			issue(issues, "space", string.format("Too cramped: the animals need %d cells and have %d.", needed, area))
		end

		local g = MAX.Group
		if count < s.groupMin then
			g = MAX.Group * count / s.groupMin
			issue(issues, "group", string.format("%s live in groups: keep at least %d.", s.plural, s.groupMin))
		elseif count > s.groupMax then
			if s.groupMax == 1 then
				g = 0
				issue(issues, "solitary", string.format("%s prefer to live alone.", s.plural))
			else
				g = MAX.Group * s.groupMax / count
				issue(issues, "crowded", string.format("Group too big: at most %d %s.", s.groupMax, s.plural:lower()))
			end
		end
		parts.Group = math.floor(g + 0.5)

		parts.Food = math.floor(MAX.Food * enc.food / 100 + 0.5)
		if enc.food < 40 then
			issue(issues, "food", "They're hungry: feed the habitat.")
		end

		parts.Fun = fun
		if fun < MAX.Fun then
			issue(issues, "fun", string.format("Add %s decor inside (rocks, trees, toys...) for more fun.", Config.Biomes[enc.biome].name))
		end

		local total = 0
		for _, v in pairs(parts) do total += v end
		total = math.clamp(total, 0, 100)
		result.species[id] = { count = count, total = total, parts = parts, issues = issues }
		sum += total * count
	end

	if result.count > 0 then
		result.average = math.floor(sum / result.count + 0.5)
	end
	return result
end

function Happiness.Zoo(data)
	local funItems, appeal = {}, 0
	for _, dec in pairs(data.decor) do
		local item = Config.Decor[dec.item]
		if item then
			local encId = Config.FindEnclosureContaining(data.enclosures, dec.x, dec.z, item.size)
			if encId then
				local enc = data.enclosures[encId]
				if item.habitat == "any" or item.habitat == enc.biome then
					funItems[encId] = (funItems[encId] or 0) + 1
				end
			else
				appeal += item.appeal or 0
			end
		end
	end

	local out = { enclosures = {}, average = 0, count = 0, stars = 0, appeal = appeal }
	out.ticketBonus = math.min(Config.MAX_APPEAL_BONUS, math.floor(appeal / Config.APPEAL_PER_COIN))
	local sum = 0
	for id, enc in pairs(data.enclosures) do
		local r = Happiness.Enclosure(enc, data.enclosures, funItems[id])
		out.enclosures[id] = r
		sum += r.average * r.count
		out.count += r.count
	end
	if out.count > 0 then
		out.average = math.floor(sum / out.count + 0.5)
		out.stars = math.clamp(math.floor(out.average / 20 + 0.5), 1, 5)
	end
	return out
end

return Happiness
