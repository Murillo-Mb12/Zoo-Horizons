-- Configuração compartilhada (servidor e cliente). Textos do jogo em inglês.
-- Ajuste valores aqui para balancear o jogo.

local Config = {}
local RGB = Color3.fromRGB
local V = Vector3.new

-- Grade do terreno
Config.CELL = 4    -- studs por célula
Config.GRID = 32   -- células por lado (terreno de 128x128 studs)
-- Camadas de altura acima da grama (skill zoo-grid-rules): caminhos 0.05, piso dos recintos 0.08, água 0.16
Config.PATH_TOP = 0.05
Config.FLOOR_TOP = 0.08
Config.WATER_TOP = 0.16

-- Economia
Config.START_COINS = 500
Config.ENCLOSURE_MIN = 3
Config.ENCLOSURE_MAX = 12
Config.ENCLOSURE_BASE_COST = 30
Config.ENCLOSURE_CELL_COST = 4
Config.FEED_COST_PER_ANIMAL = 5
Config.KEEPER_COST = 200
Config.REFUND = 0.5
Config.MAX_ANIMALS_PER_ENCLOSURE = 16
Config.MAX_DECOR = 500

-- Bem-estar
Config.FOOD_DURATION = 600      -- segundos de 100% a 0% (pausa quando o jogador sai)
Config.KEEPER_FEED_AT = 40
Config.PREDATOR_RANGE = 2       -- células
Config.ENRICHMENT_PER_ITEM = 5  -- cada decoração do bioma certo dentro do recinto

-- Atratividade: decoração fora dos recintos aumenta o ingresso
Config.APPEAL_PER_COIN = 3      -- a cada 3 pontos de atratividade, +1 moeda por visitante
Config.MAX_APPEAL_BONUS = 10

-- Central de Resgate
Config.ROTATION_SECONDS = 300
Config.OFFERS_PER_ROTATION = 4

-- Salvamento
Config.DATASTORE = "ZooSave_v2"
Config.AUTOSAVE_SECONDS = 60

Config.HappinessMax = { Habitat = 35, Space = 20, Group = 15, Food = 20, Fun = 10 }
Config.HappinessOrder = { "Habitat", "Space", "Group", "Food", "Fun", "Neighbors" }

Config.Biomes = {
	Savanna = { name = "Savanna", icon = "🌾", color = RGB(240, 200, 104), ui = RGB(232, 170, 40) },
	Forest = { name = "Forest", icon = "🌳", color = RGB(70, 160, 70), ui = RGB(60, 160, 70) },
	Polar = { name = "Polar", icon = "❄️", color = RGB(236, 246, 255), ui = RGB(90, 170, 235) },
	Jungle = { name = "Jungle", icon = "🌴", color = RGB(52, 140, 74), ui = RGB(30, 130, 90) },
	Volcanic = { name = "Volcanic", icon = "🌋", color = RGB(70, 54, 52), ui = RGB(200, 70, 40) },
}
Config.BiomeOrder = { "Savanna", "Forest", "Polar", "Jungle", "Volcanic" }

