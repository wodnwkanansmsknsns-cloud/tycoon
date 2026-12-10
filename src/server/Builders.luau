--[[
	Construye con código todas las piezas del tycoon (no hace falta modelar
	nada en Studio para empezar). Más adelante puedes cambiar cualquier
	función por un modelo bonito clonado desde ServerStorage.

	Coordenadas locales de cada parcela (90x90):
	  origen = centro de la parcela, a ras del suelo
	  +Z = parte delantera (donde aparecen los botones y el jugador)
	  Segundo piso: plataforma sobre la mitad de atrás (Z de -45 a -3),
	  a la altura Builders.FLOOR2_Y.
]]

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)

local Builders = {}

Builders.PLOT_SIZE = 90
Builders.FLOOR2_Y = 18.5 -- altura del suelo del segundo piso

local F2 = Builders.FLOOR2_Y

-- Cintas: 1 y 2 abajo, 3 y 4 en el segundo piso (Mega Goteros, más separados)
local LINES = {
	[1] = { Z = -28, Y = 0, Start = -32, Step = 8, Big = false },
	[2] = { Z = -14, Y = 0, Start = -32, Step = 8, Big = false },
	[3] = { Z = -34, Y = F2, Start = -29, Step = 15, Big = true },
	[4] = { Z = -18, Y = F2, Start = -29, Step = 15, Big = true },
}
local CONVEYOR_X_MIN, CONVEYOR_X_MAX = -36, 30

local DARK = Color3.fromRGB(38, 40, 52)
local STEEL = Color3.fromRGB(95, 100, 115)
local WHITE = Color3.fromRGB(245, 245, 255)
local GOLD = Color3.fromRGB(255, 200, 40)

---------------------------------------------------------------------------
-- Ayudas
---------------------------------------------------------------------------
local function part(props, parent)
	local className = props.ClassName or "Part"
	local p = Instance.new(className)
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in pairs(props) do
		if k ~= "ClassName" then
			p[k] = v
		end
	end
	p.Parent = parent
	return p
end

-- Pieza solo decorativa: no choca, no se toca y no la detectan los rayos
local function deco(props, parent)
	props.CanCollide = false
	props.CanTouch = false
	props.CanQuery = false
	return part(props, parent)
end

local function at(plot, x, y, z)
	return plot.CFrame * CFrame.new(x, y, z)
end

-- Un cilindro "de pie" (en Roblox los cilindros van tumbados en el eje X)
local UPRIGHT = CFrame.Angles(0, 0, math.pi / 2)

local function light(parent, color, range, brightness)
	local l = Instance.new("PointLight")
	l.Color = color
	l.Range = range or 12
	l.Brightness = brightness or 1.5
	l.Shadows = false
	l.Parent = parent
	return l
end

local function billboard(adornee, text, size, offset, color)
	local gui = Instance.new("BillboardGui")
	gui.Size = size or UDim2.fromOffset(200, 50)
	gui.StudsOffset = offset or Vector3.new(0, 3, 0)
	gui.AlwaysOnTop = false
	gui.MaxDistance = 120
	gui.LightInfluence = 0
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

-- Cartel pegado a una cara de una pieza
-- faceHeight = alto de la cara en studs: el texto escalado de Roblox llega como
-- mucho a 100 píxeles, así que en carteles grandes usamos menos píxeles por stud.
local function surfaceText(partInstance, face, text, color, background, faceHeight)
	local gui = Instance.new("SurfaceGui")
	gui.Face = face
	gui.LightInfluence = 0
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = math.clamp(120 / ((faceHeight or 4) * 0.8), 6, 50)
	gui.Parent = partInstance
	local label = Instance.new("TextLabel")
	label.Name = "Label"
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = background and 0 or 1
	label.BackgroundColor3 = background or Color3.new()
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.TextColor3 = color or Color3.new(1, 1, 1)
	label.TextStrokeTransparency = 0.2
	label.Text = text
	label.Parent = gui
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0.04, 0)
	pad.PaddingRight = UDim.new(0.04, 0)
	pad.PaddingTop = UDim.new(0.08, 0)
	pad.PaddingBottom = UDim.new(0.08, 0)
	pad.Parent = label
	return label
end

local function sparkles(parent, color, rate)
	local a = Instance.new("Attachment")
	a.Parent = parent
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	e.Color = ColorSequence.new(color or GOLD, Color3.new(1, 1, 1))
	e.LightEmission = 1
	e.Size = NumberSequence.new(0.6, 0)
	e.Lifetime = NumberRange.new(0.6, 1.2)
	e.Speed = NumberRange.new(2, 5)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Rate = rate or 6
	e.Parent = a
	return e
end

---------------------------------------------------------------------------
-- Posiciones
---------------------------------------------------------------------------
local function dropperX(item)
	local line = LINES[item.Line]
	return line.Start + (item.Slot - 1) * line.Step
end

-- Posición (mundo) de la boca de un gotero
function Builders.dropPoint(plot, item)
	local line = LINES[item.Line]
	return at(plot, dropperX(item), line.Y + 5.5, line.Z).Position
end

function Builders.buttonCFrame(plot, slot: number)
	local spacing = 18
	local x = (slot - (Config.ButtonSlots + 1) / 2) * spacing
	return at(plot, x, 0.35, 22)
end

function Builders.spawnCFrame(plot)
	-- Mirando hacia las máquinas (LookVector = -Z local)
	return at(plot, 0, 4, 36)
end

function Builders.setOwnerText(plot, text: string)
	for _, label in ipairs(plot.OwnerLabels or {}) do
		label.Text = text
	end
end

---------------------------------------------------------------------------
-- Mundo: luz, cielo, plaza, árboles y farolas
---------------------------------------------------------------------------
function Builders.setupLighting()
	Lighting.ClockTime = 14.5
	Lighting.Brightness = 2.6
	Lighting.Ambient = Color3.fromRGB(70, 70, 90)
	Lighting.OutdoorAmbient = Color3.fromRGB(140, 140, 160)
	Lighting.EnvironmentDiffuseScale = 1
	Lighting.EnvironmentSpecularScale = 1
	Lighting.GlobalShadows = true

	local function ensure(className, name)
		local obj = Lighting:FindFirstChild(name)
		if not obj then
			obj = Instance.new(className)
			obj.Name = name
			obj.Parent = Lighting
		end
		return obj
	end

	local atmosphere = ensure("Atmosphere", "MegaAtmosphere")
	atmosphere.Density = 0.28
	atmosphere.Offset = 0.2
	atmosphere.Color = Color3.fromRGB(200, 215, 255)
	atmosphere.Decay = Color3.fromRGB(110, 120, 180)
	atmosphere.Glare = 0.2
	atmosphere.Haze = 1

	local bloom = ensure("BloomEffect", "MegaBloom")
	bloom.Intensity = 0.7
	bloom.Size = 28
	bloom.Threshold = 1.4

	local color = ensure("ColorCorrectionEffect", "MegaColor")
	color.Saturation = 0.18
	color.Contrast = 0.08
	color.Brightness = 0.02
	color.TintColor = Color3.fromRGB(255, 250, 245)

	local rays = ensure("SunRaysEffect", "MegaSunRays")
	rays.Intensity = 0.06
	rays.Spread = 0.8
end

