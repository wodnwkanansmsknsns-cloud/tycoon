--[[
	Interfaz principal: dinero, progreso, botones de tienda y regalo,
	avisos, banners y efectos "jugosos" (números que saltan, monedas, confeti).
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(ReplicatedStorage.Shared.Format)
local Ui = require(script.Parent.Ui)

local player = Players.LocalPlayer

local Hud = {}

local GREEN = Color3.fromRGB(90, 255, 120)
local GOLD = Color3.fromRGB(255, 210, 50)
local RED = Color3.fromRGB(255, 80, 80)

local gui
local cashLabel, cashPop, infoLabel
local boostChip, boostLabel
local giftButton, giftLabel, giftPop
local progressFill, progressLabel
local toastList
local fxLayer
local nextFrame, nextFill, nextLabel, nextPop
local nextReady = false

local shownCash = 0
local targetCash = 0

-- Crea un contenedor que se auto-escala y dentro el contenido con su "pop"
local function widget(props)
	local holder = Ui.new("Frame", {
		Name = props.Name or "Widget",
		BackgroundTransparency = 1,
		AnchorPoint = props.AnchorPoint,
		Position = props.Position,
		Size = props.Size,
		Parent = gui,
	})
	Ui.autoScale(holder)
	return holder
end

function Hud.init(callbacks)
	gui = Ui.new("ScreenGui", {
		Name = "MegaTycoonHUD",
		ResetOnSpawn = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		Parent = player:WaitForChild("PlayerGui"),
	})

	-------------------------------------------------- Dinero (arriba centro)
	local cashHolder = widget({
		Name = "Cash",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 8),
		Size = UDim2.fromOffset(340, 110),
	})
	local cashFrame = Ui.new("Frame", {
		Size = UDim2.fromOffset(340, 70),
		BackgroundColor3 = Color3.new(1, 1, 1),
		Parent = cashHolder,
	}, {
		Ui.corner(20),
		Ui.stroke(4, Color3.fromRGB(255, 200, 60)),
		Ui.gradient(Color3.fromRGB(45, 50, 80), Color3.fromRGB(18, 20, 34)),
	})
	cashPop = Ui.new("UIScale", { Parent = cashFrame })
	-- Moneda dorada a la izquierda
	local coin = Ui.new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0, 34, 0.5, 0),
		Size = UDim2.fromOffset(52, 52),
		BackgroundColor3 = Color3.new(1, 1, 1),
		Parent = cashFrame,
	}, {
		Ui.corner(26),
		Ui.stroke(3, Color3.fromRGB(150, 90, 10)),
		Ui.gradient(Color3.fromRGB(255, 235, 120), Color3.fromRGB(240, 160, 20)),
	})
	Ui.label({ Size = UDim2.fromScale(0.8, 0.8), Position = UDim2.fromScale(0.1, 0.1), Text = "$", TextColor3 = Color3.fromRGB(255, 255, 230), Parent = coin })
	Hud.coinIcon = coin
	cashLabel = Ui.label({
		Size = UDim2.new(1, -86, 1, -10),
		Position = UDim2.fromOffset(70, 5),
		Text = "$0",
		TextColor3 = GREEN,
		Parent = cashFrame,
	})
	infoLabel = Ui.label({
		Size = UDim2.new(1, 0, 0, 28),
		Position = UDim2.fromOffset(0, 74),
		Text = "",
		TextColor3 = Color3.fromRGB(230, 230, 255),
		Parent = cashHolder,
	})

	-------------------------------------------------- Boost activo
	local boostHolder = widget({
		Name = "Boost",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 118),
		Size = UDim2.fromOffset(230, 36),
	})
	boostChip = Ui.new("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.fromRGB(255, 120, 20),
		Visible = false,
		Parent = boostHolder,
	}, { Ui.corner(18), Ui.stroke(3), Ui.gradient(Color3.fromRGB(255, 190, 60), Color3.fromRGB(255, 90, 20)) })
	boostLabel = Ui.label({
		Size = UDim2.new(1, -16, 1, -6),
		Position = UDim2.fromOffset(8, 3),
		Text = "",
		Parent = boostChip,
	})

	-------------------------------------------------- Botones laterales
	local side = widget({
		Name = "Side",
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 10, 0.5, 0),
		Size = UDim2.fromOffset(120, 320),
	})

	local shopButton = Ui.new("TextButton", {
		Size = UDim2.fromOffset(110, 110),
		BackgroundColor3 = Color3.fromRGB(60, 200, 90),
		Text = "",
		AutoButtonColor = true,
		Parent = side,
	}, { Ui.corner(22), Ui.stroke(4), Ui.gradient(Color3.fromRGB(120, 255, 140), Color3.fromRGB(30, 170, 70)) })
	Ui.label({ Size = UDim2.new(1, 0, 0.45, 0), Position = UDim2.fromScale(0, 0.08), Text = "$", Parent = shopButton })
	Ui.label({ Size = UDim2.new(0.9, 0, 0.3, 0), Position = UDim2.fromScale(0.05, 0.6), Text = "TIENDA", Parent = shopButton })
	local shopPop = Ui.new("UIScale", { Parent = shopButton })
	shopButton.Activated:Connect(function()
		Ui.pop(shopPop, 0.85)
		callbacks.openShop()
	end)
	Hud.shopPop = shopPop

	giftButton = Ui.new("TextButton", {
		Position = UDim2.fromOffset(0, 125),
		Size = UDim2.fromOffset(110, 110),
		BackgroundColor3 = Color3.fromRGB(200, 90, 255),
		Text = "",
		Parent = side,
	}, { Ui.corner(22), Ui.stroke(4), Ui.gradient(Color3.fromRGB(240, 150, 255), Color3.fromRGB(150, 60, 230)) })
	Ui.label({ Size = UDim2.new(1, 0, 0.42, 0), Position = UDim2.fromScale(0, 0.08), Text = "REGALO", Parent = giftButton })
	giftLabel = Ui.label({ Size = UDim2.new(0.9, 0, 0.32, 0), Position = UDim2.fromScale(0.05, 0.58), Text = "", Parent = giftButton })
	giftPop = Ui.new("UIScale", { Parent = giftButton })
	giftButton.Activated:Connect(function()
		Ui.pop(giftPop, 0.85)
		callbacks.claimGift()
	end)

	-- Botón de música (silenciar / activar)
	if callbacks.toggleMusic then
		local musicButton = Ui.new("TextButton", {
			Position = UDim2.fromOffset(15, 250),
			Size = UDim2.fromOffset(80, 60),
			BackgroundColor3 = Color3.new(1, 1, 1),
			Text = "",
			Parent = side,
		}, { Ui.corner(18), Ui.stroke(4), Ui.gradient(Color3.fromRGB(110, 190, 255), Color3.fromRGB(40, 110, 220)) })
		local icon = Ui.label({ Size = UDim2.new(1, -16, 1, -12), Position = UDim2.fromOffset(8, 6), Text = "", Parent = musicButton })
		local musicPop = Ui.new("UIScale", { Parent = musicButton })
		local function show(muted)
			icon.Text = muted and "🔇" or "🎵"
		end
		show(callbacks.isMusicMuted and callbacks.isMusicMuted())
		musicButton.Activated:Connect(function()
			Ui.pop(musicPop, 0.85)
			show(callbacks.toggleMusic())
		end)
	end

	-------------------------------------------------- Progreso al renacer (abajo)
	local progressHolder = widget({
		Name = "Progress",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -12),
		Size = UDim2.fromOffset(420, 40),
	})
	local bar = Ui.new("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.fromRGB(25, 30, 45),
		ClipsDescendants = true,
		Parent = progressHolder,
	}, { Ui.corner(20), Ui.stroke(3) })
	progressFill = Ui.new("Frame", {
		Size = UDim2.fromScale(0, 1),
		BackgroundColor3 = GOLD,
		Parent = bar,
	}, { Ui.corner(20), Ui.gradient(Color3.fromRGB(255, 230, 90), Color3.fromRGB(255, 150, 30)) })
	progressLabel = Ui.label({
		Size = UDim2.new(1, -20, 1, -8),
		Position = UDim2.fromOffset(10, 4),
		Text = "",
		ZIndex = 3,
		Parent = bar,
	})

	-------------------------------------------------- Siguiente compra (encima del progreso)
	local nextHolder = widget({
		Name = "Next",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -62),
		Size = UDim2.fromOffset(380, 46),
	})
	nextFrame = Ui.new("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.fromRGB(25, 30, 45),
		BackgroundTransparency = 0.1,
		ClipsDescendants = true,
		Visible = false,
		Parent = nextHolder,
	}, { Ui.corner(14), Ui.stroke(3) })
	nextFill = Ui.new("Frame", {
		Size = UDim2.fromScale(0, 1),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 0.15,
		Parent = nextFrame,
	}, { Ui.corner(14), Ui.gradient(Color3.fromRGB(110, 255, 150), Color3.fromRGB(30, 180, 90)) })
	nextLabel = Ui.label({
		Size = UDim2.new(1, -20, 1, -10),
		Position = UDim2.fromOffset(10, 5),
		Text = "",
		ZIndex = 3,
		Parent = nextFrame,
	})
	nextPop = Ui.new("UIScale", { Parent = nextFrame })

	-------------------------------------------------- Avisos y efectos
	local toastHolder = widget({
		Name = "Toasts",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 160),
		Size = UDim2.fromOffset(420, 300),
	})
	toastList = toastHolder
	Ui.new("UIListLayout", {
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		Padding = UDim.new(0, 6),
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = toastHolder,
	})

	fxLayer = Ui.new("Frame", {
		Name = "Fx",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		ZIndex = 50,
		Parent = gui,
	})

	-------------------------------------------------- Contador animado
	RunService.RenderStepped:Connect(function(dt)
		local t = os.clock()
		-- Latido suave del aviso "¡YA PUEDES!"
		if nextReady then
			nextPop.Scale = 1 + math.abs(math.sin(t * 5)) * 0.05
		end
		-- La moneda del contador se balancea un poco
		coin.Rotation = math.sin(t * 2) * 8
		if shownCash ~= targetCash then
			shownCash += (targetCash - shownCash) * math.min(1, dt * 10)
			if math.abs(targetCash - shownCash) < math.max(1, math.abs(targetCash) * 0.001) then
				shownCash = targetCash
			end
			cashLabel.Text = Format.money(shownCash)
		end
	end)

	-- Temporizadores (boost y regalo)
	task.spawn(function()
		while true do
			Hud.updateTimers()
			task.wait(0.25)
		end
	end)
