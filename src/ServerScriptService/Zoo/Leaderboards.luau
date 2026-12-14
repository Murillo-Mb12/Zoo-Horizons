-- Leaderboards: Top 10 global em OrderedDataStore (Maior Patrimônio e Mais Mutações Descobertas).
-- Os valores de quem está no servidor entram na hora; o global é relido a cada 75 s. Se o DataStore
-- não responder, os totens mostram o Top 10 só deste servidor. O servidor publica os dados como
-- atributos nos totens (Workspace.Map.Leaderboards); cada cliente desenha o painel no seu idioma.
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")

local Leaderboards = {}
local SUFFIX = RunService:IsStudio() and "_Studio" or "" -- testes do Studio nunca entram no ranking real
local BOARDS = {
	{ id = "Cash", store = "ZooTopCash_v1" },
	{ id = "Mutations", store = "ZooTopMutations_v1" },
}
local SUBMIT_EVERY = 60
local REFRESH_EVERY = 75

local stores = {}
for _, b in ipairs(BOARDS) do
	local ok, st = pcall(DataStoreService.GetOrderedDataStore, DataStoreService, b.store .. SUFFIX)
	if ok then stores[b.id] = st else warn("[Leaderboards] OrderedDataStore indisponível: " .. tostring(st)) end
end

local live = {}       -- [userId] = { name, Cash, Mutations }
local lastSubmit = {} -- [userId] = os.clock()
local nameCache = {}

-- mutações descobertas = pares (espécie, mutação) da ZooDex, sem contar "Normal"
function Leaderboards.MutationCount(data)
	local n = 0
	for _, entry in pairs(data.dex or {}) do
		for mutation in pairs(entry) do
			if mutation ~= "Normal" then n += 1 end
		end
	end
	return n
end

local function values(data)
	return { Cash = math.max(0, math.floor(tonumber(data.coins) or 0)), Mutations = Leaderboards.MutationCount(data) }
end

function Leaderboards.Track(player, data)
	local v = values(data)
	v.name = player.DisplayName
	live[player.UserId] = v
	nameCache[player.UserId] = player.DisplayName
end

-- grava no ranking global (no máximo 1 vez por minuto por jogador; force = ao sair)
function Leaderboards.Submit(player, data, force)
	Leaderboards.Track(player, data)
	local uid = player.UserId
	local now = os.clock()
	if not force and now - (lastSubmit[uid] or -1e9) < SUBMIT_EVERY then return end
	lastSubmit[uid] = now
	local v = live[uid]
	for _, b in ipairs(BOARDS) do
		local st = stores[b.id]
		if st then
			local ok, err = pcall(st.SetAsync, st, tostring(uid), v[b.id])
			if not ok then warn("[Leaderboards] SetAsync " .. b.id .. ": " .. tostring(err)) end
		end
	end
end

function Leaderboards.Remove(player)
	live[player.UserId] = nil
	lastSubmit[player.UserId] = nil
end

local function nameOf(uid)
	-- quem está online aparece com o nome de exibição; os outros, com o nome guardado em cache
	local p = Players:GetPlayerByUserId(uid)
	if p then nameCache[uid] = p.DisplayName return p.DisplayName end
	if nameCache[uid] then return nameCache[uid] end
	local ok, name = pcall(Players.GetNameFromUserIdAsync, Players, uid)
	nameCache[uid] = ok and name or "???"
	return nameCache[uid]
end

local function publish(boardId, scope, entries)
	local folder = workspace:FindFirstChild("Map") and workspace.Map:FindFirstChild("Leaderboards")
	local totem = folder and folder:FindFirstChild(boardId)
	if not totem then return end
	totem:SetAttribute("Scope", scope)
	totem:SetAttribute("Entries", HttpService:JSONEncode(entries))
end

local globalCache = {} -- [boardId] = lista lida do DataStore
local lastGlobalRead = -1e9

function Leaderboards.Refresh()
	local readGlobal = os.clock() - lastGlobalRead >= REFRESH_EVERY
	if readGlobal then lastGlobalRead = os.clock() end
	for _, b in ipairs(BOARDS) do
		local st = stores[b.id]
		if readGlobal and st then
			local ok, page = pcall(function() return st:GetSortedAsync(false, 10):GetCurrentPage() end)
			if ok then
				local list = {}
				for _, e in ipairs(page) do
					local uid = tonumber(e.key)
					if uid then table.insert(list, { userId = uid, value = e.value }) end
				end
				globalCache[b.id] = list
			else
				warn("[Leaderboards] GetSortedAsync " .. b.id .. ": " .. tostring(page))
			end
		end
		-- junta o global com os valores ao vivo de quem está aqui
		local merged, seen = {}, {}
		local global = globalCache[b.id]
		for _, e in ipairs(global or {}) do
			local l = live[e.userId]
			table.insert(merged, { userId = e.userId, value = l and l[b.id] or e.value })
			seen[e.userId] = true
		end
		for uid, l in pairs(live) do
			if not seen[uid] then table.insert(merged, { userId = uid, value = l[b.id] }) end
		end
		table.sort(merged, function(a, c) return a.value > c.value end)
		local entries = {}
		for i = 1, math.min(10, #merged) do
			local e = merged[i]
			entries[i] = { name = nameOf(e.userId), value = e.value }
		end
		publish(b.id, global and "Global" or "Server", entries)
	end
end

task.spawn(function()
	while true do
		local ok, err = pcall(Leaderboards.Refresh)
		if not ok then warn("[Leaderboards] " .. tostring(err)) end
		task.wait(15)
	end
end)

return Leaderboards