local function tree(folder, pos: Vector3, scale: number)
	local trunkH = 7 * scale
	deco({
		Name = "Trunk",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(trunkH, 1.6 * scale, 1.6 * scale),
		CFrame = CFrame.new(pos + Vector3.new(0, trunkH / 2, 0)) * UPRIGHT,
		Color = Color3.fromRGB(110, 75, 50),
		Material = Enum.Material.Wood,
	}, folder)
	local greens = { Color3.fromRGB(70, 170, 70), Color3.fromRGB(90, 195, 80), Color3.fromRGB(55, 150, 75) }
	local blobs = { { 0, 0, 0, 7 }, { 2.2, -1, 1.2, 5 }, { -2, -0.8, -1.4, 5.2 }, { 0.6, 2.4, -0.4, 4.6 } }
	for i, b in ipairs(blobs) do
		deco({
			Name = "Leaves",
			Shape = Enum.PartType.Ball,
			Size = Vector3.one * b[4] * scale,
			CFrame = CFrame.new(pos + Vector3.new(b[1] * scale, trunkH + 1.5 * scale + b[2] * scale, b[3] * scale)),
			Color = greens[(i - 1) % #greens + 1],
			Material = Enum.Material.Grass,
		}, folder)
	end
end

local function flowerBed(folder, pos: Vector3, width: number)
	deco({
		Name = "Bed",
		Size = Vector3.new(width, 0.8, 3),
		CFrame = CFrame.new(pos + Vector3.new(0, 0.4, 0)),
		Color = Color3.fromRGB(90, 65, 45),
		Material = Enum.Material.Ground,
	}, folder)
	local colors = { Color3.fromRGB(255, 90, 140), Color3.fromRGB(255, 220, 60), Color3.fromRGB(150, 110, 255), WHITE }
	local n = math.floor(width / 1.6)
	for i = 1, n do
		local x = -width / 2 + (i - 0.5) * (width / n)
		deco({
			Name = "Flower",
			Shape = Enum.PartType.Ball,
			Size = Vector3.one * 1.1,
			CFrame = CFrame.new(pos + Vector3.new(x, 1.2, (i % 2 == 0) and 0.6 or -0.6)),
			Color = colors[(i - 1) % #colors + 1],
			Material = Enum.Material.SmoothPlastic,
		}, folder)
	end
end

local function lampPost(folder, pos: Vector3, color: Color3)
	deco({
		Name = "Post",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(11, 0.8, 0.8),
		CFrame = CFrame.new(pos + Vector3.new(0, 5.5, 0)) * UPRIGHT,
		Color = Color3.fromRGB(30, 30, 38),
		Material = Enum.Material.Metal,
	}, folder)
	local bulb = deco({
		Name = "Bulb",
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * 2,
		CFrame = CFrame.new(pos + Vector3.new(0, 11.6, 0)),
		Color = color,
		Material = Enum.Material.Neon,
	}, folder)
	light(bulb, color, 22, 1.4)
end

function Builders.buildWorld(plotCFrames)
	local folder = Instance.new("Folder")
	folder.Name = "World"
	folder.Parent = workspace

	local baseplate = workspace:FindFirstChild("Baseplate")
	if baseplate and baseplate:IsA("BasePart") then
		baseplate.Color = Color3.fromRGB(96, 178, 84)
		baseplate.Material = Enum.Material.Grass
	end

	-- Plaza central (entre las dos filas de parcelas)
	local plazaLength = 380
	part({
		Name = "Plaza",
		Size = Vector3.new(plazaLength, 1, 64),
		CFrame = CFrame.new(0, -0.4, 0),
		Color = Color3.fromRGB(215, 210, 200),
		Material = Enum.Material.Pavement,
	}, folder)
	for _, side in ipairs({ -1, 1 }) do
		-- Bordillo
		part({
			Name = "Curb",
			Size = Vector3.new(plazaLength, 0.6, 1.5),
			CFrame = CFrame.new(0, 0.3, side * 32.75),
			Color = Color3.fromRGB(240, 240, 245),
			Material = Enum.Material.SmoothPlastic,
		}, folder)
	end
	-- Camino central de colores
	part({
		Name = "Stripe",
		Size = Vector3.new(plazaLength, 0.1, 6),
		CFrame = CFrame.new(0, 0.12, 0),
		Color = Color3.fromRGB(255, 120, 170),
		Material = Enum.Material.SmoothPlastic,
	}, folder)

	-- Isla del spawn: círculo con anillo de neón y monedas gigantes
	part({
		Name = "Hub",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.6, 28, 28),
		CFrame = CFrame.new(0, 0.3, 0) * UPRIGHT,
		Color = Color3.fromRGB(250, 250, 255),
		Material = Enum.Material.Marble,
	}, folder)
	deco({
		Name = "HubRing",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.5, 30, 30),
		CFrame = CFrame.new(0, 0.2, 0) * UPRIGHT,
		Color = Color3.fromRGB(255, 200, 40),
		Material = Enum.Material.Neon,
	}, folder)
	local spawn = workspace:FindFirstChildWhichIsA("SpawnLocation", true)
	if spawn then
		spawn.Color = Color3.fromRGB(255, 200, 40)
		spawn.Material = Enum.Material.Neon
		spawn.CFrame = CFrame.new(0, 0.7, 0)
		local decal = spawn:FindFirstChildOfClass("Decal")
		if decal then
			decal:Destroy()
		end
	end
	for _, x in ipairs({ -22, 22 }) do
		local coin = deco({
			Name = "GiantCoin",
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(1.2, 9, 9),
			CFrame = CFrame.new(x, 7, 0) * CFrame.Angles(0, math.pi / 2, 0),
			Color = GOLD,
			Material = Enum.Material.Foil,
		}, folder)
		coin:SetAttribute("Spin", 1.2)
		surfaceText(coin, Enum.NormalId.Right, "$", Color3.fromRGB(170, 100, 10), nil, 9)
		surfaceText(coin, Enum.NormalId.Left, "$", Color3.fromRGB(170, 100, 10), nil, 9)
		sparkles(coin, GOLD, 5)
		deco({
			Name = "CoinStand",
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(2.5, 4, 4),
			CFrame = CFrame.new(x, 1.25, 0) * UPRIGHT,
			Color = WHITE,
			Material = Enum.Material.Marble,
		}, folder)
	end

	-- Farolas a los lados de la plaza
	local lampColors = { Color3.fromRGB(255, 220, 150), Color3.fromRGB(255, 120, 200), Color3.fromRGB(120, 220, 255) }
	local i = 0
	for x = -180, 180, 40 do
		for _, side in ipairs({ -1, 1 }) do
			i += 1
			lampPost(folder, Vector3.new(x, 0, side * 30.5), lampColors[i % #lampColors + 1])
		end
	end

	-- Árboles y flores entre parcelas y alrededor
	local rng = Random.new(7)
	local plotXs = {}
	for _, cf in ipairs(plotCFrames) do
		plotXs[math.floor(cf.Position.X + 0.5)] = true
	end
	local xs = {}
	for x in pairs(plotXs) do
		table.insert(xs, x)
	end
	table.sort(xs)
	local half = Builders.PLOT_SIZE / 2
	local gapXs = {}
	for k = 1, #xs - 1 do
		table.insert(gapXs, (xs[k] + xs[k + 1]) / 2)
	end
	table.insert(gapXs, xs[1] - half - 14)
	table.insert(gapXs, xs[#xs] + half + 14)
	for _, gx in ipairs(gapXs) do
		for _, side in ipairs({ -1, 1 }) do
			for _, dz in ipairs({ 44, 72, 100, 124 }) do
				tree(folder, Vector3.new(gx + rng:NextNumber(-2, 2), 0, side * dz), rng:NextNumber(0.9, 1.3))
			end
		end
	end
	for _, x in ipairs(xs) do
		for _, side in ipairs({ -1, 1 }) do
			-- flores a los lados de la entrada de cada parcela
			flowerBed(folder, Vector3.new(x - 28, 0, side * 36.5), 18)
			flowerBed(folder, Vector3.new(x + 28, 0, side * 36.5), 18)
		end
	end
	-- Árboles al final de la plaza
	for _, ex in ipairs({ -200, 200 }) do
		for _, z in ipairs({ -22, 0, 22 }) do
			tree(folder, Vector3.new(ex, 0, z), rng:NextNumber(1.1, 1.5))
		end
	end

	return folder
end

---------------------------------------------------------------------------
-- Parcela: suelo, borde, arco de entrada, recolector y botón de cobrar
---------------------------------------------------------------------------
local function buildCollector(plot, y: number, zCenter: number, parent: Instance)
	local accent = plot.Accent
	local collector = part({
		Name = "Collector",
		Size = Vector3.new(6, 5, 24),
		CFrame = at(plot, 33.5, y + 2.5, zCenter),
		Color = Color3.fromRGB(32, 34, 44),
		Material = Enum.Material.DiamondPlate,
	}, parent)
	local glow = deco({
		Name = "CollectorGlow",
		Size = Vector3.new(6.2, 0.4, 24.2),
		CFrame = at(plot, 33.5, y + 5.1, zCenter),
		Color = Color3.fromRGB(0, 255, 120),
		Material = Enum.Material.Neon,
	}, parent)
	light(glow, Color3.fromRGB(0, 255, 120), 14, 1.2)
	sparkles(glow, Color3.fromRGB(120, 255, 160), 8)
	-- Caja fuerte con el símbolo $ mirando a la parcela
	local vault = part({
		Name = "Vault",
		Size = Vector3.new(6, 8, 8),
		CFrame = at(plot, 39.5, y + 4, zCenter),
		Color = Color3.fromRGB(55, 58, 72),
		Material = Enum.Material.Metal,
	}, parent)
	surfaceText(vault, Enum.NormalId.Left, "$", Color3.fromRGB(120, 255, 150), nil, 8)
	deco({
		Name = "VaultTrim",
		Size = Vector3.new(6.3, 0.5, 8.3),
		CFrame = at(plot, 39.5, y + 8, zCenter),
		Color = accent,
		Material = Enum.Material.Neon,
	}, parent)
	return collector
end

function Builders.buildBase(plot)
	local model = plot.Model
	local size = Builders.PLOT_SIZE
	local half = size / 2
	local accent = plot.Accent

	plot.Base = part({
		Name = "Base",
		Size = Vector3.new(size, 1, size),
		CFrame = at(plot, 0, -0.45, 0), -- un pelín por encima del suelo para evitar parpadeos
		Color = Color3.fromRGB(64, 68, 84),
		Material = Enum.Material.Concrete,
	}, model)

	-- Borde de neón del color de la parcela
	for _, e in ipairs({ { 0, -half + 0.5, size, 1 }, { 0, half - 0.5, size, 1 }, { -half + 0.5, 0, 1, size }, { half - 0.5, 0, 1, size } }) do
		deco({
			Name = "Trim",
			Size = Vector3.new(e[3], 0.3, e[4]),
			CFrame = at(plot, e[1], 0.2, e[2]),
			Color = accent,
			Material = Enum.Material.Neon,
		}, model)
	end
	-- Camino de entrada
	deco({
		Name = "Walkway",
		Size = Vector3.new(14, 0.15, 26),
		CFrame = at(plot, 0, 0.12, 32),
		Color = Color3.fromRGB(225, 220, 210),
		Material = Enum.Material.Pavement,
	}, model)

	-- Arco de entrada con el nombre del dueño
	plot.OwnerLabels = {}
	for _, side in ipairs({ -1, 1 }) do
		part({
			Name = "ArchPillar",
			Size = Vector3.new(2.5, 14, 2.5),
			CFrame = at(plot, side * 13.5, 7, 43.5),
			Color = WHITE,
			Material = Enum.Material.SmoothPlastic,
		}, model)
		local cap = deco({
			Name = "ArchCap",
			Shape = Enum.PartType.Ball,
			Size = Vector3.one * 3,
			CFrame = at(plot, side * 13.5, 15.5, 43.5),
			Color = accent,
			Material = Enum.Material.Neon,
		}, model)
		light(cap, accent, 16, 1.5)
	end
	local beam = part({
		Name = "ArchSign",
		Size = Vector3.new(30, 4, 1.5),
		CFrame = at(plot, 0, 12.5, 43.5),
		Color = Color3.fromRGB(28, 30, 42),
		Material = Enum.Material.SmoothPlastic,
	}, model)
	deco({
		Name = "ArchTrim",
		Size = Vector3.new(30.4, 0.5, 1.9),
		CFrame = at(plot, 0, 14.6, 43.5),
		Color = accent,
		Material = Enum.Material.Neon,
	}, model)
	-- Back = +Z (hacia la calle), Front = -Z (hacia dentro de la parcela)
	table.insert(plot.OwnerLabels, surfaceText(beam, Enum.NormalId.Back, "¡LIBRE!", Color3.fromRGB(255, 230, 120)))
	table.insert(plot.OwnerLabels, surfaceText(beam, Enum.NormalId.Front, "¡LIBRE!", Color3.fromRGB(255, 230, 120)))
	-- Compatibilidad: algunos sitios usan plot.OwnerLabel
	plot.OwnerLabel = plot.OwnerLabels[1]

	-- Recolector de abajo
	plot.Collector = buildCollector(plot, 0, -21, model)

	-- Botón de cobrar (un disco grande)
	part({
		Name = "CollectRing",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.4, 11, 11),
		CFrame = at(plot, 34, 0.2, 0) * UPRIGHT,
		Color = Color3.fromRGB(28, 30, 40),
		Material = Enum.Material.SmoothPlastic,
	}, model)
	plot.CollectPad = part({
		Name = "CollectPad",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.6, 9, 9),
		CFrame = at(plot, 34, 0.35, 0) * UPRIGHT,
		Color = Color3.fromRGB(0, 230, 100),
		Material = Enum.Material.Neon,
	}, model)
	light(plot.CollectPad, Color3.fromRGB(0, 255, 120), 14, 1.5)
	local _, pendingLabel = billboard(
		plot.CollectPad,
		"$0",
		UDim2.fromOffset(260, 80),
		Vector3.new(0, 6, 0),
		Color3.fromRGB(120, 255, 140)
	)
	plot.PendingLabel = pendingLabel
	billboard(plot.CollectPad, "¡PISA PARA COBRAR!", UDim2.fromOffset(240, 30), Vector3.new(0, 2.5, 0))

	Builders.buildConveyor(plot, 1)
end

function Builders.buildConveyor(plot, line: number, parent: Instance?)
	local model = parent or plot.Model
	local info = LINES[line]
	local length = CONVEYOR_X_MAX - CONVEYOR_X_MIN
	local cx = (CONVEYOR_X_MIN + CONVEYOR_X_MAX) / 2
	local z = info.Z
	local y = info.Y
	local belt = part({
		Name = "Conveyor" .. line,
		Size = Vector3.new(length, 2, 6),
		CFrame = at(plot, cx, y + 1, z),
		Color = Color3.fromRGB(28, 28, 34),
		Material = Enum.Material.Fabric,
	}, model)
	-- Una pieza anclada con velocidad mueve lo que tiene encima (cinta transportadora)
	belt.AssemblyLinearVelocity = plot.CFrame.XVector * Config.ConveyorSpeed
	belt:SetAttribute("Belt", true)
	-- Bordes para que no se caigan las gotas, con una línea de neón encima
	for _, side in ipairs({ -1, 1 }) do
		part({
			Name = "Rail",
			Size = Vector3.new(length, 1.5, 0.5),
			CFrame = at(plot, cx, y + 2.75, z + side * 3.25),
			Color = STEEL,
			Material = Enum.Material.Metal,
		}, model)
		deco({
			Name = "RailGlow",
			Size = Vector3.new(length, 0.2, 0.6),
			CFrame = at(plot, cx, y + 3.55, z + side * 3.25),
			Color = plot.Accent,
			Material = Enum.Material.Neon,
		}, model)
	end
	-- Rodillos en los extremos
	for _, ex in ipairs({ CONVEYOR_X_MIN, CONVEYOR_X_MAX }) do
		deco({
			Name = "Roller",
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(6.2, 2.2, 2.2),
			CFrame = at(plot, ex, y + 1, z) * CFrame.Angles(0, math.pi / 2, 0),
			Color = Color3.fromRGB(255, 200, 0),
			Material = Enum.Material.Metal,
		}, model)
	end
	return belt
end

---------------------------------------------------------------------------
-- Objetos que se compran
---------------------------------------------------------------------------
local function newItemModel(plot, item)
	local m = Instance.new("Model")
	m.Name = item.Id
	m.Parent = plot.Model
	return m
end

local builders = {}

-- GOTEROS: 4 estilos que cambian mucho según la mejora
--   Rustic     : caja de madera/piedra con monedas encima y engranaje
--   Industrial : depósito metálico con tuberías, manómetro y chimenea
--   Crystal    : cristal gigante flotando sobre un pedestal con anillo
--   Reactor    : Mega Goteros del 2º piso, reactor con núcleo y anillos
-- Las piezas con "Spin"/"SpinSelf" las mueve el cliente (gratis para el servidor).
local function shade(c: Color3, k: number)
	return c:Lerp(Color3.new(0, 0, 0), k)
end
local function tint(c: Color3, k: number)
	return c:Lerp(Color3.new(1, 1, 1), k)
end

local function material(name, default)
	local ok, value = pcall(function()
		return Enum.Material[name]
	end)
	return (ok and value) or default
end

-- Boca por donde salen las gotas (las gotas aparecen a 5.5 de altura)
local function spout(m, o, color)
	deco({
		Name = "Funnel",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(1.4, 2.6, 2.6),
		CFrame = o * CFrame.new(0, 7.3, 0) * UPRIGHT,
		Color = Color3.fromRGB(55, 58, 68),
		Material = Enum.Material.Metal,
	}, m)
	deco({
		Name = "FunnelGlow",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.2, 2.8, 2.8),
		CFrame = o * CFrame.new(0, 6.55, 0) * UPRIGHT,
		Color = color,
		Material = Enum.Material.Neon,
	}, m)
end

-- Engranaje en cruz que gira sobre su eje (cf: su eje X es el eje de giro)
local function gear(m, cf: CFrame, color: Color3, speed: number)
	deco({
		Name = "GearHub",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.6, 1.2, 1.2),
		CFrame = cf,
		Color = shade(color, 0.3),
		Material = Enum.Material.Metal,
	}, m)
	for _, size in ipairs({ Vector3.new(0.4, 3, 0.6), Vector3.new(0.4, 0.6, 3) }) do
		local arm = deco({ Name = "Gear", Size = size, CFrame = cf, Color = color, Material = Enum.Material.Metal }, m)
		arm:SetAttribute("SpinSelf", speed)
		arm:SetAttribute("Phase", 0)
	end
