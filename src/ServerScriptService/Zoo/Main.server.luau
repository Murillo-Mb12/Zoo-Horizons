-- Servidor principal do zoológico: terrenos, recintos, decoração, animais, visitantes e salvamento.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Zoo = ReplicatedStorage:WaitForChild("Zoo")
local Config = require(Zoo:WaitForChild("Config"))
local Happiness = require(script.Parent:WaitForChild("Happiness"))
local Data = require(script.Parent:WaitForChild("Data"))
local Badges = require(script.Parent:WaitForChild("BadgeManager"))
local Leaderboards = require(script.Parent:WaitForChild("Leaderboards"))
local Builders = require(Zoo:WaitForChild("Builders"))
local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")

local RGB = Color3.fromRGB

-- Remotes ---------------------------------------------------------------
local remotes = Zoo:FindFirstChild("Remotes") or Instance.new("Folder")
remotes.Name = "Remotes"
remotes.Parent = Zoo
local function remote(class, name)
	local r = remotes:FindFirstChild(name)
	if not r then
		r = Instance.new(class)
		r.Name = name
		r.Parent = remotes
	end
	return r
end
local Request = remote("RemoteFunction", "Request")
local StateEvent = remote("RemoteEvent", "State")
local Notify = remote("RemoteEvent", "Notify")
local AdminRemote = remote("RemoteFunction", "Admin")

local map = workspace:WaitForChild("Map")
local plotsFolder = map:WaitForChild("Plots")
local rescueCenter = map:WaitForChild("CentralDeResgate")

local sessions = {} -- [player] = { data, canSave, plot, eval, lastRequest, dirty }

local function notify(player, text, kind)
	Notify:FireClient(player, { text = text, kind = kind or "info" })
end

-- Terrenos ----------------------------------------------------------------
local function setSign(plot, text)
	for _, name in ipairs({ "SignGui", "SignGuiInside" }) do
		local g = plot.SignBeam:FindFirstChild(name)
		if g then g.Text.Text = text end
	end
end

local function updateGateSign(s)
	local likes = tonumber(s.data.likes) or 0
	setSign(s.plot, string.format("%s's Zoo  ❤️ %d", s.player.DisplayName, likes))
	s.player:SetAttribute("ZooLikes", likes)
end

local function clearPlot(plot)
	for _, name in ipairs({ "Enclosures", "Decor" }) do
		plot[name]:ClearAllChildren()
	end
end

local function claimPlot(player)
	for i = 1, #plotsFolder:GetChildren() do
		local plot = plotsFolder:FindFirstChild("Plot" .. i)
		if plot and plot:GetAttribute("OwnerUserId") == 0 then
			plot:SetAttribute("OwnerUserId", player.UserId)
			setSign(plot, player.DisplayName .. "'s Zoo")
			return plot
		end
	end
	return nil
end

local function releasePlot(plot)
	clearPlot(plot)
	plot:SetAttribute("OwnerUserId", 0)
	setSign(plot, "Empty Plot")
end

local function teleportTo(player, cf)
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if root then
		root.CFrame = cf
	end
end

local function teleportHome(player)
	local s = sessions[player]
	if s and s.plot then
		teleportTo(player, s.plot.Entrance.CFrame * CFrame.new(0, 3, 0))
	end
end

local function teleportRescue(player)
	local s = sessions[player]
	local desk = rescueCenter:FindFirstChild("Balcao")
	if not desk then return end
	-- vai para o balcão do lado do terreno do jogador
	local best, bestDist = desk, math.huge
	for _, d in ipairs(rescueCenter:GetChildren()) do
		if d.Name == "Balcao" and s and s.plot then
			local dist = (d.Position - s.plot.Base.Position).Magnitude
			if dist < bestDist then best, bestDist = d, dist end
		end
	end
	local side = best.Position.Z >= 0 and 1 or -1
	local pos = best.Position + Vector3.new(0, 1.5, side * 6)
	teleportTo(player, CFrame.lookAt(pos, Vector3.new(best.Position.X, pos.Y, best.Position.Z)))
end

-- Avaliação e estado ---------------------------------------------------
local function evaluate(s)
	s.eval = Happiness.Zoo(s.data)
	-- Admin: "Felicidade 100%" força todos os recintos ao máximo enquanto estiver ligado (só nesta sessão)
	if s.adminMaxHappy then
		for _, r in pairs(s.eval.enclosures) do
			for _, sr in pairs(r.species) do
				sr.total = 100
				sr.issues = {}
				for key, max in pairs(Config.HappinessMax) do sr.parts[key] = max end
				sr.parts.Neighbors = 0
			end
			if r.count > 0 then r.average = 100 end
		end
		if s.eval.count > 0 then
			s.eval.average = 100
			s.eval.stars = 5
		end
	end
	return s.eval
end

local function snapshot(s)
	local data, eval = s.data, s.eval or evaluate(s)
	local enclosures = {}
	for id, enc in pairs(data.enclosures) do
		enclosures[id] = {
			id = id, x = enc.x, z = enc.z, w = enc.w, d = enc.d, biome = enc.biome,
			animals = enc.animals, food = math.floor(enc.food + 0.5), keeper = enc.keeper,
			eval = eval.enclosures[id],
		}
	end
	return {
		coins = data.coins,
		plot = s.plot and s.plot.Name or nil,
		enclosures = enclosures,
		decor = data.decor,
		inventory = data.inventory,
		rescue = data.rescue,
		stars = eval.stars, average = eval.average, count = eval.count,
		appeal = eval.appeal, ticketBonus = eval.ticketBonus,
		incomePerSec = s.incomePerSec or 0,
		settings = data.settings,
		expansions = data.expansions,
		likes = data.likes or 0,
		likesGiven = data.likesGiven,
		today = math.floor(os.time() / 86400),
		quests = data.quests,
		dex = data.dex,
		luckUntil = data.luckUntil,
		serverTime = os.time(),
		pendingOffline = data.pendingOffline,
		pendingOfflineSeconds = data.pendingOfflineSeconds,
		canSave = s.canSave,
	}
end

local function sendState(player)
	local s = sessions[player]
	if s then
		StateEvent:FireClient(player, snapshot(s))
	end
end

-- Renderização -------------------------------------------------------------
local function enclosureModel(s, encId)
	return s.plot.Enclosures:FindFirstChild(encId)
end

