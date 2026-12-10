--[[
	Corazón del juego: parcelas, goteros, dinero, botones, renacer y regalo.
]]

local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Items = require(Shared.Items)
local Format = require(Shared.Format)
local Builders = require(script.Parent.Builders)
local DataService = require(script.Parent.DataService)

local TycoonService = {}

-- Ganchos que rellena MonetizationService
TycoonService.onSessionStarted = nil :: ((any) -> ())?
TycoonService.onBuyRequest = nil :: ((any, string) -> ())?

local REBIRTH_ID = "__rebirth"

local sessions = {} -- [Player] = session
local plots = {} -- lista de parcelas
local remotes

-- Valor medio extra por las gotas especiales (para calcular ingresos/seg)
local SPECIAL_FACTOR = 1
	+ Config.GoldenChance * (Config.GoldenMultiplier - 1)
	+ Config.RainbowChance * (Config.RainbowMultiplier - 1)

local function now()
	return workspace:GetServerTimeNow()
end

---------------------------------------------------------------------------
-- Utilidades
---------------------------------------------------------------------------
function TycoonService.fx(player: Player, kind: string, data)
	remotes.Fx:FireClient(player, kind, data or {})
end

function TycoonService.getSession(player: Player)
	return sessions[player]
end

function TycoonService.waitForSession(player: Player, timeout: number)
	local start = os.clock()
	while player.Parent and os.clock() - start < timeout do
		local s = sessions[player]
		if s then
			return s
		end
		task.wait(0.2)
	end
	return sessions[player]
end

local function itemBonus(session)
	local total = 0
	for id in pairs(session.Data.Owned) do
		local item = Items.ById[id]
		if item and item.Bonus then
			total += item.Bonus
		end
	end
	return total
end

function TycoonService.getMultiplier(session): number
	local m = (1 + itemBonus(session)) * (1 + Config.RebirthBonus * session.Data.Rebirths)
	if session.Passes.DoubleCash then
		m *= Config.DoubleCashMultiplier
	end
	if session.Passes.VIP then
		m *= Config.VIPMultiplier
	end
	if session.BoostEnds > now() then
		m *= Config.BoostMultiplier
	end
	return m
end

local function dropInterval(session): number
	local interval = Config.DropInterval
	if session.Passes.FastDroppers then
		interval *= Config.FastDropperFactor
	end
	return interval
end

-- Dinero medio por segundo (se usa para los packs y el regalo)
function TycoonService.getIncomePerSecond(session): number
	local base = 0
	for id in pairs(session.Data.Owned) do
		local item = Items.ById[id]
		if item and item.Kind == "Dropper" then
			base += item.Value
		end
	end
	return base / dropInterval(session) * TycoonService.getMultiplier(session) * SPECIAL_FACTOR
end

function TycoonService.refreshStats(session)
	local player = session.Player
	local data = session.Data
	local owned = 0
	for _ in pairs(data.Owned) do
		owned += 1
	end
	player:SetAttribute("Cash", data.Cash)
	player:SetAttribute("Rebirths", data.Rebirths)
	player:SetAttribute("Multiplier", TycoonService.getMultiplier(session))
	player:SetAttribute("IncomePerSecond", TycoonService.getIncomePerSecond(session))
	player:SetAttribute("BoostEnds", session.BoostEnds)
	player:SetAttribute("GiftReadyAt", session.GiftReadyAt)
	player:SetAttribute("Progress", owned / Items.Count)
	player:SetAttribute("RebirthCost", Config.RebirthCost)
	for key in pairs(Config.GamePasses) do
		player:SetAttribute("Pass_" .. key, session.Passes[key] == true)
	end
	local ls = player:FindFirstChild("leaderstats")
	if ls then
		ls.Dinero.Value = data.Cash
		ls.Renacer.Value = data.Rebirths
	end
end

local function updatePendingLabel(plot)
	local session = plot.Session
	if not session then
		plot.PendingLabel.Text = ""
		return
	end
	if session.Passes.AutoCollect then
		plot.PendingLabel.Text = "AUTO-COBRO ✓"
	else
		plot.PendingLabel.Text = Format.money(session.Pending)
	end
end

function TycoonService.addCash(session, amount: number)
	session.Data.Cash += amount
	if amount > 0 then
		session.Data.TotalEarned += amount
	end
	TycoonService.refreshStats(session)