end

local function emitter(parent, props)
	local a = Instance.new("Attachment")
	a.Parent = parent
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	e.LightEmission = 1
	for k, v in pairs(props) do
		e[k] = v
	end
	e.Parent = a
	return e
end

local dropperStyles = {}

function dropperStyles.Rustic(item, m, o)
	local c = item.Color
	local mat = material(item.Mat or "WoodPlanks", Enum.Material.WoodPlanks)
	local body = part({ Name = "Body", Size = Vector3.new(5, 4, 5), CFrame = o * CFrame.new(0, 10, 0), Color = c, Material = mat }, m)
	-- Postes en las esquinas y bandas metálicas
	for _, cx in ipairs({ -2.4, 2.4 }) do
		for _, cz in ipairs({ -2.4, 2.4 }) do
			deco({ Name = "Post", Size = Vector3.new(0.7, 4.6, 0.7), CFrame = o * CFrame.new(cx, 10, cz), Color = shade(c, 0.45), Material = Enum.Material.Wood }, m)
		end
	end
	for _, by in ipairs({ 8.3, 11.7 }) do
		deco({ Name = "Band", Size = Vector3.new(5.3, 0.45, 5.3), CFrame = o * CFrame.new(0, by, 0), Color = Color3.fromRGB(75, 75, 85), Material = Enum.Material.Metal }, m)
	end
	-- Montón de monedas encima
	deco({ Name = "Pile", Shape = Enum.PartType.Ball, Size = Vector3.one * 3.6, CFrame = o * CFrame.new(0, 11.4, 0), Color = GOLD, Material = Enum.Material.Foil }, m)
	for k = 1, 4 do
		local yaw = k * 1.6
		deco({
			Name = "Coin",
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(0.3, 1.2, 1.2),
			CFrame = o * CFrame.new(math.cos(yaw) * 1.2, 13 + (k % 2) * 0.3, math.sin(yaw) * 1.2) * CFrame.Angles(0.3 * k, yaw, 0.6),
			Color = Color3.fromRGB(255, 215, 70),
			Material = Enum.Material.Foil,
		}, m)
	end
	-- Engranaje en el lado derecho
	gear(m, o * CFrame.new(2.85, 10, 0), Color3.fromRGB(150, 150, 160), 2.5)
	-- Patas de madera con travesaño
	for _, side in ipairs({ -1, 1 }) do
		part({ Name = "Leg", Size = Vector3.new(0.8, 8, 0.8), CFrame = o * CFrame.new(side * 2, 4, -2.9), Color = shade(c, 0.35), Material = Enum.Material.Wood }, m)
	end
	deco({ Name = "Crossbar", Size = Vector3.new(4.8, 0.5, 0.5), CFrame = o * CFrame.new(0, 4, -2.9), Color = shade(c, 0.35), Material = Enum.Material.Wood }, m)
	-- Farolillo
	local lantern = deco({ Name = "Lantern", Shape = Enum.PartType.Ball, Size = Vector3.one * 0.9, CFrame = o * CFrame.new(-2.9, 11.2, 1.8), Color = Color3.fromRGB(255, 200, 110), Material = Enum.Material.Neon }, m)
	light(lantern, Color3.fromRGB(255, 190, 120), 10, 1)
	spout(m, o, tint(c, 0.3))
	return body
