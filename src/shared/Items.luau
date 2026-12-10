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

	Requires = id de otro objeto que hay que tener antes.
	Precios ajustados con una simulación: ~10 min hasta el primer renacer,
	una compra cada 10-40 segundos.
]]

local Items = {
	-- Cinta 1
	{ Id = "d1", Name = "Gotero de Madera", Kind = "Dropper", Cost = 0, Line = 1, Slot = 1, Value = 2, Color = Color3.fromRGB(161, 112, 72) },
	{ Id = "d2", Name = "Gotero de Piedra", Kind = "Dropper", Cost = 10, Line = 1, Slot = 2, Value = 6, Color = Color3.fromRGB(140, 140, 140) },
	{ Id = "dec1", Name = "Suelo Brillante", Kind = "Decor", Cost = 25, Bonus = 0.1, Decor = "Floor" },
	{ Id = "d3", Name = "Gotero de Cobre", Kind = "Dropper", Cost = 60, Line = 1, Slot = 3, Value = 16, Color = Color3.fromRGB(196, 110, 60) },
	{ Id = "r1", Name = "Refinería Básica", Kind = "Refiner", Cost = 150, Bonus = 0.25, Index = 1, Color = Color3.fromRGB(90, 160, 255) },
	{ Id = "d4", Name = "Gotero de Hierro", Kind = "Dropper", Cost = 300, Line = 1, Slot = 4, Value = 40, Color = Color3.fromRGB(110, 115, 125) },
	{ Id = "dec2", Name = "Muros", Kind = "Decor", Cost = 700, Bonus = 0.1, Decor = "Walls" },
	{ Id = "d5", Name = "Gotero de Plata", Kind = "Dropper", Cost = 1200, Line = 1, Slot = 5, Value = 100, Color = Color3.fromRGB(220, 225, 235) },
	{ Id = "r2", Name = "Refinería Pro", Kind = "Refiner", Cost = 2500, Bonus = 0.5, Index = 2, Color = Color3.fromRGB(120, 255, 160) },
	{ Id = "d6", Name = "Gotero de Oro", Kind = "Dropper", Cost = 4000, Line = 1, Slot = 6, Value = 240, Color = Color3.fromRGB(255, 200, 40) },
	{ Id = "dec3", Name = "Farolas de Neón", Kind = "Decor", Cost = 6000, Bonus = 0.1, Decor = "Lamps" },

	-- Cinta 2
	{ Id = "line2", Name = "Segunda Cinta", Kind = "Line", Cost = 9000, Line = 2 },
	{ Id = "d7", Name = "Gotero de Esmeralda", Kind = "Dropper", Cost = 14000, Line = 2, Slot = 1, Value = 600, Color = Color3.fromRGB(40, 200, 110), Requires = "line2" },
	{ Id = "r3", Name = "Refinería Láser", Kind = "Refiner", Cost = 20000, Bonus = 0.75, Index = 3, Color = Color3.fromRGB(255, 80, 80) },
	{ Id = "d8", Name = "Gotero de Rubí", Kind = "Dropper", Cost = 45000, Line = 2, Slot = 2, Value = 1500, Color = Color3.fromRGB(220, 30, 60), Requires = "line2" },
	{ Id = "dec4", Name = "Fuente", Kind = "Decor", Cost = 70000, Bonus = 0.1, Decor = "Fountain" },
	{ Id = "d9", Name = "Gotero de Zafiro", Kind = "Dropper", Cost = 140000, Line = 2, Slot = 3, Value = 3600, Color = Color3.fromRGB(40, 90, 230), Requires = "line2" },
	{ Id = "r4", Name = "Refinería Cuántica", Kind = "Refiner", Cost = 200000, Bonus = 1, Index = 4, Color = Color3.fromRGB(190, 90, 255) },
	{ Id = "d10", Name = "Gotero de Diamante", Kind = "Dropper", Cost = 420000, Line = 2, Slot = 4, Value = 9000, Color = Color3.fromRGB(160, 240, 255), Requires = "line2" },
	{ Id = "dec5", Name = "Estatua Dorada", Kind = "Decor", Cost = 700000, Bonus = 0.1, Decor = "Statue" },
	{ Id = "d11", Name = "Gotero Galáctico", Kind = "Dropper", Cost = 1300000, Line = 2, Slot = 5, Value = 22000, Color = Color3.fromRGB(120, 40, 200), Requires = "line2" },
	{ Id = "r5", Name = "Refinería Cósmica", Kind = "Refiner", Cost = 2000000, Bonus = 1.5, Index = 5, Color = Color3.fromRGB(255, 120, 220) },
	{ Id = "d12", Name = "Gotero Arcoíris", Kind = "Dropper", Cost = 4000000, Line = 2, Slot = 6, Value = 54000, Color = Color3.fromRGB(255, 255, 255), Requires = "line2" },
	{ Id = "dec6", Name = "Cartel Gigante", Kind = "Decor", Cost = 6000000, Bonus = 0.1, Decor = "Sign" },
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