local function updateEnclosureVisual(s, enc)
	local model = enclosureModel(s, enc.id)
	if not model then return end
	local food = model:FindFirstChild("Food")
	if food then
		local bits = food:GetChildren()
		local visible = math.ceil(enc.food / 100 * #bits)
		for i, bit in ipairs(bits) do
			bit.Transparency = i <= visible and 0 or 1
		end
	end
	local label = model.Floor.Sign.Text
	local biome = Config.Biomes[enc.biome]
	local r = s.eval and s.eval.enclosures[enc.id]
	local text
	if r and r.count > 0 then
		text = string.format("%s %s  %s %d%%", biome.icon, biome.name, Config.Face(r.average), r.average)
	else
		text = string.format("%s %s  (empty)", biome.icon, biome.name)
	end
	if label.Text ~= text then label.Text = text end
end

local function spawnAnimal(s, enc, animal, model)
	model = model or enclosureModel(s, enc.id)
	if not model then return end
	local cf, W, D = Builders.EnclosureCFrame(s.plot, enc)
	local floorTop = cf * CFrame.new(0, Builders.FLOOR_TOP, 0)
	local am = Builders.Animal(animal.species, animal.rarity, animal.mutation)
	am.Name = animal.id
	for _, w in ipairs(animal.weather or {}) do Builders.ApplyWeatherMutation(am, w) end
	am:SetAttribute("Species", animal.species)
	am:SetAttribute("Guid", animal.guid)
	am:SetAttribute("OwnerUserId", animal.ownerUserId)
	-- skill zoo-grid-rules: alvo fica a pelo menos 1.5 stud da cerca (ou o raio do animal, se maior)
	local margin = math.max(1.5, am:GetAttribute("Radius") or 1.5)
	local rx, rz = math.max(0.25, W / 2 - margin), math.max(0.25, D / 2 - margin)
	am:PivotTo(floorTop * CFrame.new(math.random() * 2 * rx - rx, 0, math.random() * 2 * rz - rz) * CFrame.Angles(0, math.random() * math.pi * 2, 0))
	am:SetAttribute("NextMove", os.clock() + math.random() * 3)
	-- trajeto atual (o cliente anima a partir destes atributos; parado = origem e destino iguais)
	local pivot = am:GetPivot()
	local _, yaw = pivot:ToEulerAnglesYXZ()
	am:SetAttribute("WalkFrom", pivot.Position)
	am:SetAttribute("WalkTo", pivot.Position)
	am:SetAttribute("WalkStart", 0)
	am:SetAttribute("WalkTime", 0)
	am:SetAttribute("FromYaw", yaw)
	am:SetAttribute("ToYaw", yaw)
	am.Parent = model.Animals
end

local function renderEnclosure(s, enc)
	local old = enclosureModel(s, enc.id)
	if old then old:Destroy() end
	local model = Builders.Enclosure(s.plot, enc, s.player.UserId)
	for _, animal in ipairs(enc.animals) do
		spawnAnimal(s, enc, animal, model)
	end
	model.Parent = s.plot.Enclosures
	updateEnclosureVisual(s, enc)
end

local function decorCFrame(s, dec)
	local def = Config.Decor[dec.item]
	local base = s.plot.Base
	local lx, lz = Config.RectToLocal(dec.x, dec.z, def.size, def.size)
	local y = base.Size.Y / 2
	if Config.FindEnclosureContaining(s.data.enclosures, dec.x, dec.z, def.size) then
		y += Builders.FLOOR_TOP
	end
	return base.CFrame * CFrame.new(lx, y, lz) * CFrame.Angles(0, (dec.rot or 0) * math.pi / 2, 0)
end

local function renderDecor(s, dec)
	local old = s.plot.Decor:FindFirstChild(dec.id)
	if old then old:Destroy() end
	local m = Builders.Decor(dec.item, decorCFrame(s, dec))
	m.Name = dec.id
	m:SetAttribute("DecorId", dec.id)
	-- construções: paredes, pisos e colunas marcadas como Solid têm colisão
	for _, p in ipairs(m:GetDescendants()) do
		if p:IsA("BasePart") and p:GetAttribute("Solid") then p.CanCollide = true end
	end
	m.Parent = s.plot.Decor
end

-- Re-renderiza a decoração que estiver dentro de um retângulo (muda de altura quando um recinto aparece/some)
local function rerenderDecorIn(s, x, z, w, d)
	for _, dec in pairs(s.data.decor) do
		local size = Config.Decor[dec.item].size
		if Config.RectsOverlap(dec.x, dec.z, size, size, x, z, w, d) then
			renderDecor(s, dec)
		end
	end
end

local function refreshAll(s)
	clearPlot(s.plot)
	evaluate(s)
	for _, enc in pairs(s.data.enclosures) do
		renderEnclosure(s, enc)
	end
	for _, dec in pairs(s.data.decor) do
		renderDecor(s, dec)
	end
end

-- Ações -------------------------------------------------------------------
local function isInt(v, lo, hi)
	return type(v) == "number" and v == math.floor(v) and v >= lo and v <= hi
end

local function newId(data, prefix)
	local id = prefix .. data.nextId
	data.nextId += 1
	return id
end

-- Todo animal adotado ganha um GUID único e o dono (CLAUDE.md, regra 5: base para eventos e trocas)
local function newAnimal(s, species, rarity, mutation)
	return {
		id = newId(s.data, "a"),
		guid = HttpService:GenerateGUID(false),
		ownerUserId = s.player.UserId,
		species = species,
		rarity = rarity,
		mutation = mutation,
	}
end

local function spend(s, amount)
	if s.adminInfiniteCash then return true end -- Admin: dinheiro infinito (só nesta sessão)
	if s.data.coins < amount then
		return false
	end
	s.data.coins -= amount
	return true
end

-- Retenção: ganhos offline, quests e ZooDex --------------------------------------------------
local questRng = Random.new()

-- renda por segundo agora (mesma conta do laço principal)
local function incomeNow(s)
	if not s.eval then return 0 end
	local zooBonus = (1 + math.min((s.eval.appeal or 0) * Config.APPEAL_INCOME_BONUS, Config.MAX_APPEAL_INCOME_BONUS)) * Config.DexBonusMultiplier(s.data.dex)
	local total = 0
	for id, enc in pairs(s.data.enclosures) do
		local r = s.eval.enclosures[id]
		for _, a in ipairs(enc.animals) do
			local sr = r and r.species[a.species]
			total += Config.AnimalIncome(a.species, a.rarity, a.mutation, a.weather) * (sr and sr.total / 100 or 0) * zooBonus
		end
	end
	return total
end

local function newQuest(s, avoid)
	local options = {}
	for _, t in ipairs(Config.QuestOrder) do if not avoid[t] then table.insert(options, t) end end
	local t = options[questRng:NextInteger(1, #options)]
	local def = Config.QuestTypes[t]
	local rate = math.max(1, incomeNow(s))
	local goal = t == "earn" and math.max(500, math.floor(rate * 300 / 100 + 0.5) * 100) or questRng:NextInteger(def.min, def.max)
	local reward
	if questRng:NextNumber() < 0.34 then
		reward = { kind = "luck", minutes = Config.LUCK_MINUTES }
	else
		reward = { kind = "coins", amount = math.max(300, math.floor(rate * 180 / 50 + 0.5) * 50) }
	end
	return { type = t, goal = goal, progress = 0, reward = reward }
end

local function ensureQuests(s)
	s.data.quests = type(s.data.quests) == "table" and s.data.quests or {}
	local valid = {}
	for _, q in ipairs(s.data.quests) do
		if type(q) == "table" and Config.QuestTypes[q.type] and type(q.goal) == "number" and type(q.reward) == "table" then
			q.progress = tonumber(q.progress) or 0
			table.insert(valid, q)
		end
	end
	s.data.quests = valid
	while #s.data.quests < 3 do
		local avoid = {}
		for _, q in ipairs(s.data.quests) do avoid[q.type] = true end
		table.insert(s.data.quests, newQuest(s, avoid))
	end
end

local function bumpQuest(s, qtype, amount)
	if not s or not s.data.quests then return end
	for _, q in ipairs(s.data.quests) do
		if q.type == qtype and q.progress < q.goal then
			q.progress = math.min(q.goal, q.progress + (amount or 1))
			s.dirty = true
			s.questsChanged = true
		end
	end
end

-- ZooDex: guarda espécie e variantes (mutação e clima) já obtidas
local function dexRecord(s, animal)
	s.data.dex = s.data.dex or {}
	local entry = s.data.dex[animal.species] or {}
	entry[animal.mutation or "Normal"] = true
	for _, w in ipairs(animal.weather or {}) do entry[w] = true end
	s.data.dex[animal.species] = entry
	Badges.CheckBiomes(s.player, s.data, Config)
end

-- ao entrar: quanto o zoo rendeu desde o último save (teto de 6 h, 50% da renda)
local function computeOffline(s)
	local last = tonumber(s.data.savedAt)
	if not last then return end
	local away = math.clamp(os.time() - last, 0, Config.OFFLINE_CAP)
	if away < 60 then return end
	local amount = math.floor(incomeNow(s) * away * Config.OFFLINE_RATE)
	if amount <= 0 then return end
	s.data.pendingOffline = (tonumber(s.data.pendingOffline) or 0) + amount
	s.data.pendingOfflineSeconds = away
	s.dirty = true
end

local Actions = {}

function Actions.PlaceEnclosure(s, args)
	local x, z, w, d, biome = args.x, args.z, args.w, args.d, args.biome
	if not (isInt(x, 0, Config.GRID) and isInt(z, 0, Config.GRID) and isInt(w, 1, Config.GRID) and isInt(d, 1, Config.GRID)) then
		return false, "Invalid spot"
	end
	if not Config.Biomes[biome] then return false, "Invalid habitat type" end
	local ok, reason = Config.CheckEnclosureSpot(s.data, x, z, w, d)
	if not ok then return false, reason end
	local cost = Config.EnclosureCost(w, d)
	if not spend(s, cost) then return false, string.format("You need %d coins", cost) end
	local enc = { id = newId(s.data, "e"), x = x, z = z, w = w, d = d, biome = biome, animals = {}, food = 100, keeper = false }
	s.data.enclosures[enc.id] = enc
	evaluate(s)
	renderEnclosure(s, enc)
	rerenderDecorIn(s, x, z, w, d)
	bumpQuest(s, "habitat", 1)
	return true, string.format("%s habitat built! (-%d)", Config.Biomes[biome].name, cost), enc.id
end

function Actions.Demolish(s, args)
	local enc = s.data.enclosures[args.encId]
	if not enc then return false, "Habitat not found" end
	for _, a in ipairs(enc.animals) do
		table.insert(s.data.inventory, a)
	end
	local refund = math.floor(Config.EnclosureCost(enc.w, enc.d) * Config.REFUND)
	s.data.coins += refund
	s.data.enclosures[enc.id] = nil
	local model = enclosureModel(s, enc.id)
	if model then model:Destroy() end
	evaluate(s)
	rerenderDecorIn(s, enc.x, enc.z, enc.w, enc.d)
	local msg = string.format("Habitat removed (+%d)", refund)
	if #enc.animals > 0 then msg ..= ". The animals went back to your inventory." end
	return true, msg
end

function Actions.PlaceDecor(s, args)
	local item, x, z, rot = args.item, args.x, args.z, args.rot or 0
	local def = Config.Decor[item]
	if not def then return false, "Unknown item" end
	if not (isInt(x, 0, Config.GRID) and isInt(z, 0, Config.GRID) and isInt(rot, 0, 3)) then return false, "Invalid spot" end
	local count = 0
	for _ in pairs(s.data.decor) do count += 1 end
	if count >= Config.MAX_DECOR then return false, "Decoration limit reached" end
	local ok, reason = Config.CheckDecorSpot(s.data, item, x, z)
	if not ok then return false, reason end
	if not spend(s, def.cost) then return false, string.format("You need %d coins", def.cost) end
	local dec = { id = newId(s.data, "d"), item = item, x = x, z = z, rot = rot }
	s.data.decor[dec.id] = dec
	renderDecor(s, dec)
	evaluate(s)
	bumpQuest(s, "decor", 1)
	return true, nil, dec.id
end

function Actions.RemoveDecor(s, args)
	local dec = s.data.decor[args.decorId]
	if not dec then return false, "Decoration not found" end
	local refund = math.floor(Config.Decor[dec.item].cost * Config.REFUND)
	s.data.coins += refund
	s.data.decor[dec.id] = nil
	local m = s.plot.Decor:FindFirstChild(dec.id)
	if m then m:Destroy() end
	evaluate(s)
	return true, refund > 0 and string.format("Removed (+%d)", refund) or nil
end

function Actions.Adopt(s, args)
	local index = Config.GetRotationIndex(workspace:GetServerTimeNow())
	if args.index ~= index then return false, "These animals have already gone to another zoo" end
	local offers = Config.GetOffers(index)
	local offer = offers[args.slot]
	if not offer then return false, "Invalid offer" end
	if s.data.rescue.index ~= index then
		s.data.rescue = { index = index, bought = {} }
	end
	local key = "s" .. args.slot
	local bought = s.data.rescue.bought[key] or 0
	if bought >= offer.stock then return false, "None left in this rotation" end
	local sp = Config.Species[offer.species]
	local price = Config.OfferPrice(offer.species, offer.rarity, offer.mutation)
	if not spend(s, price) then return false, string.format("You need %d coins", price) end
	s.data.rescue.bought[key] = bought + 1
	local rarity, mutation = offer.rarity, offer.mutation
	local lucky = false
	if (tonumber(s.data.luckUntil) or 0) > os.time() then
		-- sorte: chance de mutação e de subir uma raridade (só para quem tem o bônus)
		if mutation == "Normal" and questRng:NextNumber() < Config.LUCK_MUTATION_CHANCE then
			local pool = { "Giant", "Golden", "Frost", "Rainbow" }
			mutation = pool[questRng:NextInteger(1, #pool)]
			lucky = true
		end
		local ri = table.find(Config.RarityOrder, rarity) or 1
		if ri < #Config.RarityOrder and questRng:NextNumber() < Config.LUCK_RARITY_CHANCE then
			rarity = Config.RarityOrder[ri + 1]
			lucky = true
		end
	end
	local animal = newAnimal(s, offer.species, rarity, mutation)
	dexRecord(s, animal)
	bumpQuest(s, "adopt", 1)
	if lucky then Notify:FireClient(s.player, { kind = "lucky", rarity = rarity, mutation = mutation, species = offer.species }) end
	table.insert(s.data.inventory, animal)
	local label = offer.rarity .. " " .. (offer.mutation ~= "Normal" and (offer.mutation .. " ") or "") .. sp.name
	return true, string.format("You adopted a %s! Put it in a habitat.", label), animal.id
end

function Actions.PutAnimal(s, args)
	local enc = s.data.enclosures[args.encId]
	if not enc then return false, "Habitat not found" end
	local index
	for i, a in ipairs(s.data.inventory) do
		if a.id == args.animalId then index = i break end
	end
	if not index then return false, "You don't have this animal" end
	if #enc.animals >= Config.MAX_ANIMALS_PER_ENCLOSURE then return false, "This habitat is full" end
	local animal = table.remove(s.data.inventory, index)
	table.insert(enc.animals, animal)
	evaluate(s)
	spawnAnimal(s, enc, animal)
	updateEnclosureVisual(s, enc)
	Notify:FireClient(s.player, { kind = "celebrate", ids = { animal.id } })
	return true
end

function Actions.TakeAnimal(s, args)
	local enc = s.data.enclosures[args.encId]
	if not enc then return false, "Habitat not found" end
	for i, a in ipairs(enc.animals) do
		if a.id == args.animalId then
			table.remove(enc.animals, i)
			table.insert(s.data.inventory, a)
			local model = enclosureModel(s, enc.id)
			local am = model and model.Animals:FindFirstChild(a.id)
			if am then am:Destroy() end
			evaluate(s)
			updateEnclosureVisual(s, enc)
			return true
		end
	end
	return false, "Animal not found"
end

local function feed(s, enc)
	local cost = Config.FEED_COST_PER_ANIMAL * #enc.animals
	if not spend(s, cost) then return false, cost end
	enc.food = 100
	return true, cost
end

function Actions.Feed(s, args)
	local enc = s.data.enclosures[args.encId]
	if not enc then return false, "Habitat not found" end
	if #enc.animals == 0 then return false, "No animals to feed" end
	local ok, cost = feed(s, enc)
	if not ok then return false, string.format("You need %d coins", cost) end
	evaluate(s)
	updateEnclosureVisual(s, enc)
	local ids = {}
	for _, a in ipairs(enc.animals) do table.insert(ids, a.id) end
	Notify:FireClient(s.player, { kind = "celebrate", ids = ids })
	bumpQuest(s, "feed", 1)
	return true, string.format("Fed! (-%d)", cost)
end

function Actions.HireKeeper(s, args)
	local enc = s.data.enclosures[args.encId]
	if not enc then return false, "Habitat not found" end
	if enc.keeper then return false, "This habitat already has a keeper" end
	if not spend(s, Config.KEEPER_COST) then return false, string.format("You need %d coins", Config.KEEPER_COST) end
	enc.keeper = true
	renderEnclosure(s, enc)
	return true, "Keeper hired! They will feed the animals for you."
end

-- Preferências do jogador (som, música, volumes, idioma, gráficos leves), salvas no DataStore
local LANGS = { en = true, pt = true, es = true }
function Actions.SetSettings(s, args)
	local st = s.data.settings
	if type(args.sfx) == "boolean" then st.sfx = args.sfx end
	if type(args.music) == "boolean" then st.music = args.music end
	if type(args.sfxVolume) == "number" and args.sfxVolume == args.sfxVolume then st.sfxVolume = math.clamp(args.sfxVolume, 0, 1) end
	if type(args.musicVolume) == "number" and args.musicVolume == args.musicVolume then st.musicVolume = math.clamp(args.musicVolume, 0, 1) end
	if type(args.language) == "string" and LANGS[args.language] then st.language = args.language end
	if type(args.lowGraphics) == "boolean" then st.lowGraphics = args.lowGraphics end
	return true
end
Actions.SetAudio = Actions.SetSettings

function Actions.CollectOffline(s)
	local amount = tonumber(s.data.pendingOffline) or 0
	if amount <= 0 then return false, "Nothing to collect" end
	s.data.coins += amount
	s.data.pendingOffline = 0
	return true, string.format("+%d coins collected!", amount)
end

function Actions.ClaimQuest(s, args)
	local i = args.index
	local q = type(i) == "number" and s.data.quests[i]
	if not q then return false, "Quest not found" end
	if q.progress < q.goal then return false, "Quest not finished yet" end
	local msg
	if q.reward.kind == "luck" then
		s.data.luckUntil = math.max(os.time(), tonumber(s.data.luckUntil) or 0) + q.reward.minutes * 60
		msg = "Luck boost active!"
	else
		s.data.coins += q.reward.amount
		msg = string.format("+%d coins!", q.reward.amount)
	end
	local avoid = {}
	for j, other in ipairs(s.data.quests) do if j ~= i then avoid[other.type] = true end end
	s.data.quests[i] = newQuest(s, avoid)
	return true, msg
end

-- Visitar zoológicos: só jogadores conectados neste servidor; curtida 1 vez por dia por zoológico
local function today() return math.floor(os.time() / 86400) end

local function targetSession(args)
	local uid = tonumber(args.userId)
	local target = uid and Players:GetPlayerByUserId(uid)
	return target and sessions[target], target
end

function Actions.Visit(s, args)
	local t = targetSession(args)
	if not t or not t.plot then return false, "This player left the server" end
	if t == s then teleportHome(s.player) return true end
	teleportTo(s.player, t.plot.Entrance.CFrame * CFrame.new(0, 3, 0))
	return true, string.format("Visiting %s's zoo!", t.player.DisplayName)
end

function Actions.Like(s, args)
	local t, target = targetSession(args)
	if not t then return false, "This player left the server" end
	if t == s then return false, "You can't like your own zoo" end
	local key = tostring(target.UserId)
	if s.data.likesGiven[key] == today() then return false, "You already liked this zoo today" end
	s.data.likesGiven[key] = today()
	t.data.likes = (tonumber(t.data.likes) or 0) + 1
	t.dirty = true
	updateGateSign(t)
	Notify:FireClient(target, { kind = "liked", name = s.player.DisplayName, likes = t.data.likes })
	return true, string.format("You liked %s's zoo!", target.DisplayName)
end

function Actions.GoHome(s)
	teleportHome(s.player)
	return true
end

function Actions.GoRescue(s)
	teleportRescue(s.player)
	return true
end

Request.OnServerInvoke = function(player, action, args)
	local s = sessions[player]
	if not s or not s.plot then return { ok = false, msg = "Your zoo is still loading" } end
	if type(action) ~= "string" or not Actions[action] then return { ok = false, msg = "Unknown action" } end
	local now = os.clock()
	if now - (s.lastRequest or 0) < 0.03 then return { ok = false, msg = "Too fast!" } end
	s.lastRequest = now
	if type(args) ~= "table" then args = {} end
	local success, ok, msg, extra = pcall(Actions[action], s, args)
	if not success then
		warn("[Zoo] Error in " .. action .. ": " .. tostring(ok))
		return { ok = false, msg = "Something went wrong" }
	end
	if ok then
		s.dirty = true
		if action == "Adopt" then Badges.Award(player, "FirstAdoption") end
		if action == "PlaceEnclosure" then Badges.Award(player, "FirstHabitat") end
		sendState(player)
		-- compras (sobretudo raras) são salvas logo, sem esperar o autosave
		if action == "Adopt" or action == "PutAnimal" then
			s.saveSoon = s.saveSoon or (os.clock() + 8)
		end
	end
	return { ok = ok, msg = msg, id = extra }
end

-- Modo Administrador ------------------------------------------------------------
-- Permissão: dono do jogo (UserId == CreatorId) ou teste no Studio. O servidor confere em TODA chamada:
-- 1) recalcula isAdmin(player) e 2) confere o atributo IsAdmin que só o servidor define no Player.
-- No Studio, o atributo AdminTestAsRegularPlayer em ServerStorage simula um jogador comum (para testes).
local function isAdmin(player)
	if RunService:IsStudio() then
		return not ServerStorage:GetAttribute("AdminTestAsRegularPlayer")
	end
	if game.CreatorType == Enum.CreatorType.Group then
		local ok, rank = pcall(function() return player:GetRankInGroup(game.CreatorId) end)
		return ok and rank == 255
	end
	return player.UserId == game.CreatorId
end

if RunService:IsStudio() then
	ServerStorage:GetAttributeChangedSignal("AdminTestAsRegularPlayer"):Connect(function()
		for _, p in ipairs(Players:GetPlayers()) do p:SetAttribute("IsAdmin", isAdmin(p)) end
	end)
end

local function adminStatus(s)
	return { infiniteCash = s.adminInfiniteCash == true, maxHappy = s.adminMaxHappy == true }
end

local AdminActions = {}

function AdminActions.Status(s)
	return true, nil
end

function AdminActions.AddCash(s)
	s.data.coins += 100000
	return true, "+100,000 coins"
end

function AdminActions.ToggleInfiniteCash(s)
	s.adminInfiniteCash = not s.adminInfiniteCash
	return true, s.adminInfiniteCash and "Infinite cash ON" or "Infinite cash OFF"
end

-- Nova rotação na hora: empurra o relógio da rotação até o início da próxima (vale para o servidor todo)
function AdminActions.RefreshShop(s)
	local shift = workspace:GetAttribute("RotationTimeShift") or 0
	local t = workspace:GetServerTimeNow() + shift
	local toNext = Config.ROTATION_SECONDS - (t % Config.ROTATION_SECONDS)
	workspace:SetAttribute("RotationTimeShift", shift + toNext + 0.05)
	return true, "New animals at the Rescue!"
end

function AdminActions.GiveAnimal(s, args)
	if not Config.Species[args.species] then return false, "Unknown animal" end
	if not Config.Rarities[args.rarity] then return false, "Unknown rarity" end
	if not Config.Mutations[args.mutation] then return false, "Unknown mutation" end
	local animal = newAnimal(s, args.species, args.rarity, args.mutation)
	dexRecord(s, animal)
	table.insert(s.data.inventory, animal)
	return true, string.format("Added %s %s %s to your inventory", args.rarity, args.mutation, Config.Species[args.species].name), animal.id
end

function AdminActions.ToggleMaxHappiness(s)
	s.adminMaxHappy = not s.adminMaxHappy
	if s.adminMaxHappy then
		for _, enc in pairs(s.data.enclosures) do enc.food = 100 end
	end
	evaluate(s)
	for _, enc in pairs(s.data.enclosures) do updateEnclosureVisual(s, enc) end
	return true, s.adminMaxHappy and "All habitats at 100% happiness" or "Happiness back to normal"
end

function AdminActions.ClearPlot(s, args)
	if args.confirm ~= true then return false, "Confirmation required" end
	local moved = 0
	for _, enc in pairs(s.data.enclosures) do
		for _, a in ipairs(enc.animals) do
			table.insert(s.data.inventory, a)
			moved += 1
		end
	end
	s.data.enclosures = {}
	s.data.decor = {}
	refreshAll(s)
	return true, string.format("Plot cleared. %d animals went back to your inventory.", moved)
end

AdminRemote.OnServerInvoke = function(player, action, args)
	-- validação dupla no servidor, em toda chamada
	if not isAdmin(player) or player:GetAttribute("IsAdmin") ~= true then
		warn("[Zoo] Admin command refused for " .. player.Name .. " (" .. player.UserId .. ")")
		return { ok = false, msg = "Not allowed" }
	end
	local s = sessions[player]
	if not s or not s.plot then return { ok = false, msg = "Your zoo is still loading" } end
	if type(action) ~= "string" or not AdminActions[action] then return { ok = false, msg = "Unknown admin action" } end
	local now = os.clock()
	if now - (s.lastAdmin or 0) < 0.2 then return { ok = false, msg = "Too fast!" } end
	s.lastAdmin = now
	if type(args) ~= "table" then args = {} end
	local success, ok, msg, extra = pcall(AdminActions[action], s, args)
	if not success then
		warn("[Zoo] Admin error in " .. action .. ": " .. tostring(ok))
		return { ok = false, msg = "Something went wrong" }
	end
	if ok and action ~= "Status" then
		s.dirty = true
		evaluate(s)
		sendState(player)
	end
	return { ok = ok, msg = msg, id = extra, status = adminStatus(s) }
end

-- Jogadores ---------------------------------------------------------------
local function sanitize(data, userId)
	data.coins = tonumber(data.coins) or Config.START_COINS
	data.enclosures = type(data.enclosures) == "table" and data.enclosures or {}
	data.decor = type(data.decor) == "table" and data.decor or {}
	data.inventory = type(data.inventory) == "table" and data.inventory or {}
	data.nextId = tonumber(data.nextId) or 1
	data.rescue = type(data.rescue) == "table" and data.rescue or { index = -1, bought = {} }
	-- preferências do jogador (som e música), salvas junto com o zoológico
	data.settings = type(data.settings) == "table" and data.settings or {}
	if type(data.settings.sfx) ~= "boolean" then data.settings.sfx = true end
	if type(data.settings.music) ~= "boolean" then data.settings.music = true end
	local function vol(v, default)
		return (type(v) == "number" and v == v) and math.clamp(v, 0, 1) or default
	end
	data.settings.sfxVolume = vol(data.settings.sfxVolume, 1)
	data.settings.musicVolume = vol(data.settings.musicVolume, 1)
	if data.settings.language ~= "en" and data.settings.language ~= "pt" and data.settings.language ~= "es" then data.settings.language = "en" end
	if type(data.settings.lowGraphics) ~= "boolean" then data.settings.lowGraphics = false end
	-- animal válido, com raridade e mutação (saves antigos viram Common/Normal)
	local function fixAnimal(a)
		if type(a) ~= "table" or not Config.Species[a.species] then return nil end
		if not Config.Rarities[a.rarity] then a.rarity = "Common" end
		if not Config.Mutations[a.mutation] then a.mutation = "Normal" end
		if type(a.id) ~= "string" then
			a.id = "a" .. data.nextId
			data.nextId += 1
		end
		-- animais antigos ganham GUID e dono na primeira vez que o save é carregado
		if type(a.guid) ~= "string" then a.guid = HttpService:GenerateGUID(false) end
		if type(a.ownerUserId) ~= "number" then a.ownerUserId = userId end
		-- mutações de clima: lista sem repetição só com ids conhecidos
		local weather = {}
		if type(a.weather) == "table" then
			for _, w in ipairs(a.weather) do
				if Config.WeatherMutations[w] and not table.find(weather, w) then table.insert(weather, w) end
			end
		end
		a.weather = weather
		return a
	end
	for id, enc in pairs(data.enclosures) do
		if not (Config.Biomes[enc.biome] and enc.w and enc.d) then
			data.enclosures[id] = nil
		else
			enc.id = id
			enc.animals = enc.animals or {}
			enc.food = tonumber(enc.food) or 100
			for i = #enc.animals, 1, -1 do
				if not fixAnimal(enc.animals[i]) then table.remove(enc.animals, i) end
			end
		end
	end
	for id, dec in pairs(data.decor) do
		if not Config.Decor[dec.item] then data.decor[id] = nil else dec.id = id end
	end
	-- inventário: lista de animais. Saves antigos guardavam { [espécie] = quantidade }.
	local inventory = {}
	for key, value in pairs(data.inventory) do
		if type(key) == "string" and type(value) == "number" then
			for _ = 1, math.min(value, 200) do
				local a = fixAnimal({ species = key })
				if a then table.insert(inventory, a) end
			end
		else
			local a = fixAnimal(value)
			if a then table.insert(inventory, a) end
		end
	end
	data.inventory = inventory
	-- alas desbloqueadas; saves antigos com construções numa ala (ou no muro dela) liberam essa ala
	local exp = {}
	if type(data.expansions) == "table" then
		for _, id in ipairs(Config.WingOrder) do if data.expansions[id] == true then exp[id] = true end end
	end
	local WALL_TO_WING = { WallWest = "West", WallEast = "East", WallNorth = "North" }
	local function claim(x, z, w, d)
		for cx = x, x + w - 1 do
			for cz = z, z + d - 1 do
				local r = Config.CellRegion(cx, cz)
				local wing = r and (Config.Wings[r] and r or WALL_TO_WING[r])
				if wing then exp[wing] = true end
			end
		end
	end
	for _, enc in pairs(data.enclosures) do claim(enc.x, enc.z, enc.w, enc.d) end
	for _, dec in pairs(data.decor) do
		local size = Config.Decor[dec.item] and Config.Decor[dec.item].size or 1
		claim(dec.x, dec.z, size, size)
	end
	data.expansions = exp
	data.dex = type(data.dex) == "table" and data.dex or {}
	local function seen(a)
		if type(a) ~= "table" or not Config.Species[a.species] then return end
		local e = data.dex[a.species] or {}
		e[a.mutation or "Normal"] = true
		for _, w in ipairs(a.weather or {}) do e[w] = true end
		data.dex[a.species] = e
	end
	for _, enc in pairs(data.enclosures) do for _, a in ipairs(enc.animals) do seen(a) end end
	for _, a in ipairs(data.inventory) do seen(a) end
	return data
end

-- O DataStore aceita 1 gravação por chave a cada ~6 s; gravações seguidas vão para uma fila
-- que se perde quando o servidor fecha. Por isso: nunca duas ao mesmo tempo, e espera o intervalo.
local shuttingDown = false
local function saveSession(player)
	local s = sessions[player]
	if not (s and s.canSave) then return end
	while s.saving do task.wait(0.1) end
	local since = os.clock() - (s.lastWrite or -100)
	if since < 6.5 then task.wait(6.5 - since) end
	s.saving = true
	s.dirty = false
	if not Data.Save(player.UserId, s.data) then s.dirty = true end
	s.lastWrite = os.clock()
	Leaderboards.Submit(player, s.data)
	s.saving = false
end

local applyGates, closeGates -- expansão de lotes (definidas no fim do script)
local function onPlayerAdded(player)
	local data, canSave = Data.Load(player.UserId)
	if not player.Parent then return end
	local plot = claimPlot(player)
	if not plot then
		player:Kick("This server is full. Please try another one!")
		return
	end
	local s = { player = player, data = sanitize(data, player.UserId), canSave = canSave, plot = plot, lastState = 0, lastSave = os.clock() }
	sessions[player] = s
	player:SetAttribute("IsAdmin", isAdmin(player))
	refreshAll(s)
	applyGates(s) -- portões das alas conforme o save
	ensureQuests(s)
	computeOffline(s)
	-- curtidas: total recebido e quem eu curti hoje (o resto é descartado)
	s.data.likes = math.max(0, math.floor(tonumber(s.data.likes) or 0))
	local given = {}
	if type(s.data.likesGiven) == "table" then
		for k, v in pairs(s.data.likesGiven) do
			if v == math.floor(os.time() / 86400) then given[tostring(k)] = v end
		end
	end
	s.data.likesGiven = given
	updateGateSign(s)
	Leaderboards.Track(player, s.data)
	Badges.CheckData(player, s.data, Config)
	player.CharacterAdded:Connect(function()
		task.wait(0.2)
		teleportHome(player)
	end)
	if player.Character then teleportHome(player) end
	sendState(player)
	if not canSave then
		notify(player, "Saving is off in this server (publish the game to enable it).", "info")
	end
end

Players.PlayerAdded:Connect(onPlayerAdded)
for _, p in ipairs(Players:GetPlayers()) do task.spawn(onPlayerAdded, p) end

Players.PlayerRemoving:Connect(function(player)
	local s = sessions[player]
	if not s then return end
	if shuttingDown then return end -- o BindToClose cuida do save
	saveSession(player)
	Leaderboards.Submit(player, s.data, true)
	Leaderboards.Remove(player)
	Badges.Forget(player)
	sessions[player] = nil
	if closeGates then closeGates(s.plot) end
	releasePlot(s.plot)
end)

game:BindToClose(function()
	shuttingDown = true
	local pending = 0
	for player in pairs(sessions) do
		pending += 1
		task.spawn(function()
			saveSession(player)
			pending -= 1
		end)
	end
	local t0 = os.clock()
	while pending > 0 and os.clock() - t0 < 25 do task.wait(0.1) end
end)

-- Animais passeando ----------------------------------------------------------
task.spawn(function()
	while true do
		task.wait(0.3)
		local now = os.clock()
		for _, s in pairs(sessions) do
			for _, enc in pairs(s.data.enclosures) do
				local model = enclosureModel(s, enc.id)
				if model and #enc.animals > 0 then
					local cf, W, D = Builders.EnclosureCFrame(s.plot, enc)
					local floorTop = cf * CFrame.new(0, Builders.FLOOR_TOP, 0)
					for _, am in ipairs(model.Animals:GetChildren()) do
						local margin = math.max(1.5, am:GetAttribute("Radius") or 1.5)
						local rx, rz = math.max(0.25, W / 2 - margin), math.max(0.25, D / 2 - margin)
						local root = am.PrimaryPart
						if root and now >= (am:GetAttribute("NextMove") or 0) then
							local sp = Config.Species[am:GetAttribute("Species")]
							local target = (floorTop * CFrame.new(math.random() * 2 * rx - rx, 0, math.random() * 2 * rz - rz)).Position
							local from = root.Position
							local dist = (target - from).Magnitude
							local speed = sp and sp.speed or 3
							local walkTime = dist / speed
							am:SetAttribute("NextMove", now + 0.4 + walkTime + 2 + math.random() * 5)
							if dist > 0.5 then
								-- Sem tween no servidor (chegava aos solavancos pela rede): o servidor só publica
								-- o trajeto e já coloca a Root no destino; cada cliente anima o caminho localmente.
								local to = Vector3.new(target.X, from.Y, target.Z)
								local _, fromYaw = root.CFrame:ToEulerAnglesYXZ()
								local _, toYaw = CFrame.lookAt(from, to):ToEulerAnglesYXZ()
								am:SetAttribute("WalkFrom", from)
								am:SetAttribute("WalkTo", to)
								am:SetAttribute("FromYaw", fromYaw)
								am:SetAttribute("ToYaw", toYaw)
								am:SetAttribute("WalkTime", walkTime)
								am:SetAttribute("WalkStart", workspace:GetServerTimeNow())
								root.CFrame = CFrame.new(to) * CFrame.Angles(0, toYaw, 0)
							end
						end
					end
				end
			end
		end
	end
end)

-- Evento de loja rara: feixe de luz sobre a Central quando aparece Legendary/Mythic -----
local function spawnBeam(offer)
	local old = rescueCenter:FindFirstChild("RareBeam")
	if old then old:Destroy() end
	local R = Config.Rarities[offer.rarity]
	local beam = Instance.new("Model")
	beam.Name = "RareBeam"
	beam:SetAttribute("Rarity", offer.rarity)
	beam:SetAttribute("Species", offer.species)
	local baseY = 27 -- acima do telhado da loja em escala real
	local function column(size, transparency)
		local p = Instance.new("Part")
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		p.Material = Enum.Material.Neon
		p.Color = R.color
		p.Transparency = transparency
		p.Size = size
		p.CFrame = CFrame.new(0, baseY + size.Y / 2, 0)
		p.Parent = beam
		return p
	end
	local outer = column(Vector3.new(7, 160, 7), 0.75)
	column(Vector3.new(3, 160, 3), 0.45)
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	e.Color = ColorSequence.new(R.color)
	e.LightEmission = 1
	e.Size = NumberSequence.new(0.8, 0)
	e.Lifetime = NumberRange.new(2, 3)
	e.Rate = 25
	e.Speed = NumberRange.new(8, 14)
	e.EmissionDirection = Enum.NormalId.Top
	e.SpreadAngle = Vector2.new(10, 10)
	e.Parent = outer
	local light = Instance.new("PointLight")
	light.Color = R.color
	light.Range = 40
	light.Brightness = 2
	light.Parent = outer
	beam.Parent = rescueCenter
	-- pulsa de leve e some depois de 90 s (ou quando a rotação mudar)
	TweenService:Create(outer, TweenInfo.new(1.2, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Transparency = 0.88 }):Play()
	task.delay(90, function()
		if beam.Parent then beam:Destroy() end
	end)
end

task.spawn(function()
	local lastIndex = nil
	while true do
		local index = Config.GetRotationIndex(workspace:GetServerTimeNow())
		if index ~= lastIndex then
			lastIndex = index
			local old = rescueCenter:FindFirstChild("RareBeam")
			if old then old:Destroy() end
			local event = Config.RotationEvent(index)
			if event then spawnBeam(event) end
		end
		task.wait(1)
	end
end)

-- Laço principal ---------------------------------------------------------
task.spawn(function()
	while true do
		task.wait(1)
		local now = os.clock()
		for player, s in pairs(sessions) do
			local changed = false
			for _, enc in pairs(s.data.enclosures) do
				if #enc.animals > 0 then
					local before = enc.food
					enc.food = math.max(0, enc.food - 100 / Config.FOOD_DURATION)
					if enc.keeper and enc.food < Config.KEEPER_FEED_AT then
						feed(s, enc)
					end
					if math.floor(before) ~= math.floor(enc.food) then changed = true end
				end
			end
			evaluate(s)
			for _, enc in pairs(s.data.enclosures) do
				updateEnclosureVisual(s, enc)
			end

			-- renda passiva direto dos animais (sem visitantes): espécie x raridade x mutação x felicidade,
			-- mais o bônus de atratividade da decoração fora dos recintos
			local zooBonus = (1 + math.min((s.eval.appeal or 0) * Config.APPEAL_INCOME_BONUS, Config.MAX_APPEAL_INCOME_BONUS)) * Config.DexBonusMultiplier(s.data.dex)
			local perSec = 0
			s.popupAcc = s.popupAcc or {}
			for id, enc in pairs(s.data.enclosures) do
				local r = s.eval.enclosures[id]
				for _, a in ipairs(enc.animals) do
					local sr = r and r.species[a.species]
					local happy = sr and sr.total / 100 or 0
					local earn = Config.AnimalIncome(a.species, a.rarity, a.mutation, a.weather) * happy * zooBonus
					perSec += earn
					s.popupAcc[a.id] = (s.popupAcc[a.id] or 0) + earn
				end
			end
			-- a cada 3 s o dono vê um "+$X" flutuando sobre cada animal
			s.popupTimer = (s.popupTimer or 0) + 1
			if s.popupTimer >= 3 then
				s.popupTimer = 0
				local amounts = {}
				for animalId, amount in pairs(s.popupAcc) do
					if amount >= 0.05 then amounts[animalId] = math.floor(amount * 10 + 0.5) / 10 end
				end
				s.popupAcc = {}
				if next(amounts) then Notify:FireClient(player, { kind = "income", amounts = amounts }) end
			end
			s.incomePerSec = math.floor(perSec * 100 + 0.5) / 100
			s.incomeCarry = (s.incomeCarry or 0) + perSec
			if s.incomeCarry >= 1 then
				local whole = math.floor(s.incomeCarry)
				s.incomeCarry -= whole
				s.data.coins += whole
				bumpQuest(s, "earn", whole)
				if s.data.coins >= Badges.CLUB_COINS then Badges.Award(s.player, "Club100K") end
				s.dirty = true
			end


			if s.questsChanged then s.questsChanged = false; changed = true end
			if changed or s.dirty or now - s.lastState > 5 then
				if now - s.lastState >= 2 then
					s.lastState = now
					sendState(player)
				end
			end
			if (s.saveSoon and now >= s.saveSoon) or now - s.lastSave >= Config.AUTOSAVE_SECONDS then
				s.saveSoon = nil
				s.lastSave = now
				if s.dirty and not s.saving then
					task.spawn(saveSession, player)
				end
			end
		end
	end
end)

-- Clima dinâmico ----------------------------------------------------------------------
-- Céu limpo por 5 a 8 min, depois um evento de 2 min (chuva, tempestade, noite estrelada ou
-- chuva de meteoros). Durante o evento, a cada WEATHER_TICK s cada animal num habitat tem uma
-- chance de ganhar a mutação daquele clima (uma de cada tipo; elas se acumulam).
-- O estado vai para os clientes por atributos do workspace (Weather, WeatherEnds).
local weather = { id = "Clear", endsAt = 0, nextAt = 0, nextMutate = 0 }
local weatherRng = Random.new()

local function setWeather(id)
	local now = workspace:GetServerTimeNow()
	weather.id = id
	if id == "Clear" then
		weather.endsAt = 0
		weather.nextAt = now + weatherRng:NextNumber(Config.WEATHER_GAP_MIN, Config.WEATHER_GAP_MAX)
	else
		weather.endsAt = now + Config.WEATHER_EVENT_SECONDS
		weather.nextMutate = os.clock() + 3
	end
	workspace:SetAttribute("WeatherEnds", weather.endsAt)
	workspace:SetAttribute("Weather", id)
	if id ~= "Clear" then
		for _, s in pairs(sessions) do bumpQuest(s, "weather", 1) end
	end
end

local function pickWeather()
	local total = 0
	for _, id in ipairs(Config.WeatherOrder) do total += Config.Weathers[id].weight or 0 end
	local r = weatherRng:NextNumber() * total
	for _, id in ipairs(Config.WeatherOrder) do
		r -= Config.Weathers[id].weight or 0
		if r <= 0 and id ~= "Clear" then return id end
	end
	return "Rain"
end

local function mutateAnimals()
	local W = Config.Weathers[weather.id]
	if not (W and W.mutation) then return end
	-- só no Studio: atributo para acelerar os testes
	local boost = RunService:IsStudio() and (workspace:GetAttribute("DebugWeatherChance") or 1) or 1
	for player, s in pairs(sessions) do
		local ids = {}
		for _, enc in pairs(s.data.enclosures) do
			local model = enclosureModel(s, enc.id)
			for _, a in ipairs(enc.animals) do
				a.weather = a.weather or {}
				if not table.find(a.weather, W.mutation) and weatherRng:NextNumber() < W.chance * boost then
					table.insert(a.weather, W.mutation)
					dexRecord(s, a)
					Badges.Award(player, "FirstClimateMutation")
					local am = model and model.Animals:FindFirstChild(a.id)
					if am then Builders.ApplyWeatherMutation(am, W.mutation) end
					table.insert(ids, a.id)
				end
			end
		end
		if #ids > 0 then
			s.dirty = true
			s.saveSoon = s.saveSoon or (os.clock() + 8)
			Notify:FireClient(player, { kind = "weatherMutation", ids = ids, mutation = W.mutation })
			sendState(player)
		end
	end
end

setWeather("Clear")
task.spawn(function()
	while true do
		task.wait(1)
		local now = workspace:GetServerTimeNow()
		if weather.id == "Clear" then
			if now >= weather.nextAt then setWeather(pickWeather()) end
		elseif now >= weather.endsAt then
			setWeather("Clear")
		elseif os.clock() >= weather.nextMutate then
			weather.nextMutate = os.clock() + Config.WEATHER_TICK
			mutateAnimals()
		end
	end
end)

function AdminActions.ForceWeather(s, args)
	if not Config.Weathers[args.weather] then return false, "Unknown weather" end
	setWeather(args.weather)
	return true, nil
end

-- Expansão de lotes: portões das alas West, East e North ------------------------------------
local ProximityPromptService = game:GetService("ProximityPromptService")

local function setGate(gate, unlocked, price, animate)
	gate:SetAttribute("Locked", not unlocked)
	gate:SetAttribute("Price", price)
	for _, door in ipairs(gate:GetChildren()) do
		if door.Name == "Door" then
			local target = unlocked and door:GetAttribute("OpenCF") or door:GetAttribute("ClosedCF")
			if target then
				if animate then
					TweenService:Create(door, TweenInfo.new(1.6, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut), { CFrame = target }):Play()
				else
					door.CFrame = target
				end
			end
		end
	end
	local promptPart = gate:FindFirstChild("PromptPart")
	local prompt = promptPart and promptPart:FindFirstChild("ExpansionPrompt")
	if prompt then prompt.Enabled = not unlocked end
end

applyGates = function(s, animateWing)
	local folder = s.plot and s.plot:FindFirstChild("Expansions")
	if not folder then return end
	local price = Config.WingPrice(s.data)
	for _, gate in ipairs(folder:GetChildren()) do
		local wing = gate:GetAttribute("Wing")
		local unlocked = s.data.expansions[wing] == true
		setGate(gate, unlocked, price, animateWing == true or animateWing == wing)
	end
end

closeGates = function(plot)
	local folder = plot and plot:FindFirstChild("Expansions")
	if not folder then return end
	for _, gate in ipairs(folder:GetChildren()) do setGate(gate, false, Config.WING_PRICES[1], false) end
end

local function unlockWing(s, wing)
	if not Config.Wings[wing] then return false, "Unknown wing" end
	if s.data.expansions[wing] then return false, "Already unlocked" end
	local price = Config.WingPrice(s.data)
	if not spend(s, price) then return false, string.format("You need %d coins", price) end
	s.data.expansions[wing] = true
	Badges.Award(s.player, "FirstWingUnlocked")
	s.dirty = true
	s.saveSoon = os.clock() + 3
	applyGates(s, wing)
	sendState(s.player)
	Notify:FireClient(s.player, { kind = "expansion", wing = wing, price = price })
	return true
end

ProximityPromptService.PromptTriggered:Connect(function(prompt, player)
	if prompt.Name ~= "ExpansionPrompt" then return end
	local s = sessions[player]
	local plot = prompt:FindFirstAncestorWhichIsA("Model")
	while plot and plot.Parent ~= plotsFolder do plot = plot.Parent end
	if not s or not plot or s.plot ~= plot then
		notify(player, "This is not your zoo", "error")
		return
	end
	local ok, msg = unlockWing(s, prompt:GetAttribute("Wing"))
	if not ok and msg then notify(player, msg, "error") end
end)

function AdminActions.AddLuck(s)
	s.data.luckUntil = math.max(os.time(), tonumber(s.data.luckUntil) or 0) + Config.LUCK_MINUTES * 60
	return true, "Luck boost active!"
end

function AdminActions.UnlockAllWings(s)
	for _, id in ipairs(Config.WingOrder) do s.data.expansions[id] = true end
	applyGates(s, true)
	return true, "All wings unlocked"
end

function AdminActions.ResetWings(s)
	s.data.expansions = {}
	applyGates(s, true)
	return true, "Wings locked again"
end

-- jogadores que já estavam no servidor quando o script terminou de carregar
for _, s in pairs(sessions) do applyGates(s) end
