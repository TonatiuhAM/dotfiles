-- ==============================================
-- WINDOW RULES & LAYER RULES
-- ==============================================

hl.window_rule({
	name = "suppress-maximize",
	match = { class = ".*" },
	suppress_event = "maximize",
})

hl.window_rule({
	name = "xwayland-drags",
	match = {
		class = "^$",
		title = "^$",
		xwayland = true,
		float = true,
		fullscreen = false,
		pin = false,
	},
	no_focus = true,
})

hl.window_rule({
	name = "emojis",
	match = { class = "org.kde.plasma.emojier" },
	float = true,
	size = { 500, 500 },
	center = true,
})

hl.window_rule({
	name = "fzf-global",
	match = { class = "fzf-global" },
	float = true,
	size = { 900, 500 },
	center = true,
})

hl.window_rule({
	name = "LocalSend",
	match = { initial_title = "LocalSend" },
	float = true,
	size = { 700, 900 },
	move = {
		2600,
		250,
	},
})

hl.window_rule({
	name = "Yazi File Explorer",
	match = { class = "^YaziFE$" },
	float = true,
	size = { 1500, 1000 },
	center = true,
})


hl.window_rule({
	name = "Luciole File Manager", -- también su selector de archivos (dev.noctalia.luciole-chooser)
	match = { class = "^dev\\.noctalia\\.luciole(-chooser)?$" },
	float = true,
	size = { 1200, 800 },
	center = true,
})

hl.window_rule({
	name = "Dolphin File Manager",
	match = { class = "org.kde.dolphin" },
	float = true,
	size = { 1200, 800 },
	center = true,
})

hl.window_rule({
	name = " WhatsApp a Workspace M",
	match = { title = "WhatsApp Web"},
	workspace = "special:M",
})

hl.window_rule({
	name = " BitChord a Workspace M",
	match = { title = "BitChord"},
	workspace = "special:M",
})