-- space: células por animal | weight: chance na Central de Resgate (0 = sempre disponível)
Config.Species = {
	Capybara = {
		name = "Capybara", plural = "Capybaras", biome = "Forest", diet = "Herbivore",
		cost = 60, appeal = 2, space = 4, groupMin = 2, groupMax = 8,
		prey = true, predator = false, weight = 0, speed = 3,
		fact = "The capybara is the largest rodent in the world and spends much of its day in the water.",
		look = { kind = "quad", body = V(2.4, 1.6, 3.4), head = V(1.5, 1.35, 1.6), leg = 0.7,
			color = RGB(170, 112, 66), muzzle = RGB(126, 82, 50) },
	},
	Zebra = {
		name = "Zebra", plural = "Zebras", biome = "Savanna", diet = "Herbivore",
		cost = 120, appeal = 4, space = 6, groupMin = 3, groupMax = 10,
		prey = true, predator = false, weight = 4, speed = 5,
		fact = "Every zebra has a unique stripe pattern, just like a fingerprint.",
		look = { kind = "quad", body = V(1.9, 1.9, 4), head = V(1.1, 1.2, 1.9), leg = 2.1, neck = true, pointyEars = true,
			color = RGB(250, 250, 248), stripes = RGB(30, 30, 34), muzzle = RGB(60, 60, 66), hoof = RGB(40, 40, 44), tail = true },
	},
	Penguin = {
		name = "Penguin", plural = "Penguins", biome = "Polar", diet = "Carnivore (fish)",
		cost = 150, appeal = 4, space = 3, groupMin = 3, groupMax = 12,
		prey = true, predator = false, weight = 4, speed = 2,
		fact = "In the wild, penguins and polar bears never meet: one lives near the South Pole, the other near the North Pole!",
		look = { kind = "penguin", body = V(1.5, 2.1, 1.3), color = RGB(40, 46, 66), belly = RGB(250, 250, 250), beak = RGB(255, 165, 40) },
	},
	Lion = {
		name = "Lion", plural = "Lions", biome = "Savanna", diet = "Carnivore",
		cost = 450, appeal = 9, space = 10, groupMin = 2, groupMax = 6,
		prey = false, predator = true, weight = 2, speed = 4,
		fact = "Lions are the only big cats that live in groups, called prides.",
		look = { kind = "quad", body = V(2.3, 2, 4.4), head = V(1.6, 1.6, 1.6), leg = 1.8,
			color = RGB(232, 176, 90), mane = RGB(176, 96, 40), muzzle = RGB(250, 225, 170), tail = true },
	},
	Jaguar = {
		name = "Jaguar", plural = "Jaguars", biome = "Forest", diet = "Carnivore",
		cost = 550, appeal = 10, space = 12, groupMin = 1, groupMax = 1,
		prey = false, predator = true, weight = 1.5, speed = 4,
		fact = "The jaguar is the biggest cat in the Americas, and unlike most cats, it loves to swim.",
		look = { kind = "quad", body = V(2, 1.8, 4.2), head = V(1.45, 1.35, 1.45), leg = 1.5,
			color = RGB(240, 176, 70), spots = RGB(60, 40, 24), muzzle = RGB(252, 236, 200), tail = true },
	},
	Toucan = {
		name = "Toucan", plural = "Toucans", biome = "Forest", diet = "Omnivore (fruit)",
		cost = 200, appeal = 5, space = 3, groupMin = 2, groupMax = 6,
		prey = true, predator = false, weight = 3, speed = 2.5,
		fact = "A toucan's huge, colorful bill looks heavy, but it is light and full of air pockets. It even helps the bird stay cool.",
		look = {},
	},
	PolarBear = {
		name = "Polar Bear", plural = "Polar Bears", biome = "Polar", diet = "Carnivore",
		cost = 800, appeal = 12, space = 16, groupMin = 1, groupMax = 1,
		prey = false, predator = true, weight = 1, speed = 3,
		fact = "Under its white fur, a polar bear's skin is black, which helps it soak up the sun's heat.",
		look = { kind = "quad", body = V(3, 2.6, 5), head = V(1.7, 1.55, 1.9), leg = 2,
			color = RGB(250, 250, 244), muzzle = RGB(236, 230, 214) },
	},
}
Config.SpeciesOrder = { "Capybara", "Zebra", "Penguin", "Toucan", "Lion", "Jaguar", "PolarBear" }

-- Sprint 1 (lançamento): biomas Jungle e Volcanic e economia de longo prazo ------------------
-- income = moedas por segundo de um animal Common/Normal 100% feliz. O tempo para o animal se
-- pagar cresce devagar (5 min no início, ~25 min no topo), e os preços vão de 60 a 2,5 milhões.
local function species(id, def)
	def.look = def.look or {}
	Config.Species[id] = def