end

---------------------------------------------------------------------------
-- Datos
---------------------------------------------------------------------------
function Hud.setCash(value: number)
	local old = targetCash
	targetCash = value
	if value > old then
		Ui.pop(cashPop, 1.08)
	end
end

local function multText(m: number): string
	if m >= 1000 then
		return Format.number(m)
	end
	local s = string.format("%.2f", m)
	s = s:gsub("0+$", "")
	s = s:gsub("%.$", "")
	return s
end

function Hud.setInfo()
	local ips = player:GetAttribute("IncomePerSecond") or 0
	local mult = player:GetAttribute("Multiplier") or 1
	local rebirths = player:GetAttribute("Rebirths") or 0
	infoLabel.Text = string.format("%s/s   ·   x%s   ·   Renacer %d", Format.money(ips), multText(mult), rebirths)
end

function Hud.setProgress(progress: number)
	progress = math.clamp(progress or 0, 0, 1)
	Ui.tween(progressFill, 0.4, { Size = UDim2.fromScale(math.max(progress, 0.04), 1) }, Enum.EasingStyle.Back)
	if progress >= 1 then
		progressLabel.Text = "¡LISTO PARA RENACER! (" .. Format.money(player:GetAttribute("RebirthCost") or 0) .. ")"
	else
		progressLabel.Text = string.format("Progreso para renacer: %d%%", math.floor(progress * 100))
	end
