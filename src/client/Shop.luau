--[[
	Ventana de la tienda (Robux). Lee la lista de Config y pide la compra al
	servidor, que es quien abre el aviso oficial de Roblox.
]]

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(ReplicatedStorage.Shared.Format)
local Ui = require(script.Parent.Ui)

local player = Players.LocalPlayer

local Shop = {}
Shop.Holder = nil :: Frame?

local window, windowScale
local cards = {} -- { Key, IsPass, Def, PriceLabel, Button, Extra }
local priceCache = {}

local function sorted(tbl)
	local list = {}
	for key, def in pairs(tbl) do
		table.insert(list, { Key = key, Def = def })
	end
	table.sort(list, function(a, b)
		return (a.Def.Order or 0) < (b.Def.Order or 0)
	end)
	return list
end

local function fetchPrice(id: number, isPass: boolean)
	if priceCache[id] then
		return priceCache[id]
	end
	local ok, info = pcall(function()
		return MarketplaceService:GetProductInfo(id, isPass and Enum.InfoType.GamePass or Enum.InfoType.Product)
	end)
	if ok and info and info.PriceInRobux then
		priceCache[id] = "R$ " .. info.PriceInRobux
		return priceCache[id]
	end
	return "Comprar"
end

local function refreshCard(card)
	local def = card.Def
	if card.IsPass and player:GetAttribute("Pass_" .. card.Key) then
		card.PriceLabel.Text = "✓ TIENES"
		card.Button.BackgroundColor3 = Color3.fromRGB(90, 90, 110)
		return
	end
	card.Button.BackgroundColor3 = Color3.fromRGB(60, 200, 90)
	if def.Id ~= 0 then
		card.PriceLabel.Text = "..."
		task.spawn(function()
			card.PriceLabel.Text = fetchPrice(def.Id, card.IsPass)
		end)
	elseif RunService:IsStudio() and Config.StudioSimulatePurchases then
		card.PriceLabel.Text = "Probar (Studio)"
	else
		card.PriceLabel.Text = "Pronto"
		card.Button.BackgroundColor3 = Color3.fromRGB(90, 90, 110)
	end
	if card.Extra and def.Kind == "Cash" then
		local ips = player:GetAttribute("IncomePerSecond") or 0
		local amount = math.max(def.Minimum, ips * def.IncomeSeconds)
		card.Extra.Text = "≈ +" .. Format.money(amount)
	end
end

local function makeCard(parent, entry, isPass: boolean, order: number, onBuy)
	local def = entry.Def
	local frame = Ui.new("Frame", {
		Size = UDim2.new(1, -12, 0, 84),
		BackgroundColor3 = Color3.new(1, 1, 1),
		LayoutOrder = order,
		Parent = parent,
	}, {
		Ui.corner(14),
		Ui.stroke(3, isPass and Color3.fromRGB(255, 200, 60) or Color3.fromRGB(90, 190, 255)),
		isPass and Ui.gradient(Color3.fromRGB(70, 55, 120), Color3.fromRGB(38, 32, 66))
			or Ui.gradient(Color3.fromRGB(40, 70, 105), Color3.fromRGB(26, 40, 62)),
	})
	-- Icono
	local iconBox = Ui.new("Frame", {
		Position = UDim2.fromOffset(10, 10),
		Size = UDim2.fromOffset(64, 64),
		BackgroundColor3 = Color3.fromRGB(15, 15, 28),
		BackgroundTransparency = 0.3,
		Parent = frame,
	}, { Ui.corner(14) })
	Ui.new("TextLabel", {
		Size = UDim2.fromScale(0.86, 0.86),
		Position = UDim2.fromScale(0.07, 0.07),
		BackgroundTransparency = 1,
		TextScaled = true,
		Font = Enum.Font.FredokaOne,
		Text = def.Icon or "⭐",
		Parent = iconBox,
	})
	Ui.label({
		Position = UDim2.fromOffset(84, 6),
		Size = UDim2.new(0.62, -84, 0, 34),
		Text = def.Name,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = isPass and Color3.fromRGB(255, 210, 60) or Color3.fromRGB(140, 220, 255),
		Parent = frame,
	})
	local desc = Ui.new("TextLabel", {
		Position = UDim2.fromOffset(84, 42),
		Size = UDim2.new(0.62, -84, 0, 36),
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamMedium,
		TextScaled = true,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = Color3.fromRGB(220, 220, 235),
		Text = def.Description,
		Parent = frame,
	})
	local button = Ui.new("TextButton", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -10, 0.5, 0),
		Size = UDim2.new(0.36, -10, 0, 60),
		BackgroundColor3 = Color3.fromRGB(60, 200, 90),
		Text = "",
		Parent = frame,
	}, { Ui.corner(12), Ui.stroke(3) })
	local priceLabel = Ui.label({
		Position = UDim2.fromOffset(6, 4),
		Size = UDim2.new(1, -12, 0.6, -4),
		Text = "",
		Parent = button,
	})
	local extra
	if def.Kind == "Cash" then
		extra = Ui.label({
			Position = UDim2.new(0, 6, 0.6, 0),
			Size = UDim2.new(1, -12, 0.36, 0),
			Text = "",
			TextColor3 = Color3.fromRGB(200, 255, 200),
			Parent = button,
		})
	else
		priceLabel.Size = UDim2.new(1, -12, 1, -8)
	end
	local pop = Ui.new("UIScale", { Parent = button })
	button.Activated:Connect(function()
		Ui.pop(pop, 0.85)
		onBuy(entry.Key)
	end)
	local card = { Key = entry.Key, IsPass = isPass, Def = def, PriceLabel = priceLabel, Button = button, Extra = extra, Desc = desc }
	table.insert(cards, card)
	return card