end
species("Gorilla", {
	name = "Gorilla", plural = "Gorillas", biome = "Jungle", diet = "Herbivore",
	cost = 20000, appeal = 7, space = 8, groupMin = 2, groupMax = 6, prey = false, predator = false, weight = 2.5, speed = 3,
	fact = "Gorillas share about 98% of their DNA with humans and live in family groups led by a silverback.",
})
species("Panda", {
	name = "Panda", plural = "Pandas", biome = "Jungle", diet = "Herbivore (bamboo)",
	cost = 45000, appeal = 8, space = 6, groupMin = 1, groupMax = 3, prey = true, predator = false, weight = 2, speed = 2.5,
	fact = "Pandas spend up to 14 hours a day eating bamboo, and newborns are smaller than a stick of butter.",
})
species("Salamander", {
	name = "Fire Salamander", plural = "Fire Salamanders", biome = "Volcanic", diet = "Carnivore (insects)",
	cost = 100000, appeal = 8, space = 3, groupMin = 2, groupMax = 8, prey = true, predator = false, weight = 2, speed = 2,
	fact = "Fire salamanders got their name from old legends that said they could walk through flames.",
})
species("LavaTurtle", {
	name = "Lava Turtle", plural = "Lava Turtles", biome = "Volcanic", diet = "Omnivore",
	cost = 250000, appeal = 9, space = 5, groupMin = 1, groupMax = 4, prey = false, predator = false, weight = 1.5, speed = 1.2,
	fact = "A lava turtle's shell glows when it is warm, like rocks fresh out of a volcano.",
})
species("Phoenix", {
	name = "Phoenix", plural = "Phoenixes", biome = "Volcanic", diet = "Omnivore (fruit)",
	cost = 750000, appeal = 10, space = 8, groupMin = 1, groupMax = 2, prey = false, predator = false, weight = 0.8, speed = 3,
	fact = "Legends say the phoenix is reborn from its own ashes every few hundred years.",
})
species("MagmaDragon", {
	name = "Magma Dragon", plural = "Magma Dragons", biome = "Volcanic", diet = "Carnivore",
	cost = 2500000, appeal = 12, space = 16, groupMin = 1, groupMax = 1, prey = false, predator = true, weight = 0.4, speed = 2.5,
	fact = "Magma dragons sleep inside warm volcanoes and are the rarest animals any zoo can rescue.",
})
Config.Species.Toucan.biome = "Jungle"
Config.Species.Jaguar.biome = "Jungle"
-- { preço, renda/s, chance no Resgate }
local BALANCE = {
	Capybara = { 60, 0.2, 0 }, Zebra = { 250, 0.7, 5 }, Penguin = { 400, 1, 5 }, Toucan = { 900, 2, 4 },
	Lion = { 2000, 4, 4 }, Jaguar = { 4500, 8, 3 }, PolarBear = { 9000, 14, 3 }, Gorilla = { 20000, 28, 2.5 },
	Panda = { 45000, 55, 2 }, Salamander = { 100000, 110, 2 }, LavaTurtle = { 250000, 240, 1.5 },
	Phoenix = { 750000, 620, 0.8 }, MagmaDragon = { 2500000, 1700, 0.4 },
}
for id, b in pairs(BALANCE) do
	local sp = Config.Species[id]
	sp.cost, sp.income, sp.weight = b[1], b[2], b[3]
end
Config.SpeciesOrder = { "Capybara", "Zebra", "Penguin", "Toucan", "Lion", "Jaguar", "PolarBear", "Gorilla", "Panda", "Salamander", "LavaTurtle", "Phoenix", "MagmaDragon" }

