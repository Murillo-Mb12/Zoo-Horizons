-- Salvamento com DataStore. Se o DataStore não estiver disponível (place não publicado ou
-- "Enable Studio Access to API Services" desligado), o jogo funciona sem salvar.

local DataStoreService = game:GetService("DataStoreService")
local Config = require(game:GetService("ReplicatedStorage"):WaitForChild("Zoo"):WaitForChild("Config"))

local Data = {}

local store
do
	local ok, err = pcall(function()
		-- No Studio os testes usam um save separado, para nunca mexer no progresso real dos jogadores
		local name = Config.DATASTORE .. (game:GetService("RunService"):IsStudio() and "_Studio" or "")
		store = DataStoreService:GetDataStore(name)
	end)
	if not ok then
		warn("[Zoo] DataStore unavailable, progress will not be saved: " .. tostring(err))
		store = nil
	end
end

local RETRIES = 4

-- Tenta de novo com espera crescente (1, 2, 4 s) quando o DataStore falha ou recusa por limite
local function withRetry(label, userId, fn)
	local lastErr
	for attempt = 1, RETRIES do
		local ok, result = pcall(fn)
		if ok then return true, result end
		lastErr = result
		warn(string.format("[Zoo] %s failed for %s (attempt %d/%d): %s", label, tostring(userId), attempt, RETRIES, tostring(result)))
		if attempt < RETRIES then task.wait(2 ^ (attempt - 1)) end
	end
	return false, lastErr
end

function Data.Default()
	return {
		coins = Config.START_COINS,
		enclosures = {},
		decor = {},
		inventory = {},
		nextId = 1,
		rescue = { index = -1, bought = {} },
		expansions = {},
		settings = {},
		saveVersion = 0,
	}
end

-- Retorna (dados, podeSalvar). Se a leitura falhar mesmo depois das tentativas, a sessão não salva
-- para nunca escrever um save vazio por cima do progresso real.
function Data.Load(userId)
	if not store then
		return Data.Default(), false
	end
	local ok, result = withRetry("Load", userId, function()
		return store:GetAsync("u_" .. userId)
	end)
	if not ok then
		return Data.Default(), false
	end
	local data = Data.Default()
	if type(result) == "table" then
		for k, v in pairs(result) do
			data[k] = v
		end
	end
	return data, true
end

-- UpdateAsync: grava a versão nova a partir da que está no servidor. Se o save remoto for mais
-- novo que o desta sessão (outro servidor gravou depois), a gravação é cancelada em vez de
-- apagar o progresso mais recente.
function Data.Save(userId, data)
	if not store then return false end
	data.saveVersion = (data.saveVersion or 0) + 1
	data.savedAt = os.time()
	local skipped = false
	local ok = withRetry("Save", userId, function()
		store:UpdateAsync("u_" .. userId, function(old)
			if type(old) == "table" and type(old.saveVersion) == "number" and old.saveVersion >= data.saveVersion then
				skipped = true
				return nil -- cancela: o save remoto é mais novo
			end
			return data
		end)
	end)
	if skipped then
		warn("[Zoo] Save skipped for " .. tostring(userId) .. ": a newer save exists on another server")
	end
	return ok and not skipped
end

return Data
