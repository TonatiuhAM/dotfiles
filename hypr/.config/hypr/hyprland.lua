-- hyprland.lua

-- Construir config por partes
require("modules/autostart")
require("modules/keybinds")
require("modules/windows")
require("modules/animations")
require("modules/monitor")
require("modules/gestures")

local colors = require('themes.catppuccin-mocha')

-- CONFIGURACIÓN PRINCIPAL
hl.config({
	general = {
		gaps_in = 8,
		gaps_out = { top = 18, right = 28, bottom = 20, left = 28 },
		border_size = 2,
		col = {
			active_border = colors.teal,
			inactive_border = "rgba(00000000)",
		},
		resize_on_border = false,
		allow_tearing = false,
		layout = "master",
	},

	scrolling = {
		fullscreen_on_one_column = true,
		explicit_column_widths = "0.5, 1.0", -- 45% + 45% = 90% (deja un 10% de Peek en el borde)
		focus_fit_method = 1,
		follow_focus = true,
		direction = "right",
		wrap_focus = true,
	},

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
		rounding = 20,
		rounding_power = 2.5,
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
			passes = 4,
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

	cursor = {
		no_hardware_cursors = true,
		enable_hyprcursor = false,
	},
})