-- Decoração -------------------------------------------------------------
-- size: células (1 = 4x4 studs, 2 = 8x8) | habitat: dá diversão dentro de um recinto desse bioma
-- ("any" = qualquer bioma) | appeal: atratividade quando colocado fora dos recintos
Config.DecorCategories = { "Paths", "Habitat", "Nature", "Props", "Buildings" }
Config.Decor = {
	PathSand = { name = "Sand Path", cost = 2, size = 1, category = "Paths" },
	PathStone = { name = "Stone Path", cost = 3, size = 1, category = "Paths" },
	Acacia = { name = "Acacia Tree", cost = 40, size = 2, category = "Habitat", habitat = "Savanna", appeal = 1 },
	TallGrass = { name = "Tall Grass", cost = 8, size = 1, category = "Habitat", habitat = "Savanna" },
	Oak = { name = "Oak Tree", cost = 40, size = 2, category = "Habitat", habitat = "Forest", appeal = 1 },
	Log = { name = "Fallen Log", cost = 15, size = 1, category = "Habitat", habitat = "Forest" },
	IceBlock = { name = "Ice Block", cost = 25, size = 1, category = "Habitat", habitat = "Polar" },
	SnowPile = { name = "Snow Pile", cost = 10, size = 1, category = "Habitat", habitat = "Polar" },
	Rock = { name = "Big Rock", cost = 20, size = 1, category = "Habitat", habitat = "any" },
	Pond = { name = "Pond", cost = 50, size = 2, category = "Habitat", habitat = "any", appeal = 1 },
	Ball = { name = "Toy Ball", cost = 30, size = 1, category = "Habitat", habitat = "any" },
	Flowers = { name = "Flower Bed", cost = 10, size = 1, category = "Nature", appeal = 1 },
	Bush = { name = "Bush", cost = 12, size = 1, category = "Nature", habitat = "Forest", appeal = 1 },
	Pine = { name = "Pine Tree", cost = 35, size = 2, category = "Nature", appeal = 1 },
	Bench = { name = "Bench", cost = 15, size = 1, category = "Props", appeal = 1 },
	Lamp = { name = "Lamp Post", cost = 20, size = 1, category = "Props", appeal = 1 },
	Balloons = { name = "Balloon Cart", cost = 60, size = 1, category = "Props", appeal = 2 },
	Fountain = { name = "Fountain", cost = 120, size = 2, category = "Props", appeal = 4 },
}
Config.DecorOrder = {
	"PathSand", "PathStone",
	"Acacia", "TallGrass", "Oak", "Log", "IceBlock", "SnowPile", "Rock", "Pond", "Ball",
	"Flowers", "Bush", "Pine",
	"Bench", "Lamp", "Balloons", "Fountain",
}
-- Loja Zoo Decor & Builds: construções de parque e mobiliário (só fora dos habitats as construções)
local NEW_DECOR = {
	{ "GiftShop", { name = "Gift Shop", cost = 600, size = 4, category = "Buildings", appeal = 6, outside = true } },
	{ "SnackStand", { name = "Snack Stand", cost = 350, size = 3, category = "Buildings", appeal = 4, outside = true } },
	{ "Watchtower", { name = "Watchtower", cost = 450, size = 3, category = "Buildings", appeal = 5, outside = true } },
	{ "ParkGazebo", { name = "Gazebo", cost = 500, size = 4, category = "Buildings", appeal = 5, outside = true } },
	{ "ArchSavanna", { name = "Savanna Archway", cost = 250, size = 3, category = "Buildings", appeal = 3, outside = true } },
	{ "ArchForest", { name = "Forest Archway", cost = 250, size = 3, category = "Buildings", appeal = 3, outside = true } },
	{ "ArchPolar", { name = "Polar Archway", cost = 250, size = 3, category = "Buildings", appeal = 3, outside = true } },
	{ "ParkBench", { name = "Park Bench", cost = 40, size = 2, category = "Props", appeal = 2 } },
	{ "TrashBin", { name = "Paw Trash Bin", cost = 15, size = 1, category = "Props", appeal = 1 } },
	{ "GrandFountain", { name = "Grand Fountain", cost = 300, size = 3, category = "Props", appeal = 5 } },
	{ "GoldenStatue", { name = "Golden Lion Statue", cost = 400, size = 2, category = "Props", appeal = 5 } },
	{ "StoneStatue", { name = "Stone Bear Statue", cost = 200, size = 2, category = "Props", appeal = 3 } },
}
for _, entry in ipairs(NEW_DECOR) do
	Config.Decor[entry[1]] = entry[2]
	table.insert(Config.DecorOrder, entry[1])
end

-- Geometria da grade ---------------------------------------------------
function Config.RectToLocal(x, z, w, d)
	local half = Config.GRID * Config.CELL / 2
	return (x + w / 2) * Config.CELL - half, (z + d / 2) * Config.CELL - half
end

function Config.RectsOverlap(ax, az, aw, ad, bx, bz, bw, bd)
	return ax < bx + bw and bx < ax + aw and az < bz + bd and bz < az + ad
end

function Config.RectInside(ix, iz, iw, id, ox, oz, ow, od)
	return ix >= ox and iz >= oz and ix + iw <= ox + ow and iz + id <= oz + od
end

function Config.EnclosureCost(w, d)
	return Config.ENCLOSURE_BASE_COST + Config.ENCLOSURE_CELL_COST * w * d
