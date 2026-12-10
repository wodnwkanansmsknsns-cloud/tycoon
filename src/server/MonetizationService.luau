--[[
	Game Passes y Developer Products.
	Los IDs se ponen en ReplicatedStorage.Shared.Config (src/shared/Config.luau).

	Reglas de Roblox que respetamos:
	  - Nada de cajas/ruletas de pago con premios aleatorios (si algún día
	    añades una, hay que mostrar las probabilidades ANTES de comprar).
	  - Las gotas doradas/arcoíris son aleatorias pero GRATIS (por jugar) y
	    ningún pase cambia sus probabilidades.
	  - ProcessReceipt nunca entrega dos veces la misma compra.
]]

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(ReplicatedStorage.Shared.Format)
local TycoonService = require(script.Parent.TycoonService)
local DataService = require(script.Parent.DataService)

local MonetizationService = {}

local passKeyById = {}
for key, pass in pairs(Config.GamePasses) do
	if pass.Id ~= 0 then
		passKeyById[pass.Id] = key
	end
end

local productKeyById = {}
for key, product in pairs(Config.Products) do
	if product.Id ~= 0 then
		productKeyById[product.Id] = key
	end
end

local function canSimulate()
	return RunService:IsStudio() and Config.StudioSimulatePurchases
end

local function grantPass(session, key: string, simulated: boolean)
	if session.Passes[key] then
		return
	end
	TycoonService.setPassOwned(session, key)
	TycoonService.fx(session.Player, "PassBought", {
		Name = Config.GamePasses[key].Name,
		Simulated = simulated,
	})
end

local function grantProduct(session, key: string, simulated: boolean)
	local product = Config.Products[key]
	if product.Kind == "Cash" then
		local amount = math.max(product.Minimum, TycoonService.getIncomePerSecond(session) * product.IncomeSeconds)
		TycoonService.addCash(session, amount)
		TycoonService.fx(session.Player, "ProductBought", {
			Name = product.Name,
			Text = "+" .. Format.money(amount),
			Amount = amount,
			Simulated = simulated,
		})
	elseif product.Kind == "Boost" then
		TycoonService.addBoost(session, product.Seconds)
		TycoonService.fx(session.Player, "ProductBought", {
			Name = product.Name,
			Text = "x" .. Config.BoostMultiplier .. " durante " .. Format.time(product.Seconds),
			Simulated = simulated,
		})
	end
end

local function checkOwnedPasses(session)
	for key, pass in pairs(Config.GamePasses) do
		if pass.Id ~= 0 then
			local ok, owns = pcall(function()
				return MarketplaceService:UserOwnsGamePassAsync(session.Player.UserId, pass.Id)
			end)
			if ok and owns then
				TycoonService.setPassOwned(session, key)
			end
		end
	end
end

local function onBuyRequest(session, key: string)
	local player = session.Player
	local pass = Config.GamePasses[key]
	local product = Config.Products[key]

	if pass then
		if session.Passes[key] then
			TycoonService.fx(player, "Toast", { Text = "¡Ya tienes " .. pass.Name .. "!" })
		elseif pass.Id ~= 0 then
			MarketplaceService:PromptGamePassPurchase(player, pass.Id)
		elseif canSimulate() then
			grantPass(session, key, true)
		else
			TycoonService.fx(player, "Toast", { Text = pass.Name .. ": ¡muy pronto!" })
		end
	elseif product then
		if product.Id ~= 0 then
			MarketplaceService:PromptProductPurchase(player, product.Id)
		elseif canSimulate() then
			grantProduct(session, key, true)
		else
			TycoonService.fx(player, "Toast", { Text = product.Name .. ": ¡muy pronto!" })
		end
	end
end

local function processReceipt(receiptInfo)
	local player = Players:GetPlayerByUserId(receiptInfo.PlayerId)
	if not player then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local session = TycoonService.waitForSession(player, 15)
	if not session then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local key = productKeyById[receiptInfo.ProductId]
	if not key then
		warn("[Tienda] Producto desconocido:", receiptInfo.ProductId, "- ¿pusiste su ID en Config.Products?")
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	local data = session.Data
	local purchaseId = tostring(receiptInfo.PurchaseId)

	if not DataService.hasReceipt(data, purchaseId) then
		grantProduct(session, key, false)
		DataService.addReceipt(data, purchaseId)
	end

	if not session.CanSave then
		-- No pudimos cargar sus datos: entregamos igualmente en esta sesión
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end
	-- Guardamos YA para que la compra no se pierda si el servidor se cae.
	-- Si falla, Roblox lo reintentará y el recibo evita entregarlo dos veces.
	if TycoonService.save(session) then
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end
	return Enum.ProductPurchaseDecision.NotProcessedYet
end

function MonetizationService.start()
	TycoonService.onSessionStarted = function(session)
		task.spawn(checkOwnedPasses, session)
	end
	TycoonService.onBuyRequest = onBuyRequest

	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, wasPurchased)
		if not wasPurchased then
			return
		end
		local key = passKeyById[passId]
		local session = TycoonService.getSession(player)
		if key and session then
			grantPass(session, key, false)
		end
	end)

	MarketplaceService.ProcessReceipt = processReceipt
end

return MonetizationService
