# MegaTycoon 💰

Un tycoon de Roblox **rápido y muy dopamínico**: compras algo cada 10-40 segundos,
todo explota en números, monedas y confeti, y el primer renacer llega en unos 10 minutos.
Quien compra en la tienda avanza mucho más rápido (x2 dinero, auto-cobro, goteros turbo, VIP, packs y boosts).

---

## 0. La forma más fácil: abrir el archivo .rbxl (sin instalar nada)

1. Genera el archivo (o usa el que te paso ya hecho): `rojo build build.project.json -o MegaTycoon.rbxl`
2. Haz doble clic en `MegaTycoon.rbxl` (o en Studio: **File → Open from File**).
3. Pulsa **Play** (F5).

Ojo: si cambias el código en este repo, ese archivo NO se actualiza solo. Para trabajar en serio usa Rojo (abajo).

## 1. Cómo conectar este proyecto con Roblox Studio (paso a paso)

Usamos **Rojo**: un programa que sincroniza los archivos de esta carpeta con Studio en tiempo real.
Tú editas (o yo edito) el código aquí → Studio lo recibe al instante.

### Lo que necesitas instalar (una sola vez)

1. **Roblox Studio**: https://create.roblox.com
2. **Git**: https://git-scm.com/downloads
3. **Rokit** (instala Rojo por ti): https://github.com/rojo-rbx/rokit
   - Windows: descarga el instalador desde la página de *Releases* y ejecútalo.
   - Mac/Linux: sigue el comando de instalación que aparece en su README.
   - Cierra y vuelve a abrir la terminal después de instalarlo.

> Alternativa sin terminal: instala **VS Code** y la extensión **"Rojo"**. Te deja instalar Rojo y su plugin con botones.

### Descargar el juego y arrancar Rojo

Abre una terminal (en Windows: "PowerShell") y escribe:

```bash
git clone https://github.com/wodnwkanansmsknsns-cloud/tycoon.git
cd tycoon
rokit install          # instala Rojo 7.7.1 (la versión de rokit.toml)
rojo plugin install    # instala el plugin de Rojo dentro de Studio
rojo serve             # deja esta ventana ABIERTA mientras trabajas
```

Cuando haya cambios nuevos en GitHub, solo tienes que hacer `git pull` en esa carpeta
(con `rojo serve` abierto, Studio se actualiza solo).

### Conectar Studio

1. Abre Roblox Studio → **New** → plantilla **Baseplate**.
2. Pestaña **Plugins** → botón **Rojo** → **Connect** (dirección `localhost`, puerto `34872`).
3. Verás aparecer `ServerScriptService > Server`, `ReplicatedStorage > Shared` y
   `StarterPlayer > StarterPlayerScripts > Client`.
4. Pulsa **Play** (F5). En la consola (View → Output) debe salir `[MegaTycoon] Servidor listo ✔`.

### Probar con varios jugadores

Pestaña **Test** → **Clients and Servers** → elige 2 jugadores → **Start**. Cada uno recibe su parcela.

---

## 2. Ajustes del juego en Studio (una vez publicado)

- **File → Publish to Roblox** para crear la experiencia.
- **Game Settings → Security → Enable Studio Access to API Services**: activa el guardado en Studio.
  Sin esto el juego funciona igual, pero no guarda (te avisa con un mensaje).
- **Game Settings → Places → Max players = 6** (hay 6 parcelas; si cambias `Config.PlotCount`, cambia esto también).

---

## 3. Monetización: dónde poner los IDs

Todo está en **`src/shared/Config.luau`**:

| Clave | Tipo | Qué hace |
|---|---|---|
| `DoubleCash` | Game Pass | x2 dinero para siempre |
| `AutoCollect` | Game Pass | el dinero entra solo, sin pisar el botón |
| `FastDroppers` | Game Pass | los goteros sueltan el doble de rápido |
| `VIP` | Game Pass | +50% dinero, más velocidad y etiqueta VIP |
| `CashSmall/Medium/Large` | Developer Product | 5 min / 30 min / 3 h de tus ingresos al instante (escala con tu progreso) |
| `Boost` | Developer Product | x3 dinero durante 15 min (se acumula) |

1. Ve a **create.roblox.com → Creaciones → tu experiencia → Monetización**.
2. Crea los **Passes** y **Developer Products** y ponles precio.
3. Copia cada ID y pégalo en `Id = 0` de `Config.luau`.

**Mientras un ID sea 0**, en Studio el botón dice *"Probar (Studio)"* y la compra se **simula gratis**
para que veas cómo se siente. En el juego publicado sale *"Pronto"*.
Cuando pongas los IDs reales, Studio muestra la ventana de compra de prueba (no cobra Robux).