end

-- Recinto que contém totalmente o retângulo (ou nil)
function Config.FindEnclosureContaining(enclosures, x, z, size)
	for id, e in pairs(enclosures) do
		if Config.RectInside(x, z, size, size, e.x, e.z, e.w, e.d) then
			return id
		end
	end
	return nil
end

-- state = { enclosures = {...}, decor = {...} } (dados do servidor ou estado do cliente)
function Config.CheckEnclosureSpot(state, x, z, w, d)
	if w < Config.ENCLOSURE_MIN or d < Config.ENCLOSURE_MIN then
		return false, "Habitats must be at least 3x3"
	end
	if w > Config.ENCLOSURE_MAX or d > Config.ENCLOSURE_MAX then
		return false, "Habitats can be at most 12x12"
	end
	if x < 0 or z < 0 or x + w > Config.GRID or z + d > Config.GRID then
		return false, "Build inside your land"
	end
	if not state then return true end
	for _, e in pairs(state.enclosures) do
		if Config.RectsOverlap(x, z, w, d, e.x, e.z, e.w, e.d) then
			return false, "There is already a habitat here"
		end
	end
	for _, dec in pairs(state.decor or {}) do
		local def = Config.Decor[dec.item]
		local s = def and def.size or 1
		if Config.RectsOverlap(x, z, w, d, dec.x, dec.z, s, s) then
			if def and def.category == "Paths" then
				return false, "Remove the path first"
			elseif not Config.RectInside(dec.x, dec.z, s, s, x, z, w, d) then
				return false, "A decoration is in the way"
			end
		end
	end
	return true
end

-- Retorna ok, motivo, id do recinto onde a decoração fica (ou nil)
function Config.CheckDecorSpot(state, item, x, z, ignoreId)
	local def = Config.Decor[item]
	if not def then return false, "Unknown item" end
	local s = def.size
	if x < 0 or z < 0 or x + s > Config.GRID or z + s > Config.GRID then
		return false, "Place it inside your land"
	end
	if not state then return true end
	for id, dec in pairs(state.decor or {}) do
		if id ~= ignoreId then
			local ds = Config.Decor[dec.item] and Config.Decor[dec.item].size or 1
			if Config.RectsOverlap(x, z, s, s, dec.x, dec.z, ds, ds) then
				return false, "Something is already here"
			end
		end
	end
	local inside = nil
	for id, e in pairs(state.enclosures) do
		if Config.RectsOverlap(x, z, s, s, e.x, e.z, e.w, e.d) then
			if Config.RectInside(x, z, s, s, e.x, e.z, e.w, e.d) then
				inside = id
			else
				return false, "Place it fully inside or outside a habitat"
			end
		end
	end
	if def.category == "Paths" and inside then
		return false, "Paths go outside habitats"
	end
	if def.outside and inside then
		return false, "Build it outside habitats"
	end
	return true, nil, inside
end

function Config.Face(h)
	if h >= 80 then return "😄" elseif h >= 60 then return "🙂" elseif h >= 40 then return "😐" end
	return "😟"
end

function Config.GroupText(s)
	if s.groupMax == 1 then return "Solitary" end
	return string.format("Groups of %d-%d", s.groupMin, s.groupMax)
end

-- Raridades e mutações ----------------------------------------------------------
-- income = multiplica a renda por segundo do animal; price = multiplica o preço no resgate;
-- scale = tamanho do modelo (Rare+ até 1.35x; Giant 1.4x). weight = chance nas ofertas.
Config.INCOME_PER_APPEAL = 0.1 -- moedas/s por ponto de atratividade da espécie (animal 100% feliz)
-- Sem visitantes, a decoração fora dos recintos aumenta a renda de todos os animais
Config.APPEAL_INCOME_BONUS = 0.02 -- +2% por ponto de atratividade
Config.MAX_APPEAL_INCOME_BONUS = 0.5 -- até +50%

