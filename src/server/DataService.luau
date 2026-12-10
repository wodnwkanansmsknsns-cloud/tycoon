--[[
	Guardado de datos (DataStore).
	En Studio necesitas activar: Game Settings > Security >
	"Enable Studio Access to API Services". Si no, el juego funciona igual
	pero NO guarda (y te avisa en la consola).
]]

local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)

local DataService = {}

local store = nil
do
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore(Config.DataStoreName)
	end)
	if ok then
		store = result
	else
		warn("[Datos] DataStore no disponible:", result)
	end
end

local MAX_RECEIPTS = 100

function DataService.default()
	return {
		Version = 1,
		Cash = Config.StartingCash,
		Rebirths = 0,
		Owned = {},
		BoostLeft = 0,
		GiftLeft = Config.GiftInterval,
		TotalEarned = 0,
		Receipts = {},
	}
end

local function reconcile(data)
	local template = DataService.default()
	if type(data) ~= "table" then
		return template
	end
	for key, value in pairs(template) do
		if data[key] == nil then
			data[key] = value
		end
	end
	return data
end

local function key(player: Player): string
	return "u_" .. player.UserId
end

-- Devuelve: data, canSave
-- Si falla la carga, devolvemos datos nuevos pero canSave = false para
-- NUNCA sobrescribir el progreso real del jugador.
function DataService.load(player: Player)
	if not store then
		return DataService.default(), false
	end
	-- En Studio un solo intento (si no hay acceso a API no queremos esperar)
	local attempts = RunService:IsStudio() and 1 or 3
	for attempt = 1, attempts do
		local ok, result = pcall(function()
			return store:GetAsync(key(player))
		end)
		if ok then
			return reconcile(result), true
		end
		warn(string.format("[Datos] Error cargando a %s (intento %d): %s", player.Name, attempt, tostring(result)))
		if attempt < attempts then
			task.wait(attempt)
		end
	end
	return DataService.default(), false
end

function DataService.save(player: Player, data): boolean
	if not store then
		return false
	end
	local ok, err = pcall(function()
		store:UpdateAsync(key(player), function()
			return data
		end)
	end)
	if not ok then
		warn(string.format("[Datos] Error guardando a %s: %s", player.Name, tostring(err)))
	end
	return ok
end

function DataService.hasReceipt(data, purchaseId: string): boolean
	return table.find(data.Receipts, purchaseId) ~= nil
end

function DataService.addReceipt(data, purchaseId: string)
	table.insert(data.Receipts, purchaseId)
	while #data.Receipts > MAX_RECEIPTS do
		table.remove(data.Receipts, 1)
	end
end

return DataService
