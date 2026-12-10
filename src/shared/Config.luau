--[[
	CONFIGURACIÓN DEL JUEGO
	=======================
	Aquí cambias casi todo sin tocar el resto del código.

	>>> IDs DE MONETIZACIÓN <<<
	Cuando crees tus Game Passes y Developer Products en el Creator Hub
	(create.roblox.com > tu experiencia > Monetización), pega aquí su ID.
	Mientras el ID sea 0:
	  - En Studio, si StudioSimulatePurchases = true, la compra se SIMULA gratis
	    para que puedas probar cómo se siente.
	  - En el juego publicado, el botón aparece como "Pronto".
]]

local Config = {}

---------------------------------------------------------------------------
-- GAME PASSES (compra única, ventaja permanente)
---------------------------------------------------------------------------
Config.GamePasses = {
	DoubleCash = {
		Id = 0, -- <<< pega aquí el ID del Game Pass
		Name = "x2 Dinero",
		Icon = "💰",
		Description = "Todo lo que ganas, por DOS. Para siempre.",
		Order = 1,
	},
	AutoCollect = {
		Id = 0, -- <<< pega aquí el ID del Game Pass
		Name = "Auto-Cobro",
		Icon = "🤖",
		Description = "El dinero va directo a tu cuenta. Sin pisar el botón.",
		Order = 2,
	},
	FastDroppers = {
		Id = 0, -- <<< pega aquí el ID del Game Pass
		Name = "Goteros Turbo",
		Icon = "⚡",
		Description = "Tus goteros sueltan el DOBLE de rápido.",
		Order = 3,
	},
	VIP = {
		Id = 0, -- <<< pega aquí el ID del Game Pass
		Name = "VIP",
		Icon = "👑",
		Description = "+50% dinero, corres más rápido y etiqueta VIP.",
		Order = 4,
	},
}

---------------------------------------------------------------------------
-- DEVELOPER PRODUCTS (se pueden comprar muchas veces)
-- Los packs de dinero escalan con tu progreso: dan X segundos de tus
-- ingresos actuales (con un mínimo), así siempre se sienten útiles.
---------------------------------------------------------------------------
Config.Products = {
	CashSmall = {
		Id = 0, -- <<< pega aquí el ID del Developer Product
		Name = "Pack de Dinero",
		Icon = "💵",
		Description = "5 minutos de tus ingresos al instante.",
		Kind = "Cash",
		IncomeSeconds = 5 * 60,
		Minimum = 500,
		Order = 1,
	},
	CashMedium = {
		Id = 0,
		Name = "Maletín de Dinero",
		Icon = "💼",
		Description = "30 minutos de tus ingresos al instante.",
		Kind = "Cash",
		IncomeSeconds = 30 * 60,
		Minimum = 5000,
		Order = 2,
	},
	CashLarge = {
		Id = 0,
		Name = "Cámara Acorazada",
		Icon = "🏦",
		Description = "3 HORAS de tus ingresos al instante.",
		Kind = "Cash",
		IncomeSeconds = 3 * 60 * 60,
		Minimum = 50000,
		Order = 3,
	},
	Boost = {
		Id = 0,
		Name = "Boost x3 (15 min)",
		Icon = "🚀",
		Description = "Triplica tus ganancias 15 minutos. Se acumula.",
		Kind = "Boost",
		Seconds = 15 * 60,
		Order = 4,
	},
}

-- En Studio, los artículos con Id = 0 se "compran" gratis para probar.
Config.StudioSimulatePurchases = true

---------------------------------------------------------------------------
-- ECONOMÍA
---------------------------------------------------------------------------
Config.StartingCash = 0
Config.DropInterval = 2 -- segundos entre gotas de cada gotero
Config.FastDropperFactor = 0.5 -- con Goteros Turbo el intervalo se multiplica por esto
Config.DoubleCashMultiplier = 2
Config.VIPMultiplier = 1.5
Config.VIPWalkSpeed = 24
Config.BoostMultiplier = 3

-- Gotas especiales (premio aleatorio GRATIS por jugar, no se compra con Robux)
Config.GoldenChance = 0.05 -- 5% de las gotas son doradas
Config.GoldenMultiplier = 10
Config.RainbowChance = 0.005 -- 0.5% son arcoíris
Config.RainbowMultiplier = 50

-- Renacer: reinicia el tycoon a cambio de un multiplicador permanente
Config.RebirthCost = 10000000000 -- 10B (subió al añadir el segundo piso)
Config.RebirthBonus = 0.5 -- +50% por cada renacimiento

-- Regalo gratis cada X segundos de juego
Config.GiftInterval = 5 * 60
Config.GiftIncomeSeconds = 120
Config.GiftMinimum = 100

---------------------------------------------------------------------------
-- MUNDO
---------------------------------------------------------------------------
Config.PlotCount = 6
Config.ConveyorSpeed = 14
Config.MaxDropsPerPlot = 80
Config.ButtonSlots = 4 -- cuántos botones de compra se ven a la vez

-- Color de acento de cada parcela (borde, arco de entrada, barandillas...)
Config.PlotColors = {
	Color3.fromRGB(255, 80, 160), -- rosa
	Color3.fromRGB(60, 200, 255), -- azul
	Color3.fromRGB(255, 190, 40), -- oro
	Color3.fromRGB(120, 255, 110), -- verde
	Color3.fromRGB(190, 110, 255), -- morado
	Color3.fromRGB(255, 120, 60), -- naranja
}

-- Sonidos (archivos que vienen con Roblox). Puedes cambiarlos por
-- "rbxassetid://NUMERO" de sonidos de la Creator Store.
Config.Sounds = {
	Collect = "rbxasset://sounds/electronicpingshort.wav",
	Purchase = "rbxasset://sounds/button.wav",
	Error = "rbxasset://sounds/clickfast.wav",
	Rebirth = "rbxasset://sounds/swoosh.wav",
}

-- Música de fondo: canciones alegres de la librería con licencia de Roblox
-- (APM Music, gratis para usar en juegos de Roblox). Suenan en orden aleatorio.
-- Para cambiar una, busca en la Creator Store > Audio y pega su número.
Config.Music = {
	Volume = 0.3,
	Tracks = {
		{ Id = 1842976958, Name = "Arcade Weekend" },
		{ Id = 9045832226, Name = "Happy Bounce" },
		{ Id = 1842673501, Name = "Sugar Frosting" },
		{ Id = 1847075059, Name = "Uptempo Upbeat" },
		{ Id = 9042466716, Name = "Blue Horizons" },
		{ Id = 1839802242, Name = "Bouncy Funk" },
	},
}

Config.DataStoreName = "MegaTycoon_v1"
Config.AutosaveInterval = 60

return Config