end

-- Ingreso que llega desde el recolector
local function credit(session, amount: number)
	if session.Passes.AutoCollect then
		session.AutoIncome += amount
		TycoonService.addCash(session, amount)
	else
		session.Pending += amount
		updatePendingLabel(session.Plot)
	end
end

local function collect(session)
	if session.Pending <= 0 then
		return
	end
	local amount = session.Pending
	session.Pending = 0
	TycoonService.addCash(session, amount)
	updatePendingLabel(session.Plot)
	TycoonService.fx(session.Player, "Collected", { Amount = amount })
end

local function playerFromHit(hit: BasePart)
	local character = hit:FindFirstAncestorOfClass("Model")
	if not character then
		return nil
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then
		return nil
	end
	return Players:GetPlayerFromCharacter(character)
end

---------------------------------------------------------------------------
-- Gotas
---------------------------------------------------------------------------
local function spawnDrop(plot, item)
	local session = plot.Session
	local value = item.Value * TycoonService.getMultiplier(session)
	local kind = "Normal"
	local roll = math.random()
	if roll < Config.RainbowChance then
		kind = "Rainbow"
		value *= Config.RainbowMultiplier
	elseif roll < Config.RainbowChance + Config.GoldenChance then
		kind = "Golden"
		value *= Config.GoldenMultiplier
	end

	if plot.ActiveDrops >= Config.MaxDropsPerPlot then
		-- Demasiadas gotas en la cinta: se cobra directamente, nadie pierde dinero
		credit(session, value)
		return
	end

	local drop = Instance.new("Part")
	drop.Name = "Drop"
	drop.Size = kind == "Normal" and Vector3.new(1.2, 1.2, 1.2) or Vector3.new(1.8, 1.8, 1.8)
	drop.TopSurface = Enum.SurfaceType.Smooth
	drop.BottomSurface = Enum.SurfaceType.Smooth
	if kind == "Golden" then
		drop.Color = Color3.fromRGB(255, 205, 40)
		drop.Material = Enum.Material.Neon
		Instance.new("Sparkles").Parent = drop
	elseif kind == "Rainbow" then
		drop.Color = Color3.fromHSV(math.random(), 1, 1)
		drop.Material = Enum.Material.Neon
		local sparkles = Instance.new("Sparkles")
		sparkles.SparkleColor = Color3.fromRGB(255, 120, 255)
		sparkles.Parent = drop
		local light = Instance.new("PointLight")
		light.Range = 12
		light.Color = drop.Color
		light.Parent = drop
	else
		-- Cada estilo de gotero suelta una gota distinta
		drop.Color = item.Color
		if item.Style == "Industrial" then
			drop.Size = Vector3.new(1.6, 0.8, 1)
			drop.Material = Enum.Material.Metal
			drop.Reflectance = 0.2
		elseif item.Style == "Crystal" then
			drop.Material = Enum.Material.Glass
			drop.Reflectance = 0.3
			drop.Transparency = 0.15
		elseif item.Style == "Reactor" then
			drop.Shape = Enum.PartType.Ball
			drop.Size = Vector3.one * 1.5
			drop.Material = Enum.Material.Neon
		else
			drop.Material = Enum.Material.SmoothPlastic
		end
	end
	drop:SetAttribute("From", item.Id)
	local jitter = Vector3.new((math.random() - 0.5) * 0.6, 0, (math.random() - 0.5) * 0.6)
	drop.CFrame = CFrame.new(Builders.dropPoint(plot, item) + jitter)
	drop:SetAttribute("Value", value)
	drop:SetAttribute("Kind", kind)

	plot.ActiveDrops += 1
	drop.Destroying:Connect(function()
		plot.ActiveDrops -= 1
	end)
	drop.Parent = plot.DropsFolder
	pcall(function()
		drop:SetNetworkOwner(nil) -- el servidor controla la física (anti-trampas)
	end)
	Debris:AddItem(drop, 25)
end

local function onCollectorTouched(plot, hit: BasePart)
	if hit.Parent ~= plot.DropsFolder or hit:GetAttribute("Done") then
		return
	end
	hit:SetAttribute("Done", true)
	local value = hit:GetAttribute("Value") or 0
	local kind = hit:GetAttribute("Kind")
	hit:Destroy()
	local session = plot.Session
	if session then
		credit(session, value)
		if kind ~= "Normal" then
			TycoonService.fx(session.Player, "SpecialDrop", { Kind = kind, Amount = value })
		end
	end
