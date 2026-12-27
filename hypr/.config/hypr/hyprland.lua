-- hyprland.lua

-- Construir config por partes
require("modules/autostart")
require("modules/keybinds")
require("modules/windows")
require("modules/animations")
require("modules/monitor")
require("modules/gestures")

local colors = require('themes.catppuccin-mocha')

-- Colores de Noctalia (plantilla "hyprland" genera ./noctalia.lua con la paleta actual).
-- Si aún no existe (o Noctalia no está), se usa el teal de Catppuccin.
-- Nota: mantener 'require("noctalia")' en este archivo evita que la plantilla
-- agregue su propio apply_theme() al final (ese también pinta el borde inactivo).
local ok_noctalia, noctalia = pcall(require, "noctalia")
local active_border = (ok_noctalia and noctalia.colors.primary) or colors.teal

-- CONFIGURACIÓN PRINCIPAL
hl.config({
	general = {
		gaps_in = 8,
		gaps_out = { top = 18, right = 28, bottom = 20, left = 28 },
		border_size = 2,
		col = {
			active_border = active_border,
			inactive_border = "rgba(00000000)",
		},
		resize_on_border = false,
		allow_tearing = false,
		-- layout: lo define modules/scrolling.lua
	},

	-- scrolling: ver modules/scrolling.lua

	dwindle = {
		force_split = 2,
		preserve_split = true,
	},

	master = {
		allow_small_split = true,
		new_status = "slave",
		mfact = 0.55,
		orientation = "left",
	},

	decoration = {
		rounding = 10, -- antes 20 (muy exagerado)
		rounding_power = 4, -- 2 = curva circular; >2 = más "squircle" (lados rectos, esquina suave)
		active_opacity = 1.0,
		inactive_opacity = 1,
		shadow = {
		    enabled = true,
		    range = 25,
		    render_power = 2,
		    color = "rgba(00000099)",
		    color_inactive = "rgba(00000066)",
		    offset = "0 4",
		},
		blur = {
			enabled = true,
			size = 1,
			passes = 2, -- antes 4 (lag en terminal transparente)
		},
	},

	animations = {
		enabled = true,
	},

	misc = {
		force_default_wallpaper = -1,
		disable_hyprland_logo = false,
	},

	input = {
		kb_layout = "us",
		kb_variant = "altgr-intl",
		kb_options = "altwin:swap_lalt_lwin",
		follow_mouse = 1,
		sensitivity = -0.8,
		touchpad = {
			natural_scroll = false,
		},
	},

	-- Evita pantalla negra (modeset) al entrar/salir de fullscreen en videos:
	-- desde 0.57 Hyprland cambia a HDR / content-type "video" en fullscreen.
	render = {
		cm_auto_hdr = 0,
		send_content_type = false,
	},

	cursor = {
		no_hardware_cursors = false, -- cursor por hardware: menos repintado, permite direct scanout
		enable_hyprcursor = false,
	},
})

-- Layout scrolling (al final para que tenga prioridad)
require("modules/scrolling")