end

local function section(parent, text: string, order: number)
	Ui.label({
		Size = UDim2.new(1, -12, 0, 30),
		Text = text,
		TextColor3 = Color3.new(1, 1, 1),
		LayoutOrder = order,
		Parent = parent,
	})
end

function Shop.init(onBuy)
	local gui = Ui.new("ScreenGui", {
		Name = "MegaTycoonShop",
		ResetOnSpawn = false,
		DisplayOrder = 5,
		Parent = player:WaitForChild("PlayerGui"),
	})
	local holder = Ui.new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.52),
		Size = UDim2.fromOffset(560, 520),
		BackgroundTransparency = 1,
		Visible = false,
		Parent = gui,
	})
	Ui.autoScale(holder)
	window = Ui.new("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.new(1, 1, 1),
		Parent = holder,
	}, {
		Ui.corner(22),
		Ui.stroke(5, Color3.fromRGB(255, 200, 60)),
		Ui.gradient(Color3.fromRGB(34, 38, 64), Color3.fromRGB(16, 18, 30)),
	})
	windowScale = Ui.new("UIScale", { Parent = window })
	Shop.Holder = holder

	Ui.label({
		Position = UDim2.fromOffset(20, 10),
		Size = UDim2.new(1, -100, 0, 50),
		Text = "🛒 TIENDA",
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = Color3.fromRGB(255, 210, 60),
		Parent = window,
	})
	local close = Ui.new("TextButton", {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -12, 0, 12),
		Size = UDim2.fromOffset(46, 46),
		BackgroundColor3 = Color3.fromRGB(230, 70, 70),
		Text = "",
		Parent = window,
	}, { Ui.corner(12), Ui.stroke(3) })
	Ui.label({ Size = UDim2.new(1, -10, 1, -10), Position = UDim2.fromOffset(5, 5), Text = "X", Parent = close })
	close.Activated:Connect(Shop.close)

	local list = Ui.new("ScrollingFrame", {
		Position = UDim2.fromOffset(12, 70),
		Size = UDim2.new(1, -24, 1, -82),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 8,
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		CanvasSize = UDim2.new(),
		Parent = window,
	})
	Ui.new("UIListLayout", {
		Padding = UDim.new(0, 8),
		SortOrder = Enum.SortOrder.LayoutOrder,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		Parent = list,
	})

	local order = 0
	local function nextOrder()
		order += 1
		return order
	end
	section(list, "PASES · ventajas para siempre", nextOrder())
	for _, entry in ipairs(sorted(Config.GamePasses)) do
		makeCard(list, entry, true, nextOrder(), onBuy)
	end
	section(list, "PRODUCTOS · úsalos cuando quieras", nextOrder())
	for _, entry in ipairs(sorted(Config.Products)) do
		makeCard(list, entry, false, nextOrder(), onBuy)
	end

	for key in pairs(Config.GamePasses) do
		player:GetAttributeChangedSignal("Pass_" .. key):Connect(function()
			for _, card in ipairs(cards) do
				if card.Key == key then
					refreshCard(card)
				end
			end
		end)
	end
end

function Shop.isOpen()
	return Shop.Holder and Shop.Holder.Visible
end

function Shop.open()
	for _, card in ipairs(cards) do
		refreshCard(card)
	end
	Shop.Holder.Visible = true
	windowScale.Scale = 0.3
	Ui.tween(windowScale, 0.35, { Scale = 1 }, Enum.EasingStyle.Back)
end

function Shop.close()
	if not Shop.isOpen() then
		return
	end
	Ui.tween(windowScale, 0.15, { Scale = 0.3 }).Completed:Wait()
	Shop.Holder.Visible = false
end

function Shop.toggle()
	if Shop.isOpen() then
		Shop.close()
	else
		Shop.open()
	end
end

return Shop