end

function dropperStyles.Industrial(item, m, o)
	local c = item.Color
	local mat = material(item.Mat or "Metal", Enum.Material.Metal)
	local body = part({ Name = "Body", Shape = Enum.PartType.Cylinder, Size = Vector3.new(5, 5, 5), CFrame = o * CFrame.new(0, 10.3, 0) * UPRIGHT, Color = c, Material = mat }, m)
	-- Cúpula
	deco({ Name = "Dome", Shape = Enum.PartType.Ball, Size = Vector3.one * 5, CFrame = o * CFrame.new(0, 12.6, 0), Color = tint(c, 0.15), Material = mat }, m)
	-- Aros: dos metálicos y uno de neón en el centro
	for _, ry in ipairs({ 8.1, 12.5 }) do
		deco({ Name = "Hoop", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.4, 5.3, 5.3), CFrame = o * CFrame.new(0, ry, 0) * UPRIGHT, Color = Color3.fromRGB(60, 62, 72), Material = Enum.Material.Metal }, m)
	end
	local glow = deco({ Name = "GlowHoop", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.35, 5.25, 5.25), CFrame = o * CFrame.new(0, 10.3, 0) * UPRIGHT, Color = tint(c, 0.4), Material = Enum.Material.Neon }, m)
	light(glow, c, 12, 1.4)
	-- Chimenea con humo
	local chimney = deco({ Name = "Chimney", Shape = Enum.PartType.Cylinder, Size = Vector3.new(3, 1.1, 1.1), CFrame = o * CFrame.new(1.4, 15, -1.2) * UPRIGHT, Color = Color3.fromRGB(50, 52, 60), Material = Enum.Material.Metal }, m)
	local smoke = Instance.new("Smoke")
	smoke.Color = Color3.fromRGB(200, 200, 210)
	smoke.Opacity = 0.12
	smoke.RiseVelocity = 3
	smoke.Size = 0.8
	smoke.Parent = chimney
	-- Manómetro delante
	deco({ Name = "Gauge", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.3, 1.5, 1.5), CFrame = o * CFrame.new(0, 10.8, 2.6) * CFrame.Angles(0, math.pi / 2, 0), Color = WHITE, Material = Enum.Material.SmoothPlastic }, m)
	deco({ Name = "Needle", Size = Vector3.new(0.12, 0.65, 0.1), CFrame = o * CFrame.new(0.15, 10.95, 2.8) * CFrame.Angles(0, 0, -0.6), Color = Color3.fromRGB(230, 40, 40), Material = Enum.Material.Neon }, m)
	-- Tuberías
	deco({ Name = "Pipe", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.4, 0.7, 0.7), CFrame = o * CFrame.new(3, 9.4, 0), Color = Color3.fromRGB(180, 120, 60), Material = Enum.Material.Metal }, m)
	deco({ Name = "Pipe", Shape = Enum.PartType.Cylinder, Size = Vector3.new(5.6, 0.7, 0.7), CFrame = o * CFrame.new(3.5, 6.9, 0) * UPRIGHT, Color = Color3.fromRGB(180, 120, 60), Material = Enum.Material.Metal }, m)
	-- Engranaje detrás (gira sobre el eje Z de la parcela)
	gear(m, o * CFrame.new(0, 10.3, -2.85) * CFrame.Angles(0, math.pi / 2, 0), Color3.fromRGB(160, 160, 170), -2)
	-- Columna con placa
	part({ Name = "Support", Size = Vector3.new(1.2, 7.8, 1.2), CFrame = o * CFrame.new(0, 3.9, -3.3), Color = Color3.fromRGB(60, 62, 72), Material = Enum.Material.Metal }, m)
	deco({ Name = "Plate", Size = Vector3.new(3, 0.4, 3), CFrame = o * CFrame.new(0, 0.2, -3.3), Color = Color3.fromRGB(60, 62, 72), Material = Enum.Material.DiamondPlate }, m)
	if item.Fx == "Sparkle" then
		sparkles(body, GOLD, 8)
	end
	spout(m, o, tint(c, 0.3))
	return body