Config.Rarities = {
	Common = { name = "Common", color = RGB(170, 170, 182), weight = 52, income = 1, price = 1, scale = 1 },
	Rare = { name = "Rare", color = RGB(70, 140, 255), weight = 27, income = 1.5, price = 1.6, scale = 1.1 },
	Epic = { name = "Epic", color = RGB(170, 80, 240), weight = 13, income = 2.5, price = 2.6, scale = 1.2, highlight = true },
	Legendary = { name = "Legendary", color = RGB(255, 170, 30), weight = 3.5, income = 4, price = 4, scale = 1.3, highlight = true, sparkles = true, event = true },
	Mythic = { name = "Mythic", color = RGB(255, 70, 140), weight = 1, income = 7, price = 6, scale = 1.35, highlight = true, sparkles = true, event = true },
}
Config.RarityOrder = { "Common", "Rare", "Epic", "Legendary", "Mythic" }

Config.Mutations = {
	Normal = { name = "Normal", color = RGB(200, 200, 205), weight = 78, income = 1, price = 1, scale = 1 },
	Giant = { name = "Giant", color = RGB(110, 200, 80), weight = 8, income = 2, price = 1.5, scale = 1.4 },
	Golden = { name = "Golden", color = RGB(255, 196, 40), weight = 7, income = 3, price = 2, scale = 1 },
	Frost = { name = "Frost", color = RGB(140, 210, 255), weight = 5, income = 2.5, price = 1.8, scale = 1 },
	Rainbow = { name = "Rainbow", color = RGB(255, 120, 200), weight = 2, income = 5, price = 3, scale = 1 },
}
Config.MutationOrder = { "Normal", "Giant", "Golden", "Frost", "Rainbow" }

-- Clima dinâmico ------------------------------------------------------------------
-- Eventos de 2 minutos entre períodos de céu limpo. Durante um evento, animais nos habitats
-- podem ganhar a mutação de clima dele; mutações de clima diferentes se acumulam (multiplicam).
Config.WEATHER_EVENT_SECONDS = 120
Config.WEATHER_GAP_MIN, Config.WEATHER_GAP_MAX = 300, 480 -- céu limpo entre eventos (s)
Config.WEATHER_TICK = 10 -- a cada quantos segundos o clima tenta mutar os animais
Config.Weathers = {
	Clear = { name = "Clear", icon = "☀️" },
	Rain = { name = "Rain", icon = "🌧️", weight = 40, mutation = "Soaked", chance = 0.12 },
	Thunderstorm = { name = "Thunderstorm", icon = "⛈️", weight = 25, mutation = "Electrified", chance = 0.08 },
	Starlight = { name = "Starlight Night", icon = "🌟", weight = 22, mutation = "Starlight", chance = 0.07 },
	Meteor = { name = "Meteor Shower", icon = "🌠", weight = 13, mutation = "Cosmic", chance = 0.05 },
}
Config.WeatherOrder = { "Clear", "Rain", "Thunderstorm", "Starlight", "Meteor" }
Config.WeatherMutations = {
	Soaked = { name = "Soaked", color = RGB(80, 160, 240), income = 1.5 },
	Electrified = { name = "Electrified", color = RGB(250, 210, 40), income = 2 },
	Starlight = { name = "Starlight", color = RGB(255, 236, 150), income = 2.5 },
	Cosmic = { name = "Cosmic", color = RGB(170, 90, 255), income = 4 },
}
-- teto das mutações de clima somadas (sem teto, as 4 juntas dariam x30)
Config.WEATHER_STACK_CAP = 6
Config.WeatherMutationOrder = { "Soaked", "Electrified", "Starlight", "Cosmic" }

function Config.WeatherMultiplier(weather)
	local m = 1
	if type(weather) == "table" then
		for _, id in ipairs(weather) do
			local w = Config.WeatherMutations[id]
			if w then m *= w.income end
		end
	end
	return math.min(m, Config.WEATHER_STACK_CAP)
end

function Config.IncomeMultiplier(rarity, mutation, weather)
	local r = Config.Rarities[rarity] or Config.Rarities.Common
	local m = Config.Mutations[mutation] or Config.Mutations.Normal
	return r.income * m.income * Config.WeatherMultiplier(weather)
end

-- Renda por segundo de um animal 100% feliz (o servidor multiplica pela felicidade)
function Config.AnimalIncome(species, rarity, mutation, weather)
	local s = Config.Species[species]
	if not s then return 0 end
	return (s.income or s.appeal * Config.INCOME_PER_APPEAL) * Config.IncomeMultiplier(rarity, mutation, weather)
