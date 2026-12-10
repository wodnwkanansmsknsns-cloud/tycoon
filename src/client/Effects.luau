--[[
	Efectos en el mundo y sonidos (solo los ve/oye el jugador local).
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)

local player = Players.LocalPlayer

local Effects = {}
Effects.onWatch = nil :: ((...any) -> ())?

---------------------------------------------------------------------------
-- Sonidos
---------------------------------------------------------------------------
local sounds = {}
for name, id in pairs(Config.Sounds) do
	local s = Instance.new("Sound")
	s.Name = name
	s.SoundId = id
	s.Volume = 0.6
	s.Parent = SoundService
	sounds[name] = s
end

function Effects.play(name: string, pitch: number?)
	local base = sounds[name]
	if not base then
		return
	end
	local s = base:Clone()
	s.PlaybackSpeed = pitch or 1
	s.Parent = SoundService
	s:Play()
	s.Ended:Once(function()
		s:Destroy()
	end)
	task.delay(5, function()
		if s.Parent then
			s:Destroy()
		end
	end)
end

---------------------------------------------------------------------------
-- Botones de compra: verde si puedes comprarlo, rojo si no
---------------------------------------------------------------------------
local AFFORD = Color3.fromRGB(40, 230, 90)
local CANT = Color3.fromRGB(230, 60, 60)

local function myButtons()
	local index = player:GetAttribute("PlotIndex")
	local tycoons = Workspace:FindFirstChild("Tycoons")
	if not index or not tycoons then
		return nil
	end
	local plot = tycoons:FindFirstChild("Plot" .. index)
	return plot and plot:FindFirstChild("Buttons")
end

function Effects.colorButtons()
	local folder = myButtons()
	if not folder then
		return
	end
	local cash = player:GetAttribute("Cash") or 0
	for _, pad in ipairs(folder:GetChildren()) do
		if pad:IsA("BasePart") then
			local cost = pad:GetAttribute("Cost") or 0
			local can = cash >= cost
			pad.Color = can and AFFORD or CANT
			local info = pad:FindFirstChild("Info")
			local price = info and info:FindFirstChild("Price", true)
			if price then
				price.TextColor3 = can and Color3.fromRGB(120, 255, 140) or Color3.fromRGB(255, 120, 120)
			end
			local glow = pad:FindFirstChild("AffordLight")
			if glow then
				glow.Enabled = can
			end
		end
	end
end

-- Devuelve el botón más barato de tu parcela: { Name, Cost } (para el aviso "Siguiente")
function Effects.nextPurchase()
	local folder = myButtons()
	if not folder then
		return nil
	end
	local best
	for _, pad in ipairs(folder:GetChildren()) do
		if pad:IsA("BasePart") then
			local cost = pad:GetAttribute("Cost") or 0
			if not best or cost < best.Cost then
				local title = pad:FindFirstChild("Title", true)
				best = { Name = title and title.Text or "?", Cost = cost }
			end
		end
	end
	return best
end

function Effects.onButtonsChanged(callback)
	local folder = myButtons()
	if folder then
		folder.ChildAdded:Connect(function()
			task.defer(callback)
		end)
		folder.ChildRemoved:Connect(function()
			task.defer(callback)
		end)
	end
end

---------------------------------------------------------------------------
-- Piezas que giran y flotan (gemas de los Mega Goteros, monedas gigantes)
-- Se mueven solo en tu pantalla, así no cuestan nada al servidor.
---------------------------------------------------------------------------
-- Atributos: Spin = gira sobre el eje vertical y flota; SpinSelf = gira sobre su
-- propio eje (engranajes); NoBob = no flota; Phase = fase fija (piezas que van juntas)
local spinning = {} -- [BasePart] = { Base, Speed, Phase, Self, Bob }

local function track(obj)
	if obj:IsA("BasePart") and (obj:GetAttribute("Spin") or obj:GetAttribute("SpinSelf")) then
		task.defer(function()
			if obj.Parent and not spinning[obj] then
				local self = obj:GetAttribute("SpinSelf")
				spinning[obj] = {
					Base = obj.CFrame,
					Speed = self or obj:GetAttribute("Spin"),
					Phase = obj:GetAttribute("Phase") or math.random() * 6,
					Self = self ~= nil,
					Bob = not self and not obj:GetAttribute("NoBob"),
				}
			end
		end)
	end
end

---------------------------------------------------------------------------
-- "Latido" del gotero cada vez que suelta una gota (solo en tu parcela)
---------------------------------------------------------------------------
local pulsing = {}
local function pulse(model)
	if not model or pulsing[model] then
		return
	end
	local core = model:FindFirstChild("Core") or model:FindFirstChild("Gem") or model:FindFirstChild("Lantern") or model:FindFirstChild("GlowHoop")
	local glow = core and core:FindFirstChildOfClass("PointLight")
	if not glow then
		return
	end
	pulsing[model] = true
	local base = glow.Brightness
	glow.Brightness = base * 2.5
	TweenService:Create(glow, TweenInfo.new(0.35, Enum.EasingStyle.Quad), { Brightness = base }):Play()
	task.delay(0.36, function()
		pulsing[model] = nil
	end)
end

local watchedDrops
local function watchDrops()
	local index = player:GetAttribute("PlotIndex")
	local tycoons = Workspace:FindFirstChild("Tycoons")
	local plot = index and tycoons and tycoons:FindFirstChild("Plot" .. index)
	local drops = plot and plot:FindFirstChild("Drops")
	if not drops or drops == watchedDrops then
		return
	end
	watchedDrops = drops
	drops.ChildAdded:Connect(function(drop)
		local from = drop:GetAttribute("From")
		if from then
			pulse(plot:FindFirstChild(from))
		end
	end)
end
player:GetAttributeChangedSignal("PlotIndex"):Connect(function()
	task.wait(0.5)
	watchDrops()
end)
task.delay(1, watchDrops)

for _, d in ipairs(Workspace:GetDescendants()) do
	track(d)
end
Workspace.DescendantAdded:Connect(track)
Workspace.DescendantRemoving:Connect(function(obj)
	spinning[obj] = nil
end)

game:GetService("RunService").RenderStepped:Connect(function()
	local t = os.clock()
	for p, info in pairs(spinning) do
		if info.Self then
			p.CFrame = info.Base * CFrame.Angles(t * info.Speed + info.Phase, 0, 0)
		else
			local bob = info.Bob and math.sin(t * 2 + info.Phase) * 0.35 or 0
			p.CFrame = CFrame.new(info.Base.Position + Vector3.new(0, bob, 0))
				* CFrame.Angles(0, t * info.Speed + info.Phase, 0)
				* info.Base.Rotation
		end
	end
end)

local watchedFolder
function Effects.watchButtons()
	local folder = myButtons()
	if not folder or folder == watchedFolder then
		return
	end
	watchedFolder = folder
	folder.ChildAdded:Connect(function()
		task.defer(Effects.colorButtons)
	end)
	Effects.colorButtons()
	if Effects.onWatch then
		Effects.onWatch()
	end
end

---------------------------------------------------------------------------
-- Animación al construir algo nuevo: las piezas suben "rebotando" y chispas
---------------------------------------------------------------------------
function Effects.buildAnimation(model: any)
	if not model or not model.Parent then
		return
	end
	local parts = {}
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") then
			table.insert(parts, d)
		end
	end
	for i, p in ipairs(parts) do
		local target = p.CFrame
		p.CFrame = target - Vector3.new(0, 10, 0)
		task.delay(i * 0.04, function()
			TweenService:Create(p, TweenInfo.new(0.5, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { CFrame = target }):Play()
		end)
	end

	-- Chispas
	local ok, pivot = pcall(function()
		return model:GetPivot()
	end)
	if ok then
		local anchor = Instance.new("Part")
		anchor.Anchored = true
		anchor.CanCollide = false
		anchor.CanQuery = false
		anchor.Transparency = 1
		anchor.Size = Vector3.new(1, 1, 1)
		anchor.CFrame = pivot
		anchor.Parent = Workspace
		local emitter = Instance.new("ParticleEmitter")
		emitter.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		emitter.Color = ColorSequence.new(Color3.fromRGB(255, 230, 90), Color3.fromRGB(255, 255, 255))
		emitter.Size = NumberSequence.new(1.2, 0)
		emitter.Speed = NumberRange.new(15, 30)
		emitter.SpreadAngle = Vector2.new(180, 180)
		emitter.Lifetime = NumberRange.new(0.6, 1)
		emitter.LightEmission = 1
		emitter.Rate = 0
		emitter.Parent = anchor
		emitter:Emit(50)
		task.delay(2, function()
			anchor:Destroy()
		end)
	end
end

---------------------------------------------------------------------------
-- "Golpe" de cámara para momentos grandes
---------------------------------------------------------------------------
function Effects.cameraPunch(strength: number?)
	local camera = Workspace.CurrentCamera
	if not camera then
		return
	end
	local base = 70
	camera.FieldOfView = base + (strength or 6)
	TweenService:Create(camera, TweenInfo.new(0.4, Enum.EasingStyle.Quad), { FieldOfView = base }):Play()
end

return Effects
