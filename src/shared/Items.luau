--[[
	LISTA DE COSAS QUE SE COMPRAN EN EL TYCOON
	==========================================
	Los botones muestran siempre las opciones más baratas disponibles, así
	el jugador casi siempre tiene algo a punto de comprar (dopamina constante).

	Tipos (Kind):
	  Dropper : gotero que suelta gotas de dinero en una cinta.
	            Value = dinero por gota (antes de multiplicadores).
	            Line = 1 o 2 (qué cinta), Slot = 1..6 (posición en la cinta).
	  Line    : desbloquea la segunda cinta.
	  Refiner : arco sobre las cintas que da +Bonus al multiplicador del tycoon.
	  Decor   : decoración; también suma +Bonus (pequeño) al multiplicador.

	Floor   : construye el segundo piso (plataforma, escalera, teletransporte,
	          su recolector y la primera cinta de arriba, Line = 3).
	Las cintas 3 y 4 están en el segundo piso y tienen 4 huecos (Slot 1..4)
	para los "Mega Goteros", más grandes.

	Style   : aspecto del gotero: Rustic, Industrial, Crystal o Reactor.
	Mat/Fx  : material y efecto especial (Fire, Snow, Plasma, Neon, Smoke,
	          Void, Nova, Galaxy, Sparkle). Ver Builders.luau > dropperStyles.

	Requires = id de otro objeto que hay que tener antes.
	Precios ajustados con una simulación: ~10 min hasta el primer renacer,
	una compra cada 10-40 segundos.
]]

