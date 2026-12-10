--[[
	Construye con código todas las piezas del tycoon (no hace falta modelar
	nada en Studio para empezar). Más adelante puedes cambiar cualquier
	función por un modelo bonito clonado desde ServerStorage.

	Coordenadas locales de cada parcela (90x90):
	  origen = centro de la parcela, a ras del suelo
	  +Z = parte delantera (donde aparecen los botones y el jugador)
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)

local Builders = {}

Builders.PLOT_SIZE = 90

local LINE_Z = { [1] = -28, [2] = -14 }
local CONVEYOR_X_MIN, CONVEYOR_X_MAX = -36, 30

local function part(props, parent)
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in pairs(props) do
		p[k] = v
	end
	p.Parent = parent
	return p
end

local function at(plot, x, y, z)
	return plot.CFrame * CFrame.new(x, y, z)
end

local function billboard(adornee, text, size, offset, color)
	local gui = Instance.new("BillboardGui")
	gui.Size = size or UDim2.fromOffset(200, 50)
	gui.StudsOffset = offset or Vector3.new(0, 3, 0)
	gui.AlwaysOnTop = false
	gui.MaxDistance = 120
	gui.Adornee = adornee
	local label = Instance.new("TextLabel")
	label.Name = "Label"
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.TextColor3 = color or Color3.new(1, 1, 1)
	label.TextStrokeTransparency = 0
	label.Text = text
	label.Parent = gui
	gui.Parent = adornee
	return gui, label
end

Builders.billboard = billboard

-- Posición (local) de la boca de un gotero
function Builders.dropPoint(plot, item)
	local x = -32 + (item.Slot - 1) * 8
	return at(plot, x, 5.5, LINE_Z[item.Line]).Position
end

function Builders.buttonCFrame(plot, slot: number)
	local spacing = 18
	local x = (slot - (Config.ButtonSlots + 1) / 2) * spacing
	return at(plot, x, 0.5, 22)
end

function Builders.spawnCFrame(plot)
	-- Mirando hacia las máquinas (LookVector = -Z local)
	return at(plot, 0, 4, 38)
end

-- Suelo, recolector y botón de cobrar: lo que siempre existe
function Builders.buildBase(plot)
	local model = plot.Model
	local size = Builders.PLOT_SIZE

	plot.Base = part({
		Name = "Base",
		Size = Vector3.new(size, 1, size),
		CFrame = at(plot, 0, -0.45, 0), -- un pelín por encima del suelo para evitar parpadeos
		Color = Color3.fromRGB(70, 75, 85),
		Material = Enum.Material.Concrete,
	}, model)

	-- Recolector: aquí caen las gotas y se suma el dinero
	plot.Collector = part({
		Name = "Collector",
		Size = Vector3.new(6, 5, 24),
		CFrame = at(plot, 33.5, 2.5, -21),
		Color = Color3.fromRGB(35, 35, 40),
		Material = Enum.Material.DiamondPlate,
	}, model)
	part({
		Name = "CollectorGlow",
		Size = Vector3.new(6.2, 0.4, 24.2),
		CFrame = at(plot, 33.5, 5.1, -21),
		Color = Color3.fromRGB(0, 255, 120),
		Material = Enum.Material.Neon,
		CanCollide = false,
	}, model)

	-- Botón de cobrar
	plot.CollectPad = part({
		Name = "CollectPad",
		Size = Vector3.new(8, 0.6, 8),
		CFrame = at(plot, 34, 0.3, 0),
		Color = Color3.fromRGB(0, 230, 100),
		Material = Enum.Material.Neon,
	}, model)
	local _, pendingLabel = billboard(
		plot.CollectPad,
		"$0",
		UDim2.fromOffset(260, 80),
		Vector3.new(0, 6, 0),
		Color3.fromRGB(120, 255, 140)
	)
	plot.PendingLabel = pendingLabel
	billboard(plot.CollectPad, "¡PISA PARA COBRAR!", UDim2.fromOffset(240, 30), Vector3.new(0, 2.5, 0))

	-- Cartel con el nombre del dueño
	local signPost = part({
		Name = "OwnerSign",
		Size = Vector3.new(16, 4, 1),
		CFrame = at(plot, 0, 6, 44),
		Color = Color3.fromRGB(30, 30, 35),
		Transparency = 1,
		CanCollide = false,
	}, model)
	local _, ownerLabel = billboard(signPost, "Libre", UDim2.fromOffset(300, 60), Vector3.new(0, 0, 0), Color3.fromRGB(255, 230, 120))
	plot.OwnerLabel = ownerLabel

	Builders.buildConveyor(plot, 1)
end

function Builders.buildConveyor(plot, line: number, parent: Instance?)
	local model = parent or plot.Model
	local length = CONVEYOR_X_MAX - CONVEYOR_X_MIN
	local cx = (CONVEYOR_X_MIN + CONVEYOR_X_MAX) / 2
	local z = LINE_Z[line]
	local belt = part({
		Name = "Conveyor" .. line,
		Size = Vector3.new(length, 2, 6),
		CFrame = at(plot, cx, 1, z),
		Color = Color3.fromRGB(25, 25, 28),
		Material = Enum.Material.Fabric,
	}, model)
	-- Una pieza anclada con velocidad mueve lo que tiene encima (cinta transportadora)
	belt.AssemblyLinearVelocity = plot.CFrame.XVector * Config.ConveyorSpeed
	-- Bordes para que no se caigan las gotas
	for _, side in ipairs({ -1, 1 }) do
		part({
			Name = "Rail",
			Size = Vector3.new(length, 1.5, 0.5),
			CFrame = at(plot, cx, 2.75, z + side * 3.25),
			Color = Color3.fromRGB(255, 200, 0),
			Material = Enum.Material.SmoothPlastic,
		}, model)
	end
	return belt
end

local function newItemModel(plot, item)
	local m = Instance.new("Model")
	m.Name = item.Id
	m.Parent = plot.Model
	return m
end

local builders = {}

function builders.Dropper(plot, item, m)
	local x = -32 + (item.Slot - 1) * 8
	local z = LINE_Z[item.Line]
	local body = part({
		Name = "Body",
		Size = Vector3.new(5, 4, 5),
		CFrame = at(plot, x, 10, z),
		Color = item.Color,
		Material = Enum.Material.Metal,
	}, m)
	part({
		Name = "Stripe",
		Size = Vector3.new(5.2, 0.6, 5.2),
		CFrame = at(plot, x, 10, z),
		Color = item.Color:Lerp(Color3.new(1, 1, 1), 0.5),
		Material = Enum.Material.Neon,
		CanCollide = false,
	}, m)
	part({
		Name = "Pipe",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(3, 2.4, 2.4),
		CFrame = at(plot, x, 7, z) * CFrame.Angles(0, 0, math.pi / 2),
		Color = Color3.fromRGB(60, 60, 65),
		Material = Enum.Material.Metal,
		CanCollide = false,
	}, m)
	-- Soporte trasero
	part({
		Name = "Support",
		Size = Vector3.new(1, 12, 1),
		CFrame = at(plot, x, 6, z - 3.5),
		Color = Color3.fromRGB(60, 60, 65),
		Material = Enum.Material.Metal,
	}, m)
	m.PrimaryPart = body
end

function builders.Line(plot, item, m)
	Builders.buildConveyor(plot, item.Line, m)
end

function builders.Refiner(plot, item, m)
	local x = 13 + (item.Index - 1) * 3.5
	local zA, zB = -33, -9
	for _, z in ipairs({ zA, zB }) do
		part({
			Name = "Pillar",
			Size = Vector3.new(1.5, 9, 1.5),
			CFrame = at(plot, x, 4.5, z),
			Color = Color3.fromRGB(40, 40, 45),
			Material = Enum.Material.Metal,
		}, m)
	end
	local beam = part({
		Name = "Beam",
		Size = Vector3.new(1.5, 1.5, zB - zA + 1.5),
		CFrame = at(plot, x, 9, (zA + zB) / 2),
		Color = item.Color,
		Material = Enum.Material.Neon,
		CanCollide = false,
	}, m)
	local light = Instance.new("PointLight")
	light.Color = item.Color
	light.Range = 14
	light.Brightness = 2
	light.Parent = beam
	m.PrimaryPart = beam
end

local decor = {}

function decor.Floor(plot, m)
	part({
		Name = "Floor",
		Size = Vector3.new(Builders.PLOT_SIZE - 2, 0.2, Builders.PLOT_SIZE - 2),
		CFrame = at(plot, 0, 0.1, 0),
		Color = Color3.fromRGB(235, 235, 245),
		Material = Enum.Material.Marble,
	}, m)
end

function decor.Walls(plot, m)
	local half = Builders.PLOT_SIZE / 2
	local h = 6
	local color = Color3.fromRGB(80, 120, 220)
	part({ Name = "WallBack", Size = Vector3.new(Builders.PLOT_SIZE, h, 1), CFrame = at(plot, 0, h / 2, -half + 0.5), Color = color, Material = Enum.Material.Brick }, m)
	part({ Name = "WallLeft", Size = Vector3.new(1, h, Builders.PLOT_SIZE), CFrame = at(plot, -half + 0.5, h / 2, 0), Color = color, Material = Enum.Material.Brick }, m)
	part({ Name = "WallRight", Size = Vector3.new(1, h, Builders.PLOT_SIZE), CFrame = at(plot, half - 0.5, h / 2, 0), Color = color, Material = Enum.Material.Brick }, m)
	-- Muro delantero con hueco para entrar
	local gap = 24
	local seg = (Builders.PLOT_SIZE - gap) / 2
	for _, side in ipairs({ -1, 1 }) do
		part({
			Name = "WallFront",
			Size = Vector3.new(seg, h, 1),
			CFrame = at(plot, side * (gap / 2 + seg / 2), h / 2, half - 0.5),
			Color = color,
			Material = Enum.Material.Brick,
		}, m)
	end
end

function decor.Lamps(plot, m)
	local d = Builders.PLOT_SIZE / 2 - 4
	for _, pos in ipairs({ { -d, -d }, { d, -d }, { -d, d }, { d, d } }) do
		part({ Name = "Pole", Size = Vector3.new(1, 12, 1), CFrame = at(plot, pos[1], 6, pos[2]), Color = Color3.fromRGB(30, 30, 30), Material = Enum.Material.Metal }, m)
		local bulb = part({
			Name = "Bulb",
			Shape = Enum.PartType.Ball,
			Size = Vector3.new(3, 3, 3),
			CFrame = at(plot, pos[1], 13, pos[2]),
			Color = Color3.fromRGB(255, 80, 220),
			Material = Enum.Material.Neon,
		}, m)
		local light = Instance.new("PointLight")
		light.Color = bulb.Color
		light.Range = 25
		light.Parent = bulb
	end
end

function decor.Fountain(plot, m)
	local x, z = -22, 5
	part({ Name = "Basin", Shape = Enum.PartType.Cylinder, Size = Vector3.new(2, 14, 14), CFrame = at(plot, x, 1, z) * CFrame.Angles(0, 0, math.pi / 2), Color = Color3.fromRGB(200, 200, 210), Material = Enum.Material.Marble }, m)
	part({ Name = "Water", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.3, 12, 12), CFrame = at(plot, x, 2, z) * CFrame.Angles(0, 0, math.pi / 2), Color = Color3.fromRGB(60, 170, 255), Material = Enum.Material.Glass, Transparency = 0.3, CanCollide = false }, m)
	local spout = part({ Name = "Spout", Size = Vector3.new(1.5, 6, 1.5), CFrame = at(plot, x, 4, z), Color = Color3.fromRGB(200, 200, 210), Material = Enum.Material.Marble }, m)
	local attachment = Instance.new("Attachment")
	attachment.Position = Vector3.new(0, 3, 0)
	attachment.Parent = spout
	local water = Instance.new("ParticleEmitter")
	water.Color = ColorSequence.new(Color3.fromRGB(120, 200, 255))
	water.Rate = 40
	water.Lifetime = NumberRange.new(1, 1.5)
	water.Speed = NumberRange.new(12, 16)
	water.SpreadAngle = Vector2.new(20, 20)
	water.Acceleration = Vector3.new(0, -30, 0)
	water.Size = NumberSequence.new(0.5)
	water.Parent = attachment