end

-- Aviso de la siguiente compra: se llena según tu dinero y late cuando ya puedes
function Hud.setNext(info, cash: number)
	if not info then
		nextFrame.Visible = false
		return
	end
	nextFrame.Visible = true
	local ratio = info.Cost <= 0 and 1 or math.clamp(cash / info.Cost, 0, 1)
	Ui.tween(nextFill, 0.25, { Size = UDim2.fromScale(math.max(ratio, 0.03), 1) })
	if ratio >= 1 then
		nextLabel.Text = "¡YA PUEDES! " .. info.Name
		if not nextReady then
			Ui.pop(nextPop, 1.15)
		end
		nextReady = true
	else
		nextLabel.Text = string.format("Siguiente: %s · %d%%", info.Name, math.floor(ratio * 100))
		nextReady = false
	end
end

function Hud.updateTimers()
	local t = Workspace:GetServerTimeNow()
	local boostEnds = player:GetAttribute("BoostEnds") or 0
	if boostEnds > t then
		boostChip.Visible = true
		boostLabel.Text = "BOOST x" .. Config.BoostMultiplier .. "  " .. Format.time(boostEnds - t)
	else
		boostChip.Visible = false
	end

	local giftAt = player:GetAttribute("GiftReadyAt") or math.huge
	if giftAt <= t then
		giftLabel.Text = "¡LISTO!"
		-- latido para llamar la atención
		local beat = 1 + math.abs(math.sin(os.clock() * 4)) * 0.08
		giftPop.Scale = beat
	else
		giftLabel.Text = Format.time(giftAt - t)
		giftPop.Scale = 1
	end