Reglas de Roblox que el código ya respeta:
- No hay cajas ni ruletas de pago con premios aleatorios. Si algún día añades una, **hay que mostrar las probabilidades antes de comprar**.
- Las gotas doradas (5%, x10) y arcoíris (0.5%, x50) son premios aleatorios **gratis** por jugar, y ningún pase cambia sus probabilidades.
- Cada compra de producto se guarda con su recibo, así nunca se entrega dos veces ni se pierde.

---

## 4. El diseño (por qué engancha)

Basado en lo que funciona en los tycoons top: el bucle *gotero → cinta → recolector → mejora*
se entiende en 30 segundos, cada compra acelera la siguiente, y el renacer da un bonus permanente.

- **Siempre hay algo a punto de comprar**: se ven los 4 botones más baratos; se ponen **verdes** cuando te llega el dinero.
- **Ritmo rápido**: primer gotero gratis, segunda compra a los ~10 s, una compra cada 10-40 s.
- **Segundo piso** (desde $9M): plataforma con rampa, teletransporte morado (⬆ SUBIR / ⬇ BAJAR),
  su propio recolector y dos cintas con 8 **Mega Goteros**, más refinerías, trono dorado,
  fuegos artificiales y una torre holográfica. 40 objetos en total.
- **Renacer**: al tenerlo todo ($10B), renaces con +50% de dinero para siempre. Primera vuelta ~15 min, luego más rápido.
- **Aviso "Siguiente"**: una barra abajo se llena con tu dinero hasta la próxima compra y late cuando ya puedes.
- **Goteros en 3D que cambian con cada mejora** (`Style` en `Items.luau`): *Rústico* (madera y piedra con farol),
  *Industrial* (metal, engranajes que giran, chispas), *Cristal* (gema flotante con aro de luz) y *Reactor*
  del 2º piso (cápsula de cristal con núcleo de fuego, nieve, plasma, vacío, galaxia...). Cada gotero late con luz
  cuando suelta una gota, y la gota también cambia: lingote de metal, cristal o bola de neón.
- **Música**: lista de canciones animadas de la tienda de Roblox (licencia libre), en orden aleatorio con fundido,
  algo más rápida durante el Boost, y botón 🎵/🔇 a la izquierda para silenciarla. Se cambian en `Config.Music`.
- **Mundo decorado**: plaza central con monedas gigantes que giran, farolas, árboles y flores;
  cada parcela tiene su color (borde de neón, arco de entrada con tu nombre, barandillas).
- **Feedback por todas partes**: números que saltan, monedas que vuelan al contador, sonido que sube de tono
  si cobras seguido, golpe de cámara, confeti, banners de *¡DESBLOQUEADO!*, piezas que suben rebotando.
- **Gotas especiales** doradas y arcoíris: picos de sorpresa gratis.
- **Regalo cada 5 minutos**: motivo para quedarse.
- **Tienda a un clic** (botón **$** o tecla **B**) y aviso *"Te faltan $X → ¡Conseguir!"* cuando no te llega.

---

## 5. Estructura del código

```
default.project.json      ← mapa de Rojo (qué carpeta va a qué sitio de Studio)
build.project.json        ← igual, pero con suelo y spawn, para crear un .rbxl listo para jugar
src/shared/               → ReplicatedStorage.Shared
  Config.luau             ← IDs de tienda, economía, sonidos (lo que más tocarás)
  Items.luau              ← lista de goteros/mejoras/decoración con sus precios
  Format.luau             ← 1500 → "1.5K"
src/server/               → ServerScriptService.Server
  init.server.luau        ← arranque
  TycoonService.luau      ← parcelas, goteros, dinero, botones, renacer, regalo
  MonetizationService.luau← game passes, developer products, recibos
  DataService.luau        ← guardado (DataStore)
  Builders.luau           ← construye las piezas con código (sin modelos)
src/client/               → StarterPlayerScripts.Client
  init.client.luau        ← conecta eventos del servidor con efectos
  Hud.luau                ← interfaz: dinero, progreso, avisos, confeti...
  Shop.luau               ← ventana de tienda
  Effects.luau            ← sonidos, botones verdes/rojos, animación al construir
  Music.luau              ← música de fondo y botón de silencio
  Ui.luau                 ← ayudas para crear interfaz
```

Para cambiar precios o añadir goteros, edita `Items.luau`. Para cambiar cuánto da cada pase, `Config.luau`.

### Probar rápido en Studio

Solo en Studio existe `ServerStorage.MegaDebug`. Con el juego en Play, en la barra de comandos
(View → Command Bar, en modo Servidor):

```lua
game.ServerStorage.MegaDebug:Invoke("cash", 1e9)  -- te da $1B de prueba
game.ServerStorage.MegaDebug:Invoke("state")      -- dinero y objetos comprados
```
