-- Punto de entrada del cliente: conecta la interfaz con los eventos del servidor.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Format = require(ReplicatedStorage.Shared.Format)
local Hud = require(script.Hud)
local Shop = require(script.Shop)
local Effects = require(script.Effects)
local Music = require(script.Music)

local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local Fx = remotes:WaitForChild("Fx")
local Action = remotes:WaitForChild("Action")

Shop.init(function(key)
	Action:FireServer("Buy", key)
end)

Hud.init({
	openShop = Shop.toggle,
	claimGift = function()
		Action:FireServer("Gift")
	end,
	toggleMusic = Music.toggle,
	isMusicMuted = Music.isMuted,
})

-- Música: al empezar cada canción sale un aviso pequeño con su nombre
Music.start(function(name)
	Hud.toast("🎵 " .. name)
end)
player:GetAttributeChangedSignal("BoostEnds"):Connect(function()
	Music.setBoosted((player:GetAttribute("BoostEnds") or 0) > workspace:GetServerTimeNow())
end)
task.spawn(function()
	-- el boost se acaba solo: revisamos de vez en cuando
	while true do
		task.wait(5)
		Music.setBoosted((player:GetAttribute("BoostEnds") or 0) > workspace:GetServerTimeNow())
	end
end)

-- Atajo de teclado: B abre la tienda
UserInputService.InputBegan:Connect(function(input, processed)
	if not processed and input.KeyCode == Enum.KeyCode.B then
		Shop.toggle()
	end
end)

---------------------------------------------------------------------------
-- Atributos del jugador -> interfaz
---------------------------------------------------------------------------
local function updateNext()
	Hud.setNext(Effects.nextPurchase(), player:GetAttribute("Cash") or 0)
end

local function onCash()
	Hud.setCash(player:GetAttribute("Cash") or 0)
	Effects.colorButtons()
	updateNext()
end

-- Cuando cambian los botones de tu parcela, se actualiza el aviso "Siguiente"
Effects.onWatch = function()
	Effects.onButtonsChanged(updateNext)
	updateNext()
end

local function onInfo()
	Hud.setInfo()
end

player:GetAttributeChangedSignal("Cash"):Connect(onCash)
for _, name in ipairs({ "IncomePerSecond", "Multiplier", "Rebirths" }) do
	player:GetAttributeChangedSignal(name):Connect(onInfo)
end
player:GetAttributeChangedSignal("Progress"):Connect(function()
	Hud.setProgress(player:GetAttribute("Progress"))
end)
player:GetAttributeChangedSignal("PlotIndex"):Connect(function()
	task.wait(0.5)
	Effects.watchButtons()
end)

onCash()
onInfo()
Hud.setProgress(player:GetAttribute("Progress") or 0)
task.delay(1, Effects.watchButtons)

---------------------------------------------------------------------------
-- Efectos que manda el servidor
---------------------------------------------------------------------------
local combo = 0
local lastCollect = 0

local handlers = {}

function handlers.Collected(data)
	local t = os.clock()
	combo = (t - lastCollect < 4) and math.min(combo + 1, 10) or 0
	lastCollect = t
	Effects.play("Collect", 1 + combo * 0.06)
	Hud.floatingMoney("+" .. Format.money(data.Amount), nil, true)
	Hud.coinBurst(math.clamp(math.floor(data.Amount ^ 0.25), 4, 16))
	Effects.cameraPunch(3 + combo * 0.4)
end

function handlers.AutoIncome(data)
	Hud.floatingMoney("+" .. Format.money(data.Amount), nil, false, UDim2.new(0.5, 230, 0, 50))
end

function handlers.SpecialDrop(data)
	if data.Kind == "Rainbow" then
		Hud.floatingMoney("¡ARCOÍRIS! +" .. Format.money(data.Amount), Color3.fromRGB(255, 120, 255), true, UDim2.fromScale(0.5, 0.62))
		Effects.play("Purchase", 1.4)
	else
		Hud.floatingMoney("¡DORADA! +" .. Format.money(data.Amount), Hud.Colors.Gold, false, UDim2.fromScale(0.5, 0.62))
		Effects.play("Collect", 1.5)
	end
end

function handlers.Purchased(data)
	Effects.play("Purchase", 1)
	Hud.banner("¡" .. data.Name .. "!", data.Subtitle, Hud.Colors.Gold)
	Effects.buildAnimation(data.Model)
	Effects.cameraPunch(4)
end

function handlers.NotEnough(data)
	Effects.play("Error", 0.8)
	Hud.shakeCash()
	Hud.toast("Te faltan " .. Format.money(data.Missing), Hud.Colors.Red, "¡Conseguir!", function()
		if not Shop.isOpen() then
			Shop.open()
		end
	end)
end

function handlers.Rebirth(data)
	Effects.play("Rebirth", 1)
	Hud.flash()
	Hud.confetti(90)
	Hud.banner("¡RENACISTE!", "Bonus permanente: +" .. math.floor(data.Bonus * 100) .. "% de dinero", Color3.fromRGB(150, 220, 255))
	Effects.cameraPunch(12)
end

function handlers.Gift(data)
	Effects.play("Purchase", 1.2)
	Hud.banner("¡REGALO!", "+" .. Format.money(data.Amount), Color3.fromRGB(240, 150, 255))
	Hud.coinBurst(16)
	Hud.confetti(40)
end

function handlers.PassBought(data)
	Effects.play("Rebirth", 1.2)
	Hud.flash(Color3.fromRGB(255, 220, 120))
	Hud.confetti(80)
	Hud.banner("¡" .. data.Name .. "!", data.Simulated and "(compra simulada en Studio)" or "¡Gracias por tu apoyo!", Hud.Colors.Gold)
end

function handlers.ProductBought(data)
	Effects.play("Purchase", 1.1)
	Hud.banner(data.Name, data.Text .. (data.Simulated and "  (simulado en Studio)" or ""), Hud.Colors.Green)
	if data.Amount then
		Hud.coinBurst(16)
	end
	Hud.confetti(50)
end

function handlers.Teleport()
	Effects.play("Rebirth", 1.6)
	Hud.flash(Color3.fromRGB(190, 140, 255))
	Effects.cameraPunch(8)
end

function handlers.Toast(data)
	Hud.toast(data.Text)
end

Fx.OnClientEvent:Connect(function(kind, data)
	local handler = handlers[kind]
	if handler then
		handler(data or {})
	end
end)