end

function Config.OfferPrice(species, rarity, mutation)
	local s = Config.Species[species]
	local r = Config.Rarities[rarity] or Config.Rarities.Common
	local m = Config.Mutations[mutation] or Config.Mutations.Normal
	return math.floor(s.cost * r.price * m.price / 5 + 0.5) * 5
end

function Config.VariantScale(rarity, mutation)
	local r = Config.Rarities[rarity] or Config.Rarities.Common
	local m = Config.Mutations[mutation] or Config.Mutations.Normal
	return r.scale * m.scale
end

-- Central de Resgate: ofertas determinísticas por rotação (servidor e cliente calculam igual)
local RunService = game:GetService("RunService")
-- Relógio da rotação: hora do servidor + um deslocamento que só o servidor define
-- (o admin usa para começar uma rotação nova na hora). Cliente e servidor leem o mesmo atributo.
function Config.RotationTime(now)
	return now + (workspace:GetAttribute("RotationTimeShift") or 0)
end

function Config.GetRotationIndex(now)
	local index = math.floor(Config.RotationTime(now) / Config.ROTATION_SECONDS)
	-- Só no Studio: permite testar uma rotação específica (atributo definido no servidor)
	if RunService:IsStudio() then
		index += workspace:GetAttribute("DebugRotationOffset") or 0
	end
	return index
end

local function weighted(rng, order, defs)
	local total = 0
	for _, k in ipairs(order) do total += defs[k].weight end
	local r = rng:NextNumber() * total
	for _, k in ipairs(order) do
		r -= defs[k].weight
		if r <= 0 then return k end
	end
	return order[1]
end

function Config.GetOffers(index)
	local rng = Random.new(index * 7919 + 17)
	-- vaga 1: capivara comum, sempre (opção barata para quem está começando)
	local offers = { { species = "Capybara", stock = 4, rarity = "Common", mutation = "Normal" } }
	local pool = {}
	for _, id in ipairs(Config.SpeciesOrder) do
		if Config.Species[id].weight > 0 then table.insert(pool, id) end
	end
	while #offers < Config.OFFERS_PER_ROTATION and #pool > 0 do
		local total = 0
		for _, id in ipairs(pool) do total += Config.Species[id].weight end
		local r = rng:NextNumber() * total
		local pick = #pool
		for i, id in ipairs(pool) do
			r -= Config.Species[id].weight
			if r <= 0 then pick = i break end
		end
		local id = table.remove(pool, pick)
		local s = Config.Species[id]
		local rarity = weighted(rng, Config.RarityOrder, Config.Rarities)
		local mutation = weighted(rng, Config.MutationOrder, Config.Mutations)
		local stock
		if Config.Rarities[rarity].event then
			stock = 1
		else
			stock = s.groupMin > 1 and rng:NextInteger(s.groupMin, s.groupMin + 2) or 1
		end
		table.insert(offers, { species = id, stock = stock, rarity = rarity, mutation = mutation })
	end
	return offers
end

-- Melhor raridade "de evento" (Legendary/Mythic) de uma rotação, ou nil
function Config.RotationEvent(index)
	local best, bestRank = nil, 0
	for _, o in ipairs(Config.GetOffers(index)) do
		local rank = table.find(Config.RarityOrder, o.rarity) or 0
		if Config.Rarities[o.rarity].event and rank > bestRank then
			best, bestRank = o, rank
		end
	end
	return best
end

-- Expansão de lotes ----------------------------------------------------------------------
-- O terreno (32x32 células) é dividido por muros internos. Cada muro ocupa uma faixa de 1 célula
-- que nunca é construível, então nada atravessa os muros. Regiões (células, x 0-31 / z 0-31,
-- z = 31 é a frente, junto ao portão):
--   Main (inicial): x 9-22, z 12-31 | West: x 0-7 | East: x 24-31 | North: x 9-22, z 0-10
--   faixas de muro: x = 8 (WallWest), x = 23 (WallEast), z = 11 com x 9-22 (WallNorth)
Config.Wings = {
	West = { name = "West Wing", x = 0, z = 0, w = 8, d = 32 },
	East = { name = "East Wing", x = 24, z = 0, w = 8, d = 32 },
	North = { name = "North Wing", x = 9, z = 0, w = 14, d = 11 },
}
Config.WingOrder = { "West", "East", "North" }
Config.WING_PRICES = { 5000, 50000, 500000 } -- 1ª, 2ª e 3ª ala, em qualquer ordem