end

function dropperStyles.Crystal(item, m, o)
	local c = item.Color
	local body = part({ Name = "Body", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.4, 5.4, 5.4), CFrame = o * CFrame.new(0, 8.4, 0) * UPRIGHT, Color = Color3.fromRGB(40, 42, 56), Material = Enum.Material.Metal }, m)
	deco({ Name = "Ring", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.3, 5.7, 5.7), CFrame = o * CFrame.new(0, 9.2, 0) * UPRIGHT, Color = c, Material = Enum.Material.Neon }, m)
	-- Garras doradas que sujetan el cristal
	for k = 0, 3 do
		local yaw = k * math.pi / 2 + math.pi / 4
		deco({
			Name = "Claw",
			Size = Vector3.new(0.5, 3.2, 0.5),
			CFrame = o * CFrame.new(0, 9.2, 0) * CFrame.Angles(0, yaw, 0) * CFrame.new(0, 1.4, 2) * CFrame.Angles(math.rad(-22), 0, 0),
			Color = GOLD,
			Material = Enum.Material.Foil,
		}, m)
	end
	-- Cristal flotando con núcleo brillante y anillo que orbita
	local gemCF = o * CFrame.new(0, 12.2, 0)
	local gem = deco({
		Name = "Gem",
		Size = Vector3.one * 2.7,
		CFrame = gemCF * CFrame.Angles(math.rad(45), 0, math.rad(45)),
		Color = c,
		Material = Enum.Material.Glass,
		Transparency = 0.15,
		Reflectance = 0.25,
	}, m)
	local core = deco({ Name = "Core", Shape = Enum.PartType.Ball, Size = Vector3.one * 1.5, CFrame = gemCF, Color = tint(c, 0.35), Material = Enum.Material.Neon }, m)
	local ring = deco({ Name = "Orbit", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.25, 5, 5), CFrame = gemCF * CFrame.Angles(0, 0, math.rad(70)), Color = tint(c, 0.5), Material = Enum.Material.Neon }, m)
	for _, p in ipairs({ gem, core, ring }) do
		p:SetAttribute("Spin", p == ring and -1.2 or 1.4)
		p:SetAttribute("Phase", 0)
	end
	light(core, c, 14, 2.5)
	sparkles(core, c, item.Fx == "Sparkle" and 12 or 5)
	-- Columna con línea de neón
	part({ Name = "Support", Size = Vector3.new(1, 7.7, 1), CFrame = o * CFrame.new(0, 3.85, -2.9), Color = shade(c, 0.55), Material = Enum.Material.Metal }, m)
	deco({ Name = "SupportGlow", Size = Vector3.new(0.3, 7.7, 0.3), CFrame = o * CFrame.new(0, 3.85, -2.35), Color = c, Material = Enum.Material.Neon }, m)
	spout(m, o, c)
	return body
end

function dropperStyles.Reactor(item, m, o)
	local c = item.Color
	local fx = item.Fx
	local dark = Color3.fromRGB(36, 38, 52)
	local body = part({ Name = "Body", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.2, 7.6, 7.6), CFrame = o * CFrame.new(0, 9, 0) * UPRIGHT, Color = dark, Material = Enum.Material.DiamondPlate }, m)
	deco({ Name = "BaseRing", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.3, 8, 8), CFrame = o * CFrame.new(0, 9.5, 0) * UPRIGHT, Color = c, Material = Enum.Material.Neon }, m)
	deco({ Name = "Cap", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1, 7.6, 7.6), CFrame = o * CFrame.new(0, 16.4, 0) * UPRIGHT, Color = dark, Material = Enum.Material.Metal }, m)
	deco({ Name = "CapRing", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.3, 8, 8), CFrame = o * CFrame.new(0, 15.9, 0) * UPRIGHT, Color = c, Material = Enum.Material.Neon }, m)
	-- Columnas alrededor del depósito de cristal
	for k = 0, 3 do
		local yaw = k * math.pi / 2 + math.pi / 4
		part({ Name = "Pillar", Size = Vector3.new(0.7, 6.4, 0.7), CFrame = o * CFrame.new(0, 12.7, 0) * CFrame.Angles(0, yaw, 0) * CFrame.new(0, 0, 3.3), Color = STEEL, Material = Enum.Material.Metal }, m)
	end
	local container = deco({
		Name = "Container",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(6, 5, 5),
		CFrame = o * CFrame.new(0, 12.7, 0) * UPRIGHT,
		Color = tint(c, 0.6),
		Material = Enum.Material.Glass,
		Transparency = 0.6,
	}, m)
	-- Núcleo
	local coreCF = o * CFrame.new(0, 12.7, 0)
	local core = deco({
		Name = "Core",
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * 3,
		CFrame = coreCF,
		Color = c,
		Material = material(item.CoreMat or "Neon", Enum.Material.Neon),
	}, m)
	core:SetAttribute("Spin", 1)
	core:SetAttribute("Phase", 0)
	light(core, c, 24, 3)
	-- Dos anillos que orbitan en direcciones distintas
	local r1 = deco({ Name = "Orbit", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.3, 6.6, 6.6), CFrame = coreCF * CFrame.Angles(0, 0, math.rad(65)), Color = tint(c, 0.4), Material = Enum.Material.Neon }, m)
	local r2 = deco({ Name = "Orbit", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.3, 5.8, 5.8), CFrame = coreCF * CFrame.Angles(math.rad(70), 0, math.rad(20)), Color = tint(c, 0.6), Material = Enum.Material.Neon }, m)
	r1:SetAttribute("Spin", 1.8)
	r1:SetAttribute("NoBob", true)
	r2:SetAttribute("Spin", -2.4)
	r2:SetAttribute("NoBob", true)
	-- Tubos de energía a los lados
	for _, side in ipairs({ -1, 1 }) do
		deco({ Name = "Tube", Shape = Enum.PartType.Cylinder, Size = Vector3.new(15.8, 0.6, 0.6), CFrame = o * CFrame.new(side * 4.3, 8.2, -1.2) * UPRIGHT, Color = c, Material = Enum.Material.Neon, Transparency = 0.15 }, m)
	end
	-- Antena con luz
	deco({ Name = "Antenna", Size = Vector3.new(0.3, 2, 0.3), CFrame = o * CFrame.new(0, 17.9, 0), Color = STEEL, Material = Enum.Material.Metal }, m)
	local beacon = deco({ Name = "Beacon", Shape = Enum.PartType.Ball, Size = Vector3.one * 0.9, CFrame = o * CFrame.new(0, 19, 0), Color = tint(c, 0.3), Material = Enum.Material.Neon }, m)
	sparkles(beacon, c, 3)
	-- Columna de soporte
	part({ Name = "Support", Size = Vector3.new(1.6, 8.4, 1.6), CFrame = o * CFrame.new(0, 4.2, -4.2), Color = Color3.fromRGB(60, 62, 72), Material = Enum.Material.Metal }, m)
	deco({ Name = "Plate", Size = Vector3.new(4, 0.4, 4), CFrame = o * CFrame.new(0, 0.2, -4.2), Color = dark, Material = Enum.Material.DiamondPlate }, m)

	-- Efecto propio de cada Mega Gotero
	if fx == "Fire" then
		local f = Instance.new("Fire")
		f.Color = c
		f.SecondaryColor = Color3.fromRGB(255, 220, 80)
		f.Size = 5
		f.Heat = 8
		f.Parent = core
		body.Material = Enum.Material.CrackedLava
	elseif fx == "Snow" then
		emitter(container, {
			Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(170, 230, 255)),
			Size = NumberSequence.new(0.5, 0.2),
			Lifetime = NumberRange.new(2, 3),
			Speed = NumberRange.new(1, 2),
			SpreadAngle = Vector2.new(180, 180),
			Acceleration = Vector3.new(0, -2, 0),
			Rate = 14,
		})
		body.Material = Enum.Material.Ice
		body.Color = Color3.fromRGB(190, 230, 255)
	elseif fx == "Plasma" then
		emitter(core, {
			Color = ColorSequence.new(c, Color3.fromRGB(255, 200, 255)),
			Size = NumberSequence.new(0.8, 0),
			Lifetime = NumberRange.new(0.4, 0.8),
			Speed = NumberRange.new(5, 9),
			SpreadAngle = Vector2.new(180, 180),
			Rate = 22,
		})
		container.Material = Enum.Material.ForceField
		container.Transparency = 0
	elseif fx == "Neon" then
		for _, y in ipairs({ 11.2, 14.2 }) do
			deco({ Name = "ExtraRing", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.25, 5.3, 5.3), CFrame = o * CFrame.new(0, y, 0) * UPRIGHT, Color = c, Material = Enum.Material.Neon }, m)
		end
	elseif fx == "Smoke" then
		local smoke = Instance.new("Smoke")
		smoke.Color = Color3.fromRGB(90, 70, 60)
		smoke.Opacity = 0.2
		smoke.RiseVelocity = 2
		smoke.Size = 2
		smoke.Parent = core
		local f = Instance.new("Fire")
		f.Color = Color3.fromRGB(255, 120, 30)
		f.SecondaryColor = Color3.fromRGB(255, 60, 0)
		f.Size = 3
		f.Heat = 4
		f.Parent = core
	elseif fx == "Void" then
		core.Color = Color3.fromRGB(5, 0, 15)
		local aura = deco({ Name = "Aura", Shape = Enum.PartType.Ball, Size = Vector3.one * 4.4, CFrame = coreCF, Color = Color3.fromRGB(170, 80, 255), Material = Enum.Material.ForceField }, m)
		aura:SetAttribute("Spin", -3)
		aura:SetAttribute("Phase", 0)
		emitter(aura, {
			Color = ColorSequence.new(Color3.fromRGB(190, 120, 255), Color3.fromRGB(40, 0, 80)),
			Size = NumberSequence.new(0.6, 0),
			Lifetime = NumberRange.new(0.6, 1),
			Speed = NumberRange.new(-6, -3), -- hacia dentro: se lo "traga"
			SpreadAngle = Vector2.new(180, 180),
			Rate = 20,
		})
	elseif fx == "Nova" then
		local f = Instance.new("Fire")
		f.Color = Color3.fromRGB(255, 230, 120)
		f.SecondaryColor = Color3.fromRGB(255, 120, 40)
		f.Size = 7
		f.Heat = 12
		f.Parent = core
		sparkles(core, GOLD, 14)
		core:FindFirstChildOfClass("PointLight").Range = 32
	elseif fx == "Galaxy" then
		local aura = deco({ Name = "Aura", Shape = Enum.PartType.Ball, Size = Vector3.one * 4.4, CFrame = coreCF, Color = Color3.fromRGB(90, 120, 255), Material = Enum.Material.ForceField }, m)
		aura:SetAttribute("Spin", 2)
		aura:SetAttribute("Phase", 0)
		emitter(container, {
			Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 120, 255)),
				ColorSequenceKeypoint.new(0.5, Color3.fromRGB(120, 200, 255)),
				ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 255, 255)),
			}),
			Size = NumberSequence.new(0.4, 0),
			Lifetime = NumberRange.new(1.5, 2.5),
			Speed = NumberRange.new(0.5, 1.5),
			SpreadAngle = Vector2.new(180, 180),
			Rate = 18,
		})
	end
	spout(m, o, c)
	return body