end

function decor.Statue(plot, m)
	local x, z = 18, 5
	part({ Name = "Pedestal", Size = Vector3.new(6, 3, 6), CFrame = at(plot, x, 1.5, z), Color = Color3.fromRGB(40, 40, 45), Material = Enum.Material.Granite }, m)
	local gold = { Color = Color3.fromRGB(255, 200, 40), Material = Enum.Material.Foil }
	local function g(name, size, y, shape)
		local props = { Name = name, Size = size, CFrame = at(plot, x, y, z), Color = gold.Color, Material = gold.Material }
		if shape then
			props.Shape = shape
		end
		return part(props, m)
	end
	g("Legs", Vector3.new(2, 4, 1.5), 5)
	g("Torso", Vector3.new(3, 3.5, 1.5), 8.75)
	local head = g("Head", Vector3.new(2.2, 2.2, 2.2), 11.6, Enum.PartType.Ball)
	local sparkle = Instance.new("Sparkles")
	sparkle.SparkleColor = Color3.fromRGB(255, 230, 120)
	sparkle.Parent = head
end

function decor.Sign(plot, m)
	local board = part({
		Name = "Board",
		Size = Vector3.new(40, 10, 1),
		CFrame = at(plot, 0, 22, -44),
		Color = Color3.fromRGB(20, 20, 25),
		Material = Enum.Material.SmoothPlastic,
	}, m)
	for _, side in ipairs({ -1, 1 }) do
		part({ Name = "Leg", Size = Vector3.new(1.5, 17, 1.5), CFrame = at(plot, side * 15, 8.5, -44), Color = Color3.fromRGB(30, 30, 35), Material = Enum.Material.Metal }, m)
	end
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.Parent = board
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.TextColor3 = Color3.fromRGB(255, 220, 60)
	label.Text = (plot.Owner and plot.Owner.DisplayName or "Mi") .. " Tycoon"
	label.Parent = gui
	-- La cara "Front" mira a -Z local; la giramos para que mire hacia delante
	board.CFrame = board.CFrame * CFrame.Angles(0, math.pi, 0)
