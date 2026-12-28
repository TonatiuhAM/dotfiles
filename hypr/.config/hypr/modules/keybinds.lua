-- ==============================================
-- KEYBINDS
-- ==============================================

local var = require("modules/vars")

-- Programas y utilidades
hl.bind("SUPER + Tab", hl.dsp.window.cycle_next({}))
hl.bind("F9", hl.dsp.exec_cmd("kill -USR2 $(pgrep handy)"))
-- F7 manda XF86AudioPrev en este teclado; con Ctrl activa handy (sola sigue siendo "anterior")
hl.bind("CTRL + XF86AudioPrev", hl.dsp.exec_cmd("handy --toggle-transcription"))
-- Eliges un área y queda copiada; ChillPill la muestra, con botones para editarla o guardarla
hl.bind("SUPER + SHIFT + S", hl.dsp.exec_cmd("$XDG_CONFIG_HOME/quickshell/chillpill/scripts/capture.sh region"))
hl.bind("SUPER + SHIFT + C", hl.dsp.exec_cmd("$XDG_CONFIG_HOME/quickshell/chillpill/scripts/capture.sh color")) -- copia un color de la pantalla
hl.bind("SUPER + period", hl.dsp.exec_cmd("$XDG_CONFIG_HOME/Scripts/emoji-picker.sh"))
hl.bind("SUPER + SHIFT + N", hl.dsp.exec_cmd("$XDG_CONFIG_HOME/Scripts/quick-note.sh"))
hl.bind("SUPER + F", hl.dsp.exec_cmd("kitty --class YaziFE -o font_size=14 yazi"))
-- hl.bind("SUPER + comma", hl.dsp.exec_cmd("$XDG_CONFIG_HOME/Scripts/config-picker.sh")) -- reemplazado por ajustes de Noctalia
hl.bind("SUPER + ALT + P", hl.dsp.exec_cmd("$XDG_CONFIG_HOME/Scripts/fzf-global.sh"))

-- Modo híbrido: cada atajo lo atiende UNA shell. Al migrar una función de Noctalia a
-- ChillPill, comenta su línea de Noctalia y descomenta la de ChillPill.

-- Dueño: ChillPill (también SUPER+SPACE, el launcher: var.menu en vars.lua)
hl.bind("SUPER + escape", hl.dsp.exec_cmd(var.chillpillIpc .. " powerMenu toggle"))
hl.bind("SUPER + V", hl.dsp.exec_cmd(var.chillpillIpc .. " cliphist toggle"))
hl.bind("SUPER + ALT + N", hl.dsp.exec_cmd(var.chillpillIpc .. " notifications toggle")) -- historial
hl.bind("SUPER + N", hl.dsp.exec_cmd(var.chillpillIpc .. " controlCenter toggle"))
hl.bind("SUPER + W", hl.dsp.exec_cmd(var.chillpillIpc .. " wallpaperSwitcher toggle"))
hl.bind("SUPER + ALT + B", hl.dsp.exec_cmd(var.chillpillIpc .. " bluetoothState toggle"))
hl.bind("SUPER + ALT + W", hl.dsp.exec_cmd(var.chillpillIpc .. " wifiState toggle"))
hl.bind("SUPER + ALT + V", hl.dsp.exec_cmd(var.chillpillIpc .. " audioOutputState toggle")) -- sonido: salida, micrófono y apps

-- Dueño: Noctalia (paneles: clipboard, control-center, launcher, session, tray-drawer, wallpaper)
local noctalia = "noctalia msg "
-- hl.bind("SUPER + N", hl.dsp.exec_cmd(noctalia .. "panel-toggle control-center"))
hl.bind("SUPER + comma", hl.dsp.exec_cmd(noctalia .. "settings-toggle"))
-- hl.bind("SUPER + W", hl.dsp.exec_cmd(noctalia .. "panel-toggle wallpaper"))
-- hl.bind("SUPER + ALT + B", hl.dsp.exec_cmd(noctalia .. "panel-toggle control-center bluetooth"))
-- hl.bind("SUPER + ALT + W", hl.dsp.exec_cmd(noctalia .. "panel-toggle control-center network"))
-- hl.bind("SUPER + V", hl.dsp.exec_cmd(noctalia .. "panel-toggle clipboard"))
-- hl.bind("SUPER + escape", hl.dsp.exec_cmd(noctalia .. "panel-toggle session"))

-- theme picker sin atajo por ahora: qs ipc -p <repo>/qml call theme toggle

