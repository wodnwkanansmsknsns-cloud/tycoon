-- Punto de entrada del servidor. Rojo convierte esta carpeta en un Script
-- llamado "Server" dentro de ServerScriptService, con los módulos dentro.

local MonetizationService = require(script.MonetizationService)
local TycoonService = require(script.TycoonService)

-- Primero la tienda (engancha sus funciones) y luego el juego
MonetizationService.start()
TycoonService.start()

print("[MegaTycoon] Servidor listo ✔")
