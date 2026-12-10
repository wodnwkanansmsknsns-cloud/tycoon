--[[
	Música de fondo: lista de canciones de Config.Music en orden aleatorio,
	con fundido suave entre canciones y botón de silencio.
	El silencio se recuerda mientras dura la partida (atributo del jugador).
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)

local player = Players.LocalPlayer

local Music = {}

local group = Instance.new("SoundGroup")
group.Name = "Music"
group.Volume = Config.Music.Volume
group.Parent = SoundService

local muted = player:GetAttribute("MusicMuted") == true
local current: Sound? = nil
local order = {}
local index = 0
local onTrackChanged = nil

local function shuffle()
	order = {}
	for i = 1, #Config.Music.Tracks do
		table.insert(order, i)
	end
	for i = #order, 2, -1 do
		local j = math.random(i)
		order[i], order[j] = order[j], order[i]
	end
	index = 0
end

local function playNext()
	if #Config.Music.Tracks == 0 then
		return
	end
	index += 1
	if index > #order then
		shuffle()
		index = 1
	end
	local track = Config.Music.Tracks[order[index]]
	local old = current
	local sound = Instance.new("Sound")
	sound.Name = track.Name
	sound.SoundId = "rbxassetid://" .. track.Id
	sound.SoundGroup = group
	sound.Volume = 0
	sound.Parent = SoundService
	current = sound
	sound.Ended:Once(function()
		if current == sound then
			playNext()
		end
	end)
	sound:Play()
	TweenService:Create(sound, TweenInfo.new(2), { Volume = 1 }):Play()
	if old then
		local fade = TweenService:Create(old, TweenInfo.new(1.5), { Volume = 0 })
		fade:Play()
		fade.Completed:Once(function()
			old:Destroy()
		end)
	end
	if onTrackChanged and not muted then
		onTrackChanged(track.Name)
	end
end

function Music.isMuted(): boolean
	return muted
end

function Music.setMuted(value: boolean)
	muted = value
	player:SetAttribute("MusicMuted", value)
	TweenService:Create(group, TweenInfo.new(0.4), { Volume = value and 0 or Config.Music.Volume }):Play()
end

function Music.toggle(): boolean
	Music.setMuted(not muted)
	return muted
end

-- Sube un poco el tono durante el Boost (se nota la emoción)
function Music.setBoosted(boosted: boolean)
	if current then
		TweenService:Create(current, TweenInfo.new(0.6), { PlaybackSpeed = boosted and 1.06 or 1 }):Play()
	end
end

function Music.start(trackChanged)
	onTrackChanged = trackChanged
	group.Volume = muted and 0 or Config.Music.Volume
	shuffle()
	playNext()
end

return Music