end

---------------------------------------------------------------------------
-- Avisos
---------------------------------------------------------------------------
local toastCount = 0
function Hud.toast(text: string, color: Color3?, buttonText: string?, onClick: (() -> ())?)
	toastCount += 1
	local frame = Ui.new("Frame", {
		Size = UDim2.fromOffset(400, 46),
		BackgroundColor3 = Color3.fromRGB(25, 30, 45),
		BackgroundTransparency = 0.1,
		LayoutOrder = toastCount,
		Parent = toastList,
	}, { Ui.corner(14), Ui.stroke(3, color or Color3.fromRGB(10, 10, 20)) })
	local scale = Ui.new("UIScale", { Scale = 0.2, Parent = frame })
	Ui.tween(scale, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
	Ui.label({
		Size = UDim2.new(buttonText and 0.62 or 1, -16, 1, -12),
		Position = UDim2.fromOffset(8, 6),
		Text = text,
		TextColor3 = color or Color3.new(1, 1, 1),
		Parent = frame,
	})
	if buttonText then
		local b = Ui.new("TextButton", {
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -6, 0.5, 0),
			Size = UDim2.new(0.36, 0, 1, -10),
			BackgroundColor3 = Color3.fromRGB(60, 200, 90),
			Text = "",
			Parent = frame,
		}, { Ui.corner(10), Ui.stroke(2) })
		Ui.label({ Size = UDim2.new(1, -8, 1, -6), Position = UDim2.fromOffset(4, 3), Text = buttonText, Parent = b })
		b.Activated:Connect(function()
			if onClick then
				onClick()
			end
		end)
	end
	task.delay(buttonText and 4 or 2.6, function()
		Ui.tween(scale, 0.2, { Scale = 0 }).Completed:Wait()
		frame:Destroy()
	end)
end

-- Banner grande en el centro
function Hud.banner(title: string, subtitle: string?, color: Color3?)
	local holder = Ui.new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.32),
		Size = UDim2.fromOffset(560, 130),
		BackgroundTransparency = 1,
		ZIndex = 60,
		Parent = fxLayer,
	})
	Ui.autoScale(holder)
	local inner = Ui.new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = holder })
	local scale = Ui.new("UIScale", { Scale = 0, Parent = inner })
	local titleLabel = Ui.label({
		Size = UDim2.new(1, 0, 0.6, 0),
		Text = title,
		TextColor3 = color or GOLD,
		ZIndex = 61,
		Parent = inner,
	})
	titleLabel.Rotation = -4
	if subtitle then
		Ui.label({
			Position = UDim2.fromScale(0, 0.6),
			Size = UDim2.new(1, 0, 0.36, 0),
			Text = subtitle,
			ZIndex = 61,
			Parent = inner,
		})
	end
	Ui.tween(scale, 0.45, { Scale = 1 }, Enum.EasingStyle.Back)
	Ui.tween(titleLabel, 0.45, { Rotation = 0 }, Enum.EasingStyle.Back)
	task.delay(1.8, function()
		Ui.tween(scale, 0.25, { Scale = 0 }, Enum.EasingStyle.Back, Enum.EasingDirection.In).Completed:Wait()
		holder:Destroy()
	end)
end