end

function builders.Decor(plot, item, m)
	local fn = decor[item.Decor]
	if fn then
		fn(plot, m)
	end
end

function Builders.buildItem(plot, item)
	local m = newItemModel(plot, item)
	local fn = builders[item.Kind]
	if fn then
		fn(plot, item, m)
	else
		warn("[Builders] Tipo desconocido:", item.Kind)
	end
	return m
end

-- Botón de compra (pad en el suelo)
function Builders.buildButton(plot, slot: number, itemId: string, name: string, cost: number, priceText: string)
	local pad = part({
		Name = "Button_" .. itemId,
		Size = Vector3.new(7, 0.6, 7),
		CFrame = Builders.buttonCFrame(plot, slot),
		Color = Color3.fromRGB(255, 70, 70),
		Material = Enum.Material.Neon,
	}, plot.ButtonFolder)
	pad:SetAttribute("ItemId", itemId)
	pad:SetAttribute("Cost", cost)
	local gui = Instance.new("BillboardGui")
	gui.Name = "Info"
	gui.Size = UDim2.fromOffset(220, 70)
	gui.StudsOffset = Vector3.new(0, 4, 0)
	gui.MaxDistance = 90
	gui.Adornee = pad
	local title = Instance.new("TextLabel")
	title.Name = "Title"
	title.Size = UDim2.fromScale(1, 0.5)
	title.BackgroundTransparency = 1
	title.Font = Enum.Font.FredokaOne
	title.TextScaled = true
	title.TextColor3 = Color3.new(1, 1, 1)
	title.TextStrokeTransparency = 0
	title.Text = name
	title.Parent = gui
	local price = Instance.new("TextLabel")
	price.Name = "Price"
	price.Position = UDim2.fromScale(0, 0.5)
	price.Size = UDim2.fromScale(1, 0.5)
	price.BackgroundTransparency = 1
	price.Font = Enum.Font.FredokaOne
	price.TextScaled = true
	price.TextColor3 = Color3.fromRGB(120, 255, 140)
	price.TextStrokeTransparency = 0
	price.Text = priceText
	price.Parent = gui
	gui.Parent = pad
	return pad
end

return Builders