-- Zoom dinámico de acuerdo al layout actual
hl.bind("SUPER + Z", function()
	local current_layout = hl.get_config("general.layout")
	if current_layout == "scrolling" then
		hl.dispatch(hl.dsp.layout("colresize +conf"))
	elseif current_layout == "dwindle" then
		hl.dispatch(hl.dsp.window.fullscreen({ mode = "maximized", action = "toggle" }))
	elseif current_layout == "master" then
		hl.dispatch(hl.dsp.window.fullscreen({ mode = "maximized", action = "toggle" }))
	end
end, { description = "Alterna ancho entre actual y máximo" })

-- Scrolling: ancho anterior del ciclo y centrar columna activa
hl.bind("SUPER + SHIFT + Z", hl.dsp.layout("colresize -conf"), { description = "Scrolling: ancho anterior" })
hl.bind("SUPER + C", hl.dsp.layout("center"), { description = "Scrolling: centrar columna" })

hl.bind("SUPER + ALT + Z", hl.dsp.window.fullscreen({ mode = "fullscreen", action = "toggle" }))

-- Básicos
hl.bind("SUPER + Return", hl.dsp.exec_cmd(var.terminal))
hl.bind("SUPER + SHIFT + Return", hl.dsp.exec_cmd(var.terminal .. " sh -c 'tmux attach || tmux'"))
hl.bind("SUPER + b", hl.dsp.exec_cmd("vivaldi"))
hl.bind("SUPER + q", hl.dsp.window.close())
hl.bind("SUPER + SHIFT + F", hl.dsp.exec_cmd(var.fileManager))
hl.bind("SUPER + SHIFT + T", hl.dsp.layout("togglesplit"))
hl.bind("SUPER + SHIFT + V", hl.dsp.window.float({ action = "toggle" }))
hl.bind("SUPER + SPACE", hl.dsp.exec_cmd(var.menu))
hl.bind("SUPER + P", hl.dsp.window.pseudo())
hl.bind("SUPER + D", hl.dsp.exec_cmd("$XDG_CONFIG_HOME/Scripts/dev-layout.sh"))
hl.bind("SUPER + SHIFT + R", hl.dsp.exec_cmd("$XDG_CONFIG_HOME/Scripts/launch.sh"))

-- Workspaces especiales
hl.bind("SUPER + SHIFT + M", hl.dsp.window.move({ workspace = "special:M" }))
hl.bind("SUPER + M", hl.dsp.workspace.toggle_special("M"))

-- Navegación entre workspaces con flechas
hl.bind("SUPER+Left", hl.dsp.focus({ workspace = "-1" }))
hl.bind("SUPER+Right", hl.dsp.focus({ workspace = "+1" }))

-- ¿Ventana tileada en layout scrolling? (devuelve la ventana activa)
local function scrolling_tiled()
	local win = hl.get_active_window()
	if hl.get_config("general.layout") == "scrolling" and win and not win.floating then
		return win
	end
end

-- Navegación de foco (h/j/k/l estilo Vim)
-- h/l en scrolling usan el foco del layout, que respeta scrolling.wrap_focus
-- (de la última columna salta a la primera y al revés).
local function smart_focus(dir)
	return function()
		if scrolling_tiled() then
			hl.dispatch(hl.dsp.layout("focus " .. dir))
		else
			hl.dispatch(hl.dsp.focus({ direction = dir }))
		end
	end
end
hl.bind("SUPER + h", smart_focus("l"), { description = "Foco izquierda (scrolling: con wrap)" })
hl.bind("SUPER + l", smart_focus("r"), { description = "Foco derecha (scrolling: con wrap)" })
hl.bind("SUPER + k", hl.dsp.focus({ direction = "u" }))
hl.bind("SUPER + j", hl.dsp.focus({ direction = "d" }))

-- Mover ventanas activas (SHIFT + h/j/k/l)
-- En scrolling (ventanas tileadas):
--   SUPER+SHIFT+H/L  intercambiar la columna con la vecina (sin apilar;
--                    respeta scrolling.wrap_swapcol)
--   SUPER+SHIFT+J    meter en el stack de la columna izquierda
--   SUPER+SHIFT+K    sacar del stack a su propia columna
-- Flotantes y otros layouts: el window.move de siempre.

-- ¿La ventana comparte columna con otra? (misma x en el workspace)
local function is_stacked(win)
	for _, w in ipairs(hl.get_workspace_windows(win.workspace) or {}) do
		if w.address ~= win.address and w.mapped and not w.floating and w.at.x == win.at.x then
			return true
		end
	end
	return false