-- Número de dinero que salta y sube
function Hud.floatingMoney(text: string, color: Color3?, big: boolean?, position: UDim2?)
	local size = big and UDim2.fromOffset(420, 90) or UDim2.fromOffset(200, 40)
	local holder = Ui.new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = position or UDim2.fromScale(0.5 + (math.random() - 0.5) * 0.1, 0.5),
		Size = size,
		BackgroundTransparency = 1,
		ZIndex = 55,
		Parent = fxLayer,
	})
	Ui.autoScale(holder)
	local label = Ui.label({ Size = UDim2.fromScale(1, 1), Text = text, TextColor3 = color or GREEN, ZIndex = 56, Parent = holder })
	local scale = Ui.new("UIScale", { Scale = 0.2, Parent = label })
	Ui.tween(scale, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
	local target = holder.Position - UDim2.fromScale(0, big and 0.12 or 0.06)
	Ui.tween(holder, 1.2, { Position = target }, Enum.EasingStyle.Quad)
	task.delay(0.7, function()
		Ui.tween(label, 0.5, { TextTransparency = 1 })
		local stroke = label:FindFirstChildOfClass("UIStroke")
		if stroke then
			Ui.tween(stroke, 0.5, { Transparency = 1 })
		end
	end)
	task.delay(1.3, function()
		holder:Destroy()
	end)
end

-- Monedas que vuelan hacia el contador de dinero
function Hud.coinBurst(count: number)
	for i = 1, count do
		local coin = Ui.label({
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(34, 34),
			Text = "$",
			TextColor3 = GOLD,
			ZIndex = 57,
			Parent = fxLayer,
		})
		local angle = math.random() * math.pi * 2
		local radius = 0.08 + math.random() * 0.1
		local mid = UDim2.fromScale(0.5 + math.cos(angle) * radius, 0.5 + math.sin(angle) * radius)
		task.delay(i * 0.02, function()
			Ui.tween(coin, 0.25, { Position = mid }, Enum.EasingStyle.Quad).Completed:Wait()
			Ui.tween(coin, 0.45, { Position = UDim2.new(0.5, 0, 0, 40), Size = UDim2.fromOffset(18, 18) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In).Completed
				:Wait()
			coin:Destroy()
		end)
	end
	task.delay(0.6, function()
		Ui.pop(cashPop, 1.2)
	end)
end

function Hud.flash(color: Color3?)
	local f = Ui.new("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = color or Color3.new(1, 1, 1),
		BackgroundTransparency = 0.1,
		ZIndex = 70,
		Parent = fxLayer,
	})
	Ui.tween(f, 0.8, { BackgroundTransparency = 1 }).Completed:Connect(function()
		f:Destroy()
	end)
end

function Hud.confetti(amount: number?)
	local colors = {
		Color3.fromRGB(255, 80, 80),
		Color3.fromRGB(255, 210, 50),
		Color3.fromRGB(90, 255, 120),
		Color3.fromRGB(80, 170, 255),
		Color3.fromRGB(220, 100, 255),
	}
	for _ = 1, amount or 70 do
		local piece = Ui.new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(math.random(), -0.05),
			Size = UDim2.fromOffset(math.random(8, 14), math.random(14, 22)),
			BackgroundColor3 = colors[math.random(#colors)],
			Rotation = math.random(0, 360),
			ZIndex = 65,
			Parent = fxLayer,
		})
		local duration = 1.6 + math.random() * 1.4
		Ui.tween(piece, duration, {
			Position = UDim2.fromScale(piece.Position.X.Scale + (math.random() - 0.5) * 0.3, 1.1),
			Rotation = piece.Rotation + math.random(-540, 540),
		}, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		task.delay(duration, function()
			piece:Destroy()
		end)
	end
end

function Hud.shakeCash()
	local frame = cashLabel.Parent
	local base = frame.Position
	task.spawn(function()
		for i = 1, 6 do
			frame.Position = base + UDim2.fromOffset(((i % 2) * 2 - 1) * (8 - i), 0)
			task.wait(0.03)
		end
		frame.Position = base
	end)
	local old = cashLabel.TextColor3
	cashLabel.TextColor3 = RED
	task.delay(0.35, function()
		cashLabel.TextColor3 = old
	end)
end

Hud.Colors = { Green = GREEN, Gold = GOLD, Red = RED }

return Hud