end

---------------------------------------------------------------------------
-- Piezas con comportamiento: recolector de arriba, teletransportes y fuegos
---------------------------------------------------------------------------
local lastTeleport = {} -- [Player] = os.clock()

local function fireworkLoop(launcher: BasePart)
	task.spawn(function()
		while launcher.Parent do
			task.wait(2.5 + math.random() * 2.5)
			if not launcher.Parent then
				break
			end
			local color = Color3.fromHSV(math.random(), 0.75, 1)
			local rocket = Instance.new("Part")
			rocket.Name = "Rocket"
			rocket.Anchored = true
			rocket.CanCollide = false
			rocket.CanTouch = false
			rocket.CanQuery = false
			rocket.Size = Vector3.new(0.6, 1.6, 0.6)
			rocket.Color = color
			rocket.Material = Enum.Material.Neon
			rocket.CFrame = CFrame.new(launcher.Position + Vector3.new(0, 2, 0))
			rocket.Parent = launcher.Parent
			local tween = TweenService:Create(
				rocket,
				TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
				{ CFrame = rocket.CFrame + Vector3.new(math.random(-6, 6), 34, math.random(-6, 6)) }
			)
			tween:Play()
			tween.Completed:Wait()
			if not rocket.Parent then
				continue
			end
			-- ¡Explosión!
			rocket.Transparency = 1
			local burst = Instance.new("ParticleEmitter")
			burst.Texture = "rbxasset://textures/particles/sparkles_main.dds"
			burst.Color = ColorSequence.new(color, Color3.new(1, 1, 1))
			burst.LightEmission = 1
			burst.Size = NumberSequence.new(1.6, 0)
			burst.Lifetime = NumberRange.new(0.8, 1.4)
			burst.Speed = NumberRange.new(18, 26)
			burst.SpreadAngle = Vector2.new(180, 180)
			burst.Drag = 2
			burst.Acceleration = Vector3.new(0, -8, 0)
			burst.Rate = 500
			burst.Parent = rocket
			local flash = Instance.new("PointLight")
			flash.Color = color
			flash.Range = 40
			flash.Brightness = 4
			flash.Parent = rocket
			task.wait(0.12)
			burst.Enabled = false
			flash.Enabled = false
			Debris:AddItem(rocket, 2)
		end
	end)
end

local function hookItem(plot, model: Instance)
	for _, d in ipairs(model:GetDescendants()) do
		if not d:IsA("BasePart") then
			continue
		end
		if d:GetAttribute("Collector") then
			d.Touched:Connect(function(hit)
				onCollectorTouched(plot, hit)
			end)
		end
		local target = d:GetAttribute("Teleport")
		if typeof(target) == "CFrame" then
			d.Touched:Connect(function(hit)
				local player = playerFromHit(hit)
				if not player or not player.Character then
					return
				end
				local t = os.clock()
				if lastTeleport[player] and t - lastTeleport[player] < 1.5 then
					return
				end
				lastTeleport[player] = t
				player.Character:PivotTo(target)
				TycoonService.fx(player, "Teleport", {})
			end)
		end
		if d:GetAttribute("Firework") then
			fireworkLoop(d)
		end
	end
end

---------------------------------------------------------------------------
-- Botones
---------------------------------------------------------------------------
local function isAvailable(data, item)
	if data.Owned[item.Id] then
		return false
	end
	if item.Requires and not data.Owned[item.Requires] then
		return false
	end
	return true
end

local function allOwned(data)
	for _, item in ipairs(Items.List) do
		if not data.Owned[item.Id] then
			return false
		end
	end
	return true
end

-- Etiqueta pequeña encima de cada botón
local function itemTag(item): string
	if item.Kind == "Dropper" then
		return "GOTERO · " .. Format.money(item.Value) .. "/gota"
	elseif item.Kind == "Refiner" then
		return "MEJORA · +" .. math.floor(item.Bonus * 100) .. "% dinero"
	elseif item.Kind == "Decor" then
		return "DECORACIÓN · +" .. math.floor(item.Bonus * 100) .. "%"
	elseif item.Kind == "Line" then
		return "NUEVA CINTA"
	elseif item.Kind == "Floor" then
		return "🏢 NUEVO PISO 🏢"
	end
	return ""