end

function builders.Dropper(plot, item, m)
	local info = LINES[item.Line]
	local o = at(plot, dropperX(item), info.Y, info.Z)
	local style = dropperStyles[item.Style or (info.Big and "Reactor" or "Industrial")] or dropperStyles.Industrial
	local body = style(item, m, o)
	m.PrimaryPart = body
end

function builders.Line(plot, item, m)
	Builders.buildConveyor(plot, item.Line, m)
end

function builders.Refiner(plot, item, m)
	local upstairs = item.Floor == 2
	local y = upstairs and F2 or 0
	local x = item.X or (13 + (item.Index - 1) * 3.5)
	local zA, zB = -33, -9
	if upstairs then
		zA, zB = -39, -13
	end
	for _, z in ipairs({ zA, zB }) do
		part({
			Name = "Pillar",
			Size = Vector3.new(1.5, 9, 1.5),
			CFrame = at(plot, x, y + 4.5, z),
			Color = Color3.fromRGB(45, 46, 56),
			Material = Enum.Material.Metal,
		}, m)
		deco({
			Name = "PillarGlow",
			Size = Vector3.new(1.7, 0.4, 1.7),
			CFrame = at(plot, x, y + 1, z),
			Color = item.Color,
			Material = Enum.Material.Neon,
		}, m)
	end
	local beam = deco({
		Name = "Beam",
		Size = Vector3.new(1.5, 1.5, zB - zA + 1.5),
		CFrame = at(plot, x, y + 9, (zA + zB) / 2),
		Color = item.Color,
		Material = Enum.Material.Neon,
	}, m)
	-- "Cortina" de luz por la que pasan las gotas
	deco({
		Name = "Scanner",
		Size = Vector3.new(0.2, 6, zB - zA - 1.5),
		CFrame = at(plot, x, y + 5.5, (zA + zB) / 2),
		Color = item.Color,
		Material = Enum.Material.Neon,
		Transparency = 0.75,
	}, m)
	light(beam, item.Color, 16, 2)
	m.PrimaryPart = beam
end

-- Segundo piso: plataforma, rampa, barandillas, teletransportes,
-- recolector de arriba y la primera cinta de arriba
function builders.Floor(plot, item, m)
	local accent = plot.Accent
	local half = Builders.PLOT_SIZE / 2
	local depth = 42
	local zMid = -half + depth / 2 -- -24
	local front = -half + depth -- -3

	local floor = part({
		Name = "Floor2",
		Size = Vector3.new(Builders.PLOT_SIZE, 1, depth),
		CFrame = at(plot, 0, F2 - 0.5, zMid),
		Color = Color3.fromRGB(72, 76, 94),
		Material = Enum.Material.Concrete,
	}, m)
	m.PrimaryPart = floor
	-- Borde de neón por delante
	deco({
		Name = "FrontTrim",
		Size = Vector3.new(Builders.PLOT_SIZE, 0.5, 0.6),
		CFrame = at(plot, 0, F2 - 0.3, front + 0.3),
		Color = accent,
		Material = Enum.Material.Neon,
	}, m)
	-- Columnas
	for _, pos in ipairs({ { -44, front - 1 }, { 0, front - 1 }, { 44, front - 1 }, { -44, -half + 1 }, { 44, -half + 1 } }) do
		part({
			Name = "Column",
			Size = Vector3.new(2, F2 - 1, 2),
			CFrame = at(plot, pos[1], (F2 - 1) / 2, pos[2]),
			Color = WHITE,
			Material = Enum.Material.SmoothPlastic,
		}, m)
	end
	-- Luces debajo del piso para iluminar la planta baja
	for _, x in ipairs({ -30, -10, 10, 30 }) do
		local panel = deco({
			Name = "CeilingLight",
			Size = Vector3.new(8, 0.2, 2),
			CFrame = at(plot, x, F2 - 1.1, -20),
			Color = Color3.fromRGB(255, 250, 235),
			Material = Enum.Material.Neon,
		}, m)
		local sl = Instance.new("SurfaceLight")
		sl.Face = Enum.NormalId.Bottom
		sl.Range = 20
		sl.Angle = 110
		sl.Brightness = 1.2
		sl.Color = Color3.fromRGB(255, 245, 225)
		sl.Parent = panel
	end

	-- Barandillas de cristal (hueco delante a la izquierda para la rampa)
	local railH = 3
	local glass = { Color = Color3.fromRGB(170, 220, 255), Material = Enum.Material.Glass, Transparency = 0.55 }
	local function rail(cx, cz, sx, sz)
		part({
			Name = "Railing",
			Size = Vector3.new(sx, railH, sz),
			CFrame = at(plot, cx, F2 + railH / 2, cz),
			Color = glass.Color,
			Material = glass.Material,
			Transparency = glass.Transparency,
		}, m)
		deco({
			Name = "RailingTop",
			Size = Vector3.new(math.max(sx, 0.4) + 0.1, 0.3, math.max(sz, 0.4) + 0.1),
			CFrame = at(plot, cx, F2 + railH + 0.15, cz),
			Color = accent,
			Material = Enum.Material.Neon,
		}, m)
	end
	local gapEnd = -36
	rail((gapEnd + half) / 2, front - 0.25, half - gapEnd, 0.5)
	rail(0, -half + 0.25, Builders.PLOT_SIZE, 0.5)
	rail(-half + 0.25, zMid, 0.5, depth)
	rail(half - 0.25, zMid, 0.5, depth)

	-- Rampa para subir (a la izquierda, sube hacia atrás)
	local rampLen = 24
	local ramp = part({
		ClassName = "WedgePart",
		Name = "Ramp",
		Size = Vector3.new(6, F2, rampLen),
		-- Girada 180º: la parte alta queda pegada al segundo piso
		CFrame = at(plot, -40, F2 / 2, front + rampLen / 2) * CFrame.Angles(0, math.pi, 0),
		Color = Color3.fromRGB(230, 230, 240),
		Material = Enum.Material.SmoothPlastic,
	}, m)
	ramp:SetAttribute("Ramp", true)
	-- Barandilla exterior de la rampa
	deco({
		ClassName = "WedgePart",
		Name = "RampGlow",
		Size = Vector3.new(0.4, F2, rampLen),
		CFrame = at(plot, -43.2, F2 / 2 + 0.6, front + rampLen / 2) * CFrame.Angles(0, math.pi, 0),
		Color = accent,
		Material = Enum.Material.Neon,
	}, m)
	-- Cartel "2º PISO"
	local sign = deco({
		Name = "FloorSign",
		Size = Vector3.new(10, 3, 0.4),
		CFrame = at(plot, -28, F2 + 5, front - 0.4),
		Color = Color3.fromRGB(28, 30, 42),
		Material = Enum.Material.SmoothPlastic,
	}, m)
	surfaceText(sign, Enum.NormalId.Back, "2º PISO ⬆", accent, nil, 3)

	-- Teletransportes (abajo <-> arriba)
	local function teleporter(name, x, y, z, target: CFrame, label: string)
		local pad = part({
			Name = name,
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(0.5, 6, 6),
			CFrame = at(plot, x, y + 0.3, z) * UPRIGHT,
			Color = Color3.fromRGB(150, 90, 255),
			Material = Enum.Material.Neon,
		}, m)
		pad:SetAttribute("Teleport", target)
		light(pad, Color3.fromRGB(170, 110, 255), 14, 2)
		local e = sparkles(pad, Color3.fromRGB(190, 140, 255), 14)
		e.Speed = NumberRange.new(4, 8)
		e.Acceleration = Vector3.new(0, 6, 0)
		billboard(pad, label, UDim2.fromOffset(200, 34), Vector3.new(0, 3, 0), Color3.fromRGB(220, 190, 255))
		return pad
	end
	teleporter("TeleportUp", -34, 0, 33, at(plot, -26, F2 + 3.5, -8), "⬆ SUBIR")
	teleporter("TeleportDown", -30, F2, -8, at(plot, -26, 3.5, 30), "⬇ BAJAR")

	-- Recolector de arriba (lo conecta TycoonService)
	local collector = buildCollector(plot, F2, -26, m)
	collector:SetAttribute("Collector", true)

	Builders.buildConveyor(plot, item.Line or 3, m)