end

local function smart_move(dir)
	return function()
		if scrolling_tiled() then
			hl.dispatch(hl.dsp.layout("swapcol " .. dir))
		else
			hl.dispatch(hl.dsp.window.move({ direction = dir }))
		end
	end
end
hl.bind("SUPER + SHIFT + h", smart_move("l"), { description = "Mover ventana/columna a la izquierda" })
hl.bind("SUPER + SHIFT + l", smart_move("r"), { description = "Mover ventana/columna a la derecha" })

hl.bind("SUPER + SHIFT + j", function()
	local win = scrolling_tiled()
	if not win then
		hl.dispatch(hl.dsp.window.move({ direction = "d" }))
	elseif not is_stacked(win) then
		hl.dispatch(hl.dsp.layout("consume_or_expel prev"))
	end
end, { description = "Scrolling: meter en stack izquierdo" })

hl.bind("SUPER + SHIFT + k", function()
	if scrolling_tiled() then
		hl.dispatch(hl.dsp.layout("promote"))
	else
		hl.dispatch(hl.dsp.window.move({ direction = "u" }))
	end
end, { description = "Scrolling: sacar del stack" })

-- Workspaces 1-10 con bucle Lua
for i = 1, 10 do
	local key = i % 10
	hl.bind("SUPER + " .. key, hl.dsp.focus({ workspace = i }))
	hl.bind("SUPER + SHIFT + " .. key, hl.dsp.window.move({ workspace = i }))
end

-- Drag y resize con mouse
hl.bind("SUPER + mouse:272", hl.dsp.window.drag(), { mouse = true })
hl.bind("SUPER + mouse:273", hl.dsp.window.resize(), { mouse = true })

-- SUBMAP: Redimensionar ventanas
hl.bind("SUPER + R", hl.dsp.submap("resize"))
hl.define_submap("resize", function()
	hl.bind("L", hl.dsp.window.resize({ x = 30, y = 0, relative = true }), { repeating = true })
	hl.bind("H", hl.dsp.window.resize({ x = -30, y = 0, relative = true }), { repeating = true })
	hl.bind("K", hl.dsp.window.resize({ x = 0, y = -30, relative = true }), { repeating = true })
	hl.bind("J", hl.dsp.window.resize({ x = 0, y = 30, relative = true }), { repeating = true })

	hl.bind("escape", hl.dsp.submap("reset"))
	hl.bind("return", hl.dsp.submap("reset"))
end)

-- Multimedia (locked = equivalente a bindel/bindl)
hl.bind(
	"XF86AudioRaiseVolume",
	hl.dsp.exec_cmd("wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 2%+"),
	{ locked = true, repeating = true }
)
hl.bind(
	"XF86AudioLowerVolume",
	hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 2%-"),
	{ locked = true, repeating = true }
)
hl.bind(
	"XF86AudioMute",
	hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"),
	{ locked = true, repeating = true }
)
hl.bind(
	"XF86AudioMicMute",
	hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"),
	{ locked = true, repeating = true }
)
hl.bind("XF86MonBrightnessUp", hl.dsp.exec_cmd("brightnessctl -e4 -n2 set 5%+"), { locked = true, repeating = true })
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("brightnessctl -e4 -n2 set 5%-"), { locked = true, repeating = true })

-- Playerctl
hl.bind("XF86AudioNext", hl.dsp.exec_cmd("playerctl next"), { locked = true })
hl.bind("XF86AudioPause", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPlay", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPrev", hl.dsp.exec_cmd("playerctl previous"), { locked = true })

-- Glass magnifier zoom
local MAX_ZOOM = 3
local MIN_ZOOM = 1
local ZOOM_TOGGLE_FACTOR = 1.5

---@param offset number
---@return nil
local function zoom(offset)
	local current = hl.get_config("cursor.zoom_factor")
	if offset ~= nil then
		current = current + offset
	elseif current ~= MIN_ZOOM then
		current = MIN_ZOOM
	else
		current = ZOOM_TOGGLE_FACTOR
	end
	current = math.max(MIN_ZOOM, math.min(MAX_ZOOM, current))
	hl.config({ cursor = { zoom_factor = current } })
end

hl.bind("SUPER + CTRL + Z", zoom)
hl.bind("SUPER + CTRL + MINUS", function()
	zoom(0.5)
end)
