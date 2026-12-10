-- Pequeñas ayudas para crear interfaz con código
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Ui = {}

function Ui.new(className: string, props, children)
	local obj = Instance.new(className)
	local parent = props.Parent
	for k, v in pairs(props) do
		if k ~= "Parent" then
			obj[k] = v
		end
	end
	if children then
		for _, child in ipairs(children) do
			child.Parent = obj
		end
	end
	obj.Parent = parent
	return obj
end

function Ui.corner(radius: number?)
	return Ui.new("UICorner", { CornerRadius = UDim.new(0, radius or 12) })
end

function Ui.stroke(thickness: number?, color: Color3?)
	return Ui.new("UIStroke", {
		Thickness = thickness or 3,
		Color = color or Color3.fromRGB(20, 20, 30),
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	})
end

function Ui.textStroke(thickness: number?)
	return Ui.new("UIStroke", {
		Thickness = thickness or 2.5,
		Color = Color3.fromRGB(15, 15, 25),
	})
end

function Ui.gradient(top: Color3, bottom: Color3)
	return Ui.new("UIGradient", {
		Color = ColorSequence.new(top, bottom),
		Rotation = 90,
	})
end

function Ui.label(props)
	local defaults = {
		BackgroundTransparency = 1,
		Font = Enum.Font.FredokaOne,
		TextScaled = true,
		TextColor3 = Color3.new(1, 1, 1),
	}
	for k, v in pairs(props) do
		defaults[k] = v
	end
	local label = Ui.new("TextLabel", defaults)
	Ui.textStroke().Parent = label
	return label
end

function Ui.tween(obj, time: number, props, style, direction)
	local t = TweenService:Create(
		obj,
		TweenInfo.new(time, style or Enum.EasingStyle.Quad, direction or Enum.EasingDirection.Out),
		props
	)
	t:Play()
	return t
end

-- Efecto "pop": crece rápido y vuelve a su tamaño
function Ui.pop(scale: UIScale, amount: number?)
	scale.Scale = amount or 1.25
	Ui.tween(scale, 0.35, { Scale = 1 }, Enum.EasingStyle.Back)
end

-- Escala automática para que todo se vea bien en móvil y PC
local scales = {}
local function screenScale()
	local camera = Workspace.CurrentCamera
	local y = camera and camera.ViewportSize.Y or 800
	return math.clamp(y / 820, 0.55, 1.25)
end

function Ui.autoScale(gui: GuiObject)
	local s = Ui.new("UIScale", { Name = "AutoScale", Scale = screenScale(), Parent = gui })
	table.insert(scales, s)
	return s
end

local function bindCamera(camera)
	if not camera then
		return
	end
	camera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
		local value = screenScale()
		for _, s in ipairs(scales) do
			s.Scale = value
		end
	end)
end
bindCamera(Workspace.CurrentCamera)
Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
	bindCamera(Workspace.CurrentCamera)
end)

return Ui