end

---------------------------------------------------------------------------
-- Decoración
---------------------------------------------------------------------------
local decor = {}

function decor.Floor(plot, m)
	part({
		Name = "Floor",
		Size = Vector3.new(Builders.PLOT_SIZE - 2, 0.2, Builders.PLOT_SIZE - 2),
		CFrame = at(plot, 0, 0.1, 0),
		Color = Color3.fromRGB(235, 235, 245),
		Material = Enum.Material.Marble,
	}, m)
	-- Baldosas de color formando un tablero
	for ix = -3, 3 do
		for iz = -1, 3 do
			if (ix + iz) % 2 == 0 then
				deco({
					Name = "Tile",
					Size = Vector3.new(8, 0.05, 8),
					CFrame = at(plot, ix * 11, 0.22, iz * 11),
					Color = plot.Accent:Lerp(Color3.new(1, 1, 1), 0.7),
					Material = Enum.Material.Marble,
				}, m)
			end
		end
	end
end

function decor.Walls(plot, m)
	local half = Builders.PLOT_SIZE / 2
	local h = 6
	local color = plot.Accent:Lerp(Color3.fromRGB(60, 60, 80), 0.55)
	local function wall(name, size, cf)
		part({ Name = name, Size = size, CFrame = cf, Color = color, Material = Enum.Material.Brick }, m)
		deco({
			Name = name .. "Top",
			Size = Vector3.new(size.X + 0.2, 0.4, size.Z + 0.2),
			CFrame = cf * CFrame.new(0, h / 2 + 0.2, 0),
			Color = WHITE,
			Material = Enum.Material.SmoothPlastic,
		}, m)
	end
	wall("WallBack", Vector3.new(Builders.PLOT_SIZE, h, 1), at(plot, 0, h / 2, -half + 0.5))
	wall("WallLeft", Vector3.new(1, h, Builders.PLOT_SIZE), at(plot, -half + 0.5, h / 2, 0))
	wall("WallRight", Vector3.new(1, h, Builders.PLOT_SIZE), at(plot, half - 0.5, h / 2, 0))
	-- Muro delantero con hueco para entrar
	local gap = 24
	local seg = (Builders.PLOT_SIZE - gap) / 2
	for _, side in ipairs({ -1, 1 }) do
		wall("WallFront", Vector3.new(seg, h, 1), at(plot, side * (gap / 2 + seg / 2), h / 2, half - 0.5))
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
		light(bulb, bulb.Color, 25, 1.5)
	end
end

function decor.Fountain(plot, m)
	local x, z = -22, 5
	part({ Name = "Basin", Shape = Enum.PartType.Cylinder, Size = Vector3.new(2, 14, 14), CFrame = at(plot, x, 1, z) * UPRIGHT, Color = Color3.fromRGB(200, 200, 210), Material = Enum.Material.Marble }, m)
	deco({ Name = "Water", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.3, 12, 12), CFrame = at(plot, x, 2, z) * UPRIGHT, Color = Color3.fromRGB(60, 170, 255), Material = Enum.Material.Glass, Transparency = 0.3 }, m)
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
	light(spout, Color3.fromRGB(90, 190, 255), 14, 1)
end

function decor.Statue(plot, m)
	local x, z = 18, 5
	part({ Name = "Pedestal", Size = Vector3.new(6, 3, 6), CFrame = at(plot, x, 1.5, z), Color = Color3.fromRGB(40, 40, 45), Material = Enum.Material.Granite }, m)
	local gold = { Color = GOLD, Material = Enum.Material.Foil }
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
	-- Cartel enorme en lo alto de la parte de atrás (se ve desde toda la plaza)
	local z = -Builders.PLOT_SIZE / 2 - 1.5
	local board = part({
		Name = "Board",
		Size = Vector3.new(40, 10, 1),
		CFrame = at(plot, 0, 36, z) * CFrame.Angles(0, math.pi, 0),
		Color = Color3.fromRGB(20, 20, 28),
		Material = Enum.Material.SmoothPlastic,
	}, m)
	deco({
		Name = "BoardTrim",
		Size = Vector3.new(41, 11, 0.6),
		CFrame = at(plot, 0, 36, z - 0.4),
		Color = plot.Accent,
		Material = Enum.Material.Neon,
	}, m)
	for _, side in ipairs({ -1, 1 }) do
		part({ Name = "Leg", Size = Vector3.new(1.5, 31, 1.5), CFrame = at(plot, side * 15, 15.5, z), Color = Color3.fromRGB(30, 30, 35), Material = Enum.Material.Metal }, m)
	end
	-- La cara "Front" mira a -Z local de la pieza; al girarla 180º mira hacia la parcela
	surfaceText(board, Enum.NormalId.Front, (plot.Owner and plot.Owner.DisplayName or "Mi") .. " Tycoon", GOLD, nil, 10)
end