end

local function refreshButtons(plot)
	local session = plot.Session
	local wanted = {}
	if session then
		local data = session.Data
		if allOwned(data) then
			table.insert(wanted, REBIRTH_ID)
		else
			local available = {}
			for _, item in ipairs(Items.List) do
				if isAvailable(data, item) then
					table.insert(available, item)
				end
			end
			table.sort(available, function(a, b)
				if a.Cost == b.Cost then
					return a.Order < b.Order
				end
				return a.Cost < b.Cost
			end)
			for i = 1, math.min(Config.ButtonSlots, #available) do
				table.insert(wanted, available[i].Id)
			end
		end
	end

	-- ¿Ha cambiado algo? Si no, no tocamos nada
	local key = table.concat(wanted, ",")
	if key == plot.ButtonKey then
		return
	end
	plot.ButtonKey = key
	plot.ButtonFolder:ClearAllChildren()

	for slot, id in ipairs(wanted) do
		local pad
		if id == REBIRTH_ID then
			pad = Builders.buildButton(
				plot,
				slot,
				id,
				"RENACER (+" .. math.floor(Config.RebirthBonus * 100) .. "% para siempre)",
				Config.RebirthCost,
				Format.money(Config.RebirthCost),
				"⭐ RENACER ⭐",
				true
			)
		else
			local item = Items.ById[id]
			local priceText = item.Cost <= 0 and "¡GRATIS!" or Format.money(item.Cost)
			pad = Builders.buildButton(plot, slot, id, item.Name, item.Cost, priceText, itemTag(item))
		end
		pad.Touched:Connect(function(hit)
			local player = playerFromHit(hit)
			if player and plot.Session and player == plot.Session.Player then
				TycoonService.tryBuy(plot.Session, id)
			end
		end)
	end
end

local function buildOwned(plot)
	for _, item in ipairs(Items.List) do
		if plot.Session.Data.Owned[item.Id] and not plot.ItemModels[item.Id] then
			plot.ItemModels[item.Id] = Builders.buildItem(plot, item)
			hookItem(plot, plot.ItemModels[item.Id])
		end
	end
end

local function clearPlotItems(plot)
	for id, model in pairs(plot.ItemModels) do
		model:Destroy()
		plot.ItemModels[id] = nil
	end
	plot.DropsFolder:ClearAllChildren()
	plot.DropTimers = {}
end

---------------------------------------------------------------------------
-- Compras con dinero del juego
---------------------------------------------------------------------------
local function doRebirth(session)
	local data = session.Data
	data.Rebirths += 1
	data.Cash = Config.StartingCash
	data.Owned = {}
	session.Pending = 0
	clearPlotItems(session.Plot)
	refreshButtons(session.Plot)
	updatePendingLabel(session.Plot)
	TycoonService.refreshStats(session)
	TycoonService.fx(session.Player, "Rebirth", {
		Rebirths = data.Rebirths,
		Bonus = Config.RebirthBonus * data.Rebirths,
	})
	task.spawn(TycoonService.save, session)
end

function TycoonService.tryBuy(session, id: string)
	local t = os.clock()
	if t - session.LastButton < 0.35 then
		return
	end
	session.LastButton = t
	local data = session.Data

	if id == REBIRTH_ID then
		if not allOwned(data) then
			return
		end
		if data.Cash < Config.RebirthCost then
			if t - session.LastNotEnough > 1.5 then
				session.LastNotEnough = t
				TycoonService.fx(session.Player, "NotEnough", { Missing = Config.RebirthCost - data.Cash })
			end
			return
		end
		doRebirth(session)
		return
	end

	local item = Items.ById[id]
	if not item or not isAvailable(data, item) then
		return
	end
	if data.Cash < item.Cost then
		if t - session.LastNotEnough > 1.5 then
			session.LastNotEnough = t
			TycoonService.fx(session.Player, "NotEnough", { Missing = item.Cost - data.Cash })
		end
		return
	end

	data.Cash -= item.Cost
	data.Owned[item.Id] = true
	local plot = session.Plot
	local model = Builders.buildItem(plot, item)
	plot.ItemModels[item.Id] = model
	hookItem(plot, model)
	refreshButtons(plot)
	TycoonService.refreshStats(session)

	local subtitle
	if item.Kind == "Dropper" then
		subtitle = Format.money(item.Value) .. " por gota"
	elseif item.Bonus then
		subtitle = "+" .. math.floor(item.Bonus * 100) .. "% de dinero"
	elseif item.Kind == "Line" then
		subtitle = "¡Nuevos goteros disponibles!"
	elseif item.Kind == "Floor" then
		subtitle = "¡Sube por la rampa o el teletransporte!"
	end
	TycoonService.fx(session.Player, "Purchased", {
		Name = item.Name,
		Subtitle = subtitle,
		Model = model,
		Progress = session.Player:GetAttribute("Progress"),
	})
end

---------------------------------------------------------------------------
-- Ventajas de pago (las llama MonetizationService)
---------------------------------------------------------------------------
local function applyCharacterPerks(session)
	local character = session.Player.Character
	if not character then
		return
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if humanoid and session.Passes.VIP then
		humanoid.WalkSpeed = Config.VIPWalkSpeed
	end
	local head = character:FindFirstChild("Head")
	if head and session.Passes.VIP and not head:FindFirstChild("VIPTag") then
		local gui, label = Builders.billboard(head, "VIP", UDim2.fromOffset(100, 30), Vector3.new(0, 2.5, 0), Color3.fromRGB(255, 210, 40))
		gui.Name = "VIPTag"
		label.Font = Enum.Font.FredokaOne
	end
end

function TycoonService.setPassOwned(session, key: string)
	session.Passes[key] = true
	if key == "AutoCollect" then
		collect(session)
	end
	applyCharacterPerks(session)
	updatePendingLabel(session.Plot)
	TycoonService.refreshStats(session)
end

function TycoonService.addBoost(session, seconds: number)
	session.BoostEnds = math.max(session.BoostEnds, now()) + seconds
	TycoonService.refreshStats(session)
end

function TycoonService.claimGift(session)
	if now() < session.GiftReadyAt then
		return
	end
	local amount = math.max(Config.GiftMinimum, TycoonService.getIncomePerSecond(session) * Config.GiftIncomeSeconds)
	session.GiftReadyAt = now() + Config.GiftInterval
	TycoonService.addCash(session, amount)
	TycoonService.fx(session.Player, "Gift", { Amount = amount })
end

---------------------------------------------------------------------------
-- Jugadores
---------------------------------------------------------------------------
function TycoonService.serialize(session)
	local data = session.Data
	data.BoostLeft = math.max(0, session.BoostEnds - now())
	data.GiftLeft = math.max(0, session.GiftReadyAt - now())
	return data
end

function TycoonService.save(session)
	if not session.CanSave then
		return false
	end
	return DataService.save(session.Player, TycoonService.serialize(session))
end

local function teleportToPlot(session)
	local character = session.Player.Character
	if character and session.Plot then
		character:PivotTo(Builders.spawnCFrame(session.Plot))
	end
end

local function onPlayerAdded(player: Player)
	local data, canSave = DataService.load(player)
	if not player.Parent then
		return
	end

	local plot
	for _, p in ipairs(plots) do
		if not p.Session then
			plot = p
			break
		end
	end
	if not plot then
		player:Kick("Servidor lleno. ¡Únete a otro servidor!")
		return
	end

	local session = {
		Player = player,
		Data = data,
		CanSave = canSave,
		Plot = plot,
		Passes = {},
		Pending = 0,
		AutoIncome = 0,
		LastButton = 0,
		LastNotEnough = 0,
		BoostEnds = now() + (data.BoostLeft or 0),
		GiftReadyAt = now() + (data.GiftLeft or Config.GiftInterval),
	}
	plot.Session = session
	plot.Owner = player
	Builders.setOwnerText(plot, player.DisplayName .. " Tycoon")
	sessions[player] = session

	local ls = Instance.new("Folder")
	ls.Name = "leaderstats"
	local cash = Instance.new("NumberValue")
	cash.Name = "Dinero"
	cash.Parent = ls
	local rebirths = Instance.new("IntValue")
	rebirths.Name = "Renacer"
	rebirths.Parent = ls
	ls.Parent = player

	player:SetAttribute("PlotIndex", plot.Index)
	buildOwned(plot)
	refreshButtons(plot)
	updatePendingLabel(plot)
	TycoonService.refreshStats(session)

	player.CharacterAdded:Connect(function()
		task.wait() -- espera a que el personaje esté en el mundo
		teleportToPlot(session)
		applyCharacterPerks(session)
	end)
	teleportToPlot(session)
	applyCharacterPerks(session)

	if not canSave then
		local text = RunService:IsStudio() and "Modo prueba: el progreso NO se guarda (activa API Services)"
			or "⚠ No se pudo cargar tu partida: hoy no se guardará el progreso."
		task.delay(2, TycoonService.fx, player, "Toast", { Text = text })
	end

	if TycoonService.onSessionStarted then
		TycoonService.onSessionStarted(session)
	end
end

local function onPlayerRemoving(player: Player)
	local session = sessions[player]
	if not session then
		return
	end
	TycoonService.save(session)
	sessions[player] = nil
	local plot = session.Plot
	clearPlotItems(plot)
	plot.Session = nil
	plot.Owner = nil
	Builders.setOwnerText(plot, "¡LIBRE!")
	refreshButtons(plot)
	updatePendingLabel(plot)
end

---------------------------------------------------------------------------
-- Mundo
---------------------------------------------------------------------------
local function createWorld()
	if not workspace:FindFirstChild("Baseplate") then
		local ground = Instance.new("Part")
		ground.Name = "Baseplate"
		ground.Anchored = true
		ground.Size = Vector3.new(600, 20, 600)
		ground.CFrame = CFrame.new(0, -10, 0)
		ground.Color = Color3.fromRGB(90, 170, 80)
		ground.Material = Enum.Material.Grass
		ground.Parent = workspace
	end
	if not workspace:FindFirstChildWhichIsA("SpawnLocation", true) then
		local spawn = Instance.new("SpawnLocation")
		spawn.Anchored = true
		spawn.Size = Vector3.new(8, 1, 8)
		spawn.CFrame = CFrame.new(0, 0.5, 0)
		spawn.Neutral = true
		spawn.Parent = workspace
	end

	local ok, err = pcall(Builders.setupLighting)
	if not ok then
		warn("[MegaTycoon] Luz:", err)
	end

	local folder = Instance.new("Folder")
	folder.Name = "Tycoons"
	folder.Parent = workspace
	local plotCFrames = {}

	local perRow = math.ceil(Config.PlotCount / 2)
	local spacing = Builders.PLOT_SIZE + 20
	for i = 1, Config.PlotCount do
		local row = (i <= perRow) and 0 or 1
		local col = (i - 1) % perRow
		local x = (col - (perRow - 1) / 2) * spacing
		local cf
		if row == 0 then
			-- fila de atrás: la parte delantera (+Z) mira al centro
			cf = CFrame.new(x, 0, -(Builders.PLOT_SIZE / 2 + 35))
		else
			cf = CFrame.new(x, 0, Builders.PLOT_SIZE / 2 + 35) * CFrame.Angles(0, math.pi, 0)
		end

		table.insert(plotCFrames, cf)
		local model = Instance.new("Model")
		model.Name = "Plot" .. i
		model.Parent = folder
		local buttons = Instance.new("Folder")
		buttons.Name = "Buttons"
		buttons.Parent = model
		local drops = Instance.new("Folder")
		drops.Name = "Drops"
		drops.Parent = model

		local plot: any = {
			Index = i,
			CFrame = cf,
			Model = model,
			ButtonFolder = buttons,
			DropsFolder = drops,
			ItemModels = {},
			DropTimers = {},
			ActiveDrops = 0,
			ButtonKey = nil,
			Accent = Config.PlotColors[(i - 1) % #Config.PlotColors + 1],
		}
		Builders.buildBase(plot)

		plot.Collector.Touched:Connect(function(hit)
			onCollectorTouched(plot, hit)
		end)
		plot.CollectPad.Touched:Connect(function(hit)
			local player = playerFromHit(hit)
			if player and plot.Session and player == plot.Session.Player then
				local t = os.clock()
				if t - plot.Session.LastButton >= 0.3 then
					plot.Session.LastButton = t
					collect(plot.Session)
				end
			end
		end)
		table.insert(plots, plot)
		updatePendingLabel(plot)
	end

	local okWorld, errWorld = pcall(Builders.buildWorld, plotCFrames)
	if not okWorld then
		warn("[MegaTycoon] Decoración del mundo:", errWorld)
	end
end

local function createRemotes()
	local folder = Instance.new("Folder")
	folder.Name = "Remotes"
	local fx = Instance.new("RemoteEvent")
	fx.Name = "Fx"
	fx.Parent = folder
	local action = Instance.new("RemoteEvent")
	action.Name = "Action"
	action.Parent = folder
	folder.Parent = ReplicatedStorage
	remotes = { Fx = fx, Action = action }
	return remotes
end

---------------------------------------------------------------------------
-- Arranque
---------------------------------------------------------------------------
function TycoonService.start()
	createRemotes()
	createWorld()

	Players.PlayerAdded:Connect(onPlayerAdded)
	for _, player in ipairs(Players:GetPlayers()) do
		task.spawn(onPlayerAdded, player)
	end
	Players.PlayerRemoving:Connect(onPlayerRemoving)

	-- Bucle de goteros
	RunService.Heartbeat:Connect(function(dt)
		for _, plot in ipairs(plots) do
			local session = plot.Session
			if session then
				local interval = dropInterval(session)
				for id in pairs(session.Data.Owned) do
					local item = Items.ById[id]
					if item and item.Kind == "Dropper" then
						local timer = (plot.DropTimers[id] or 0) + dt
						while timer >= interval do
							timer -= interval
							spawnDrop(plot, item)
						end
						plot.DropTimers[id] = timer
					end
				end
			end
		end
	end)

	-- Cada segundo: avisos de auto-cobro y fin del boost
	task.spawn(function()
		while true do
			task.wait(1)
			for _, session in pairs(sessions) do
				if session.AutoIncome > 0 then
					TycoonService.fx(session.Player, "AutoIncome", { Amount = session.AutoIncome })
					session.AutoIncome = 0
				end
				local boosted = session.BoostEnds > now()
				if boosted ~= session.WasBoosted then
					session.WasBoosted = boosted
					TycoonService.refreshStats(session)
				end
			end
		end
	end)

	-- Guardado automático
	task.spawn(function()
		while true do
			task.wait(Config.AutosaveInterval)
			for _, session in pairs(sessions) do
				task.spawn(TycoonService.save, session)
			end
		end
	end)

	game:BindToClose(function()
		local pending = 0
		for _, session in pairs(sessions) do
			pending += 1
			task.spawn(function()
				TycoonService.save(session)
				pending -= 1
			end)
		end
		local start = os.clock()
		while pending > 0 and os.clock() - start < 25 do
			task.wait(0.1)
		end
	end)

	-- Acciones del cliente (con límite anti-spam)
	local lastAction = {}
	remotes.Action.OnServerEvent:Connect(function(player, action, arg)
		local t = os.clock()
		if lastAction[player] and t - lastAction[player] < 0.25 then
			return
		end
		lastAction[player] = t
		local session = sessions[player]
		if not session or type(action) ~= "string" then
			return
		end
		if action == "Gift" then
			TycoonService.claimGift(session)
		elseif action == "Buy" and type(arg) == "string" and TycoonService.onBuyRequest then
			TycoonService.onBuyRequest(session, arg)
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		lastAction[player] = nil
		lastTeleport[player] = nil
	end)

	-- SOLO EN STUDIO: ayuda para probar rápido (no existe en el juego publicado).
	-- Desde la barra de comandos del servidor:
	--   game.ServerStorage.MegaDebug:Invoke("cash", 1e9)  -> te da dinero
	--   game.ServerStorage.MegaDebug:Invoke("state")      -> dinero y objetos
	if RunService:IsStudio() then
		local debug = Instance.new("BindableFunction")
		debug.Name = "MegaDebug"
		debug.OnInvoke = function(action, arg)
			local session = next(sessions) and sessions[next(sessions)]
			if not session then
				return "sin jugador"
			end
			if action == "cash" then
				TycoonService.addCash(session, tonumber(arg) or 1e6)
			end
			local owned = {}
			for itemId in pairs(session.Data.Owned) do
				table.insert(owned, itemId)
			end
			table.sort(owned)
			return string.format("cash=%s pending=%s owned=%s", Format.money(session.Data.Cash), Format.money(session.Pending), table.concat(owned, ","))
		end
		debug.Parent = game:GetService("ServerStorage")
	end
end

return TycoonService