local Items = {
	-- Cinta 1
	{ Id = "d1", Style = "Rustic", Mat = "WoodPlanks", Name = "Gotero de Madera", Kind = "Dropper", Cost = 0, Line = 1, Slot = 1, Value = 2, Color = Color3.fromRGB(161, 112, 72) },
	{ Id = "d2", Style = "Rustic", Mat = "Cobblestone", Name = "Gotero de Piedra", Kind = "Dropper", Cost = 10, Line = 1, Slot = 2, Value = 6, Color = Color3.fromRGB(140, 140, 140) },
	{ Id = "dec1", Name = "Suelo Brillante", Kind = "Decor", Cost = 25, Bonus = 0.1, Decor = "Floor" },
	{ Id = "d3", Style = "Industrial", Mat = "Metal", Name = "Gotero de Cobre", Kind = "Dropper", Cost = 60, Line = 1, Slot = 3, Value = 16, Color = Color3.fromRGB(196, 110, 60) },
	{ Id = "r1", Name = "Refinería Básica", Kind = "Refiner", Cost = 150, Bonus = 0.25, Index = 1, Color = Color3.fromRGB(90, 160, 255) },
	{ Id = "d4", Style = "Industrial", Mat = "DiamondPlate", Name = "Gotero de Hierro", Kind = "Dropper", Cost = 300, Line = 1, Slot = 4, Value = 40, Color = Color3.fromRGB(110, 115, 125) },
	{ Id = "dec2", Name = "Muros", Kind = "Decor", Cost = 700, Bonus = 0.1, Decor = "Walls" },
	{ Id = "d5", Style = "Industrial", Mat = "Foil", Name = "Gotero de Plata", Kind = "Dropper", Cost = 1200, Line = 1, Slot = 5, Value = 100, Color = Color3.fromRGB(220, 225, 235) },
	{ Id = "r2", Name = "Refinería Pro", Kind = "Refiner", Cost = 2500, Bonus = 0.5, Index = 2, Color = Color3.fromRGB(120, 255, 160) },
	{ Id = "d6", Style = "Industrial", Mat = "Foil", Fx = "Sparkle", Name = "Gotero de Oro", Kind = "Dropper", Cost = 4000, Line = 1, Slot = 6, Value = 240, Color = Color3.fromRGB(255, 200, 40) },
	{ Id = "dec3", Name = "Farolas de Neón", Kind = "Decor", Cost = 6000, Bonus = 0.1, Decor = "Lamps" },

	-- Cinta 2
	{ Id = "line2", Name = "Segunda Cinta", Kind = "Line", Cost = 9000, Line = 2 },
	{ Id = "d7", Style = "Crystal", Name = "Gotero de Esmeralda", Kind = "Dropper", Cost = 14000, Line = 2, Slot = 1, Value = 600, Color = Color3.fromRGB(40, 200, 110), Requires = "line2" },
	{ Id = "r3", Name = "Refinería Láser", Kind = "Refiner", Cost = 20000, Bonus = 0.75, Index = 3, Color = Color3.fromRGB(255, 80, 80) },
	{ Id = "d8", Style = "Crystal", Name = "Gotero de Rubí", Kind = "Dropper", Cost = 45000, Line = 2, Slot = 2, Value = 1500, Color = Color3.fromRGB(220, 30, 60), Requires = "line2" },
	{ Id = "dec4", Name = "Fuente", Kind = "Decor", Cost = 70000, Bonus = 0.1, Decor = "Fountain" },
	{ Id = "d9", Style = "Crystal", Name = "Gotero de Zafiro", Kind = "Dropper", Cost = 140000, Line = 2, Slot = 3, Value = 3600, Color = Color3.fromRGB(40, 90, 230), Requires = "line2" },
	{ Id = "r4", Name = "Refinería Cuántica", Kind = "Refiner", Cost = 200000, Bonus = 1, Index = 4, Color = Color3.fromRGB(190, 90, 255) },
	{ Id = "d10", Style = "Crystal", Name = "Gotero de Diamante", Kind = "Dropper", Cost = 420000, Line = 2, Slot = 4, Value = 9000, Color = Color3.fromRGB(160, 240, 255), Requires = "line2" },
	{ Id = "dec5", Name = "Estatua Dorada", Kind = "Decor", Cost = 700000, Bonus = 0.1, Decor = "Statue" },
	{ Id = "d11", Style = "Crystal", Name = "Gotero Galáctico", Kind = "Dropper", Cost = 1300000, Line = 2, Slot = 5, Value = 22000, Color = Color3.fromRGB(120, 40, 200), Requires = "line2" },
	{ Id = "r5", Name = "Refinería Cósmica", Kind = "Refiner", Cost = 2000000, Bonus = 1.5, Index = 5, Color = Color3.fromRGB(255, 120, 220) },
	{ Id = "d12", Style = "Crystal", Fx = "Sparkle", Name = "Gotero Arcoíris", Kind = "Dropper", Cost = 4000000, Line = 2, Slot = 6, Value = 54000, Color = Color3.fromRGB(255, 255, 255), Requires = "line2" },
	{ Id = "dec6", Name = "Cartel Gigante", Kind = "Decor", Cost = 6000000, Bonus = 0.1, Decor = "Sign" },

	-- SEGUNDO PISO (Floor = 2): se sube por la escalera o el teletransporte
	{ Id = "floor2", Name = "¡Segundo Piso!", Kind = "Floor", Cost = 9000000, Line = 3 },
	{ Id = "d13", Style = "Reactor", Fx = "Fire", Name = "Mega Gotero de Lava", Kind = "Dropper", Cost = 14000000, Line = 3, Slot = 1, Value = 130000, Color = Color3.fromRGB(255, 90, 20), Requires = "floor2" },
	{ Id = "r6", Name = "Refinería de Plasma", Kind = "Refiner", Cost = 22000000, Bonus = 2, Floor = 2, X = 22, Color = Color3.fromRGB(0, 255, 230), Requires = "floor2" },
	{ Id = "d14", Style = "Reactor", Fx = "Snow", Name = "Mega Gotero de Hielo", Kind = "Dropper", Cost = 35000000, Line = 3, Slot = 2, Value = 300000, Color = Color3.fromRGB(150, 230, 255), Requires = "floor2" },
	{ Id = "dec7", Name = "Palmeras", Kind = "Decor", Cost = 50000000, Bonus = 0.1, Decor = "Palms" },
	{ Id = "d15", Style = "Reactor", Fx = "Plasma", Name = "Mega Gotero de Plasma", Kind = "Dropper", Cost = 80000000, Line = 3, Slot = 3, Value = 650000, Color = Color3.fromRGB(255, 60, 200), Requires = "floor2" },
	{ Id = "d16", Style = "Reactor", Fx = "Neon", Name = "Mega Gotero de Neón", Kind = "Dropper", Cost = 150000000, Line = 3, Slot = 4, Value = 1400000, Color = Color3.fromRGB(60, 255, 90), Requires = "floor2" },
	{ Id = "line4", Name = "Cinta del Segundo Piso", Kind = "Line", Cost = 220000000, Line = 4, Requires = "floor2" },
	{ Id = "d17", Style = "Reactor", Fx = "Smoke", CoreMat = "Basalt", Name = "Mega Gotero Meteorito", Kind = "Dropper", Cost = 350000000, Line = 4, Slot = 1, Value = 3000000, Color = Color3.fromRGB(140, 90, 60), Requires = "line4" },
	{ Id = "dec8", Name = "Trono Dorado", Kind = "Decor", Cost = 500000000, Bonus = 0.1, Decor = "Throne", Requires = "floor2" },
	{ Id = "d18", Style = "Reactor", Fx = "Void", Name = "Mega Gotero Agujero Negro", Kind = "Dropper", Cost = 800000000, Line = 4, Slot = 2, Value = 6500000, Color = Color3.fromRGB(70, 20, 120), Requires = "line4" },
	{ Id = "r7", Name = "Refinería Estelar", Kind = "Refiner", Cost = 1100000000, Bonus = 3, Floor = 2, X = 26, Color = Color3.fromRGB(255, 240, 120), Requires = "floor2" },
	{ Id = "d19", Style = "Reactor", Fx = "Nova", Name = "Mega Gotero Supernova", Kind = "Dropper", Cost = 1700000000, Line = 4, Slot = 3, Value = 14000000, Color = Color3.fromRGB(255, 200, 80), Requires = "line4" },
	{ Id = "dec9", Name = "Fuegos Artificiales", Kind = "Decor", Cost = 2500000000, Bonus = 0.1, Decor = "Fireworks", Requires = "floor2" },
	{ Id = "d20", Style = "Reactor", Fx = "Galaxy", Name = "Mega Gotero Galaxia", Kind = "Dropper", Cost = 3800000000, Line = 4, Slot = 4, Value = 30000000, Color = Color3.fromRGB(120, 140, 255), Requires = "line4" },
	{ Id = "dec10", Name = "Torre Holográfica", Kind = "Decor", Cost = 5500000000, Bonus = 0.1, Decor = "Tower", Requires = "floor2" },
}

local byId = {}
for index, item in ipairs(Items) do
	item.Order = index
	byId[item.Id] = item
end

local module = {}
module.List = Items
module.ById = byId
module.Count = #Items

return module
