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
			local price = info and info:FindFirstChild("Price")
			if price then
				price.TextColor3 = can and Color3.fromRGB(120, 255, 140) or Color3.fromRGB(255, 120, 120)
			end
		end
	end
end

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