function Config.CellRegion(cx, cz)
	if cx < 0 or cz < 0 or cx >= Config.GRID or cz >= Config.GRID then return nil end
	if cx <= 7 then return "West" end
	if cx >= 24 then return "East" end
	if cx == 8 then return "WallWest" end
	if cx == 23 then return "WallEast" end
	if cz <= 10 then return "North" end
	if cz == 11 then return "WallNorth" end
	return "Main"
end

function Config.UnlockedCount(state)
	local n = 0
	for _, id in ipairs(Config.WingOrder) do
		if state and state.expansions and state.expansions[id] then n += 1 end
	end
	return n
end

function Config.WingPrice(state)
	return Config.WING_PRICES[math.min(Config.UnlockedCount(state) + 1, #Config.WING_PRICES)]
end

-- Toda célula do retângulo precisa estar numa região liberada (e nenhuma em faixa de muro)
function Config.CheckExpansion(state, x, z, w, d)
	if not state then return true end
	for cx = x, x + w - 1 do
		for cz = z, z + d - 1 do
			local r = Config.CellRegion(cx, cz)
			if r and r:sub(1, 4) == "Wall" then return false, "You can't build on the wall" end
			if r and r ~= "Main" and not (state.expansions and state.expansions[r]) then
				return false, "Unlock this wing first"
			end
		end
	end
	return true
end

local baseEnclosureCheck = Config.CheckEnclosureSpot
function Config.CheckEnclosureSpot(state, x, z, w, d, ...)
	local ok, why = Config.CheckExpansion(state, x, z, w, d)
	if not ok then return false, why end
	return baseEnclosureCheck(state, x, z, w, d, ...)
end

local baseDecorCheck = Config.CheckDecorSpot
function Config.CheckDecorSpot(state, item, x, z, ignoreId)
	local def = Config.Decor[item]
	if def then
		local ok, why = Config.CheckExpansion(state, x, z, def.size, def.size)
		if not ok then return false, why end
	end
	return baseDecorCheck(state, item, x, z, ignoreId)
end

-- Retenção: ganhos offline, quests e ZooDex ------------------------------------------------
Config.OFFLINE_CAP = 6 * 3600   -- no máximo 6 horas contam
Config.OFFLINE_RATE = 0.5       -- offline rende 50% da renda normal
Config.LUCK_MINUTES = 10        -- bônus de sorte das quests
Config.LUCK_MUTATION_CHANCE = 0.35 -- com sorte: chance de o animal adotado ganhar uma mutação
Config.LUCK_RARITY_CHANCE = 0.25   -- com sorte: chance de subir 1 raridade

-- tipo -> texto (chave do Localization) e faixa de meta
Config.QuestTypes = {
	adopt = { text = "Adopt %d animals", min = 2, max = 5 },
	decor = { text = "Place %d decorations", min = 4, max = 10 },
	feed = { text = "Feed your animals %d times", min = 2, max = 5 },
	habitat = { text = "Build %d new habitats", min = 1, max = 2 },
	weather = { text = "Witness %d special weather event", min = 1, max = 1 },
	earn = { text = "Earn %s coins", min = 0, max = 0 }, -- meta calculada pela renda do jogador
}
Config.QuestOrder = { "adopt", "decor", "feed", "habitat", "weather", "earn" }

-- ZooDex: +10% de renda permanente por bioma com todos os animais descobertos
Config.DEX_BIOME_BONUS = 0.10
function Config.DexBiomeComplete(dex, biome)
	local any = false
	for _, id in ipairs(Config.SpeciesOrder) do
		if Config.Species[id].biome == biome then
			any = true
			if not (dex and dex[id]) then return false end
		end
	end
	return any
end
function Config.DexBonusMultiplier(dex)
	local m = 1
	for _, biome in ipairs(Config.BiomeOrder) do
		if Config.DexBiomeComplete(dex, biome) then m += Config.DEX_BIOME_BONUS end
	end
	return m
end

return Config