function decor.Palms(plot, m)
	for _, pos in ipairs({ { -24, 38 }, { 24, 38 }, { 40, 22 } }) do
		local base = at(plot, pos[1], 0, pos[2])
		local h = 0
		local lean = 0
		for i = 1, 5 do
			lean += 0.35
			deco({
				Name = "Trunk",
				Shape = Enum.PartType.Cylinder,
				Size = Vector3.new(2.6, 1.4 - i * 0.08, 1.4 - i * 0.08),
				CFrame = base * CFrame.new(lean, h + 1.3, 0) * UPRIGHT,
				Color = Color3.fromRGB(150, 110, 70),
				Material = Enum.Material.Wood,
			}, m)
			h += 2.5
		end
		local top = base * CFrame.new(lean, h + 0.6, 0)
		for k = 1, 7 do
			local yaw = k * (math.pi * 2 / 7)
			deco({
				Name = "Leaf",
				Size = Vector3.new(0.3, 1.6, 7),
				CFrame = top * CFrame.Angles(0, yaw, 0) * CFrame.Angles(math.rad(-25), 0, 0) * CFrame.new(0, 0, -3.2),
				Color = Color3.fromRGB(60, 175, 70),
				Material = Enum.Material.Grass,
			}, m)
		end
		for k = 1, 3 do
			deco({
				Name = "Coconut",
				Shape = Enum.PartType.Ball,
				Size = Vector3.one * 1,
				CFrame = top * CFrame.Angles(0, k * 2.1, 0) * CFrame.new(0.7, -0.6, 0),
				Color = Color3.fromRGB(110, 70, 40),
				Material = Enum.Material.SmoothPlastic,
			}, m)
		end
	end
end

function decor.Throne(plot, m)
	local x, z = 8, -9
	local base = at(plot, x, F2, z)
	local velvet = Color3.fromRGB(200, 30, 60)
	part({ Name = "Step", Size = Vector3.new(9, 1, 7), CFrame = base * CFrame.new(0, 0.5, 0), Color = velvet, Material = Enum.Material.Fabric }, m)
	part({ Name = "Seat", Size = Vector3.new(5, 2.5, 4), CFrame = base * CFrame.new(0, 2.25, 0), Color = GOLD, Material = Enum.Material.Foil }, m)
	deco({ Name = "Cushion", Size = Vector3.new(4.2, 0.6, 3.4), CFrame = base * CFrame.new(0, 3.8, 0.1), Color = velvet, Material = Enum.Material.Fabric }, m)
	part({ Name = "Back", Size = Vector3.new(5, 7, 1), CFrame = base * CFrame.new(0, 5, -2.4), Color = GOLD, Material = Enum.Material.Foil }, m)
	for _, side in ipairs({ -1, 1 }) do
		part({ Name = "Arm", Size = Vector3.new(0.8, 1.6, 4), CFrame = base * CFrame.new(side * 2.9, 4.2, 0), Color = GOLD, Material = Enum.Material.Foil }, m)
		local gem = deco({ Name = "Gem", Shape = Enum.PartType.Ball, Size = Vector3.one * 1, CFrame = base * CFrame.new(side * 2, 8.9, -2.4), Color = Color3.fromRGB(80, 200, 255), Material = Enum.Material.Neon }, m)
		light(gem, gem.Color, 8, 1)
	end
	local crown = deco({ Name = "Crown", Shape = Enum.PartType.Ball, Size = Vector3.one * 1.8, CFrame = base * CFrame.new(0, 9.3, -2.4), Color = velvet, Material = Enum.Material.Neon }, m)
	sparkles(crown, GOLD, 8)
end

function decor.Fireworks(plot, m)
	for _, pos in ipairs({ { 36, -8 }, { -14, -8 } }) do
		local base = at(plot, pos[1], F2, pos[2])
		part({ Name = "LauncherBase", Size = Vector3.new(3, 1, 3), CFrame = base * CFrame.new(0, 0.5, 0), Color = DARK, Material = Enum.Material.Metal }, m)
		local tube = part({
			Name = "Launcher",
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(3, 1.4, 1.4),
			CFrame = base * CFrame.new(0, 2.4, 0) * UPRIGHT,
			Color = Color3.fromRGB(230, 50, 70),
			Material = Enum.Material.SmoothPlastic,
		}, m)
		tube:SetAttribute("Firework", true)
	end
end

function decor.Tower(plot, m)
	local base = at(plot, -40, F2, -40)
	local h = 0
	local colors = { Color3.fromRGB(0, 255, 230), Color3.fromRGB(255, 60, 200), Color3.fromRGB(255, 220, 60) }
	for i = 1, 6 do
		local r = 5 - i * 0.5
		deco({
			Name = "Segment",
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(4, r, r),
			CFrame = base * CFrame.new(0, h + 2, 0) * UPRIGHT,
			Color = Color3.fromRGB(40, 42, 58),
			Material = Enum.Material.Glass,
			Transparency = 0.2,
		}, m)
		deco({
			Name = "Ring",
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(0.4, r + 0.4, r + 0.4),
			CFrame = base * CFrame.new(0, h + 4, 0) * UPRIGHT,
			Color = colors[(i - 1) % #colors + 1],
			Material = Enum.Material.Neon,
		}, m)
		h += 4
	end
	local orb = deco({
		Name = "Orb",
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * 4,
		CFrame = base * CFrame.new(0, h + 2.5, 0),
		Color = Color3.fromRGB(120, 255, 255),
		Material = Enum.Material.Neon,
	}, m)
	light(orb, orb.Color, 40, 2)
	sparkles(orb, Color3.fromRGB(150, 255, 255), 12)
	local _, label = billboard(orb, "$$$", UDim2.fromOffset(160, 70), Vector3.new(0, 4.5, 0), Color3.fromRGB(150, 255, 200))
	label.Parent.MaxDistance = 400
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

---------------------------------------------------------------------------
-- Botón de compra (pad en el suelo)
---------------------------------------------------------------------------
function Builders.buildButton(plot, slot: number, itemId: string, name: string, cost: number, priceText: string, tag: string?, big: boolean?)
	local size = big and 10 or 7
	local pad = part({
		Name = "Button_" .. itemId,
		Size = Vector3.new(size, 0.6, size),
		CFrame = Builders.buttonCFrame(plot, slot),
		Color = Color3.fromRGB(255, 70, 70),
		Material = Enum.Material.Neon,
	}, plot.ButtonFolder)
	pad:SetAttribute("ItemId", itemId)
	pad:SetAttribute("Cost", cost)
	-- Marco oscuro alrededor (dentro del pad: no lo recolorea el cliente)
	deco({
		Name = "Frame",
		Size = Vector3.new(size + 1.4, 0.4, size + 1.4),
		CFrame = Builders.buttonCFrame(plot, slot) * CFrame.new(0, -0.15, 0),
		Color = Color3.fromRGB(28, 30, 40),
		Material = Enum.Material.SmoothPlastic,
	}, pad)
	local glow = light(pad, Color3.fromRGB(60, 255, 120), 12, 2)
	glow.Name = "AffordLight"
	glow.Enabled = false

	local gui = Instance.new("BillboardGui")
	gui.Name = "Info"
	-- Tamaño en studs (escala): se hace pequeño de lejos y no se pisan entre sí
	gui.Size = big and UDim2.fromScale(13, 5) or UDim2.fromScale(10, 4)
	gui.StudsOffset = Vector3.new(0, 4.2, 0)
	gui.MaxDistance = 90
	gui.LightInfluence = 0
	gui.Adornee = pad
	local card = Instance.new("Frame")
	card.Name = "Card"
	card.Size = UDim2.fromScale(1, 1)
	card.BackgroundColor3 = Color3.fromRGB(20, 22, 34)
	card.BackgroundTransparency = 0.25
	card.Parent = gui
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 16)
	corner.Parent = card
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 3
	stroke.Color = plot.Accent
	stroke.Parent = card

	local function text(nameValue, y, h, value, color)
		local l = Instance.new("TextLabel")
		l.Name = nameValue
		l.Position = UDim2.new(0.05, 0, y, 0)
		l.Size = UDim2.new(0.9, 0, h, 0)
		l.BackgroundTransparency = 1
		l.Font = Enum.Font.FredokaOne
		l.TextScaled = true
		l.TextColor3 = color
		l.TextStrokeTransparency = 0
		l.Text = value
		l.Parent = card
		return l
	end
	text("Tag", 0.04, 0.22, tag or "", plot.Accent:Lerp(Color3.new(1, 1, 1), 0.35))
	text("Title", 0.26, 0.36, name, Color3.new(1, 1, 1))
	text("Price", 0.62, 0.34, priceText, Color3.fromRGB(120, 255, 140))
	gui.Parent = pad
	return pad
end

return Builders
