-- ==============================================
-- SCROLLING LAYOUT (estilo PaperWM / niri)
-- Hyprland 0.57 · wiki: Configuring → Layouts → Scrolling Layout
-- ==============================================
-- Cada ventana = una columna en una tira horizontal infinita.
-- Se importa al FINAL de hyprland.lua para que sus valores tengan prioridad.
--
-- Los keybinds viven en modules/keybinds.lua (SUPER+Z, SUPER+CTRL+Z,
-- SUPER+C, SUPER+SHIFT+H/J/K/L). M.actions tiene el resto.

local M = {}

-- ----------------------------------------------
-- AJUSTES RÁPIDOS
-- ----------------------------------------------
M.DIM_INACTIVE = true -- false = no atenuar ventanas inactivas
M.DIM_STRENGTH = 0.15 -- 0.0 - 1.0 (cuánto se oscurecen)

-- ----------------------------------------------
-- LAYOUT
-- ----------------------------------------------
hl.config({
	general = {
		layout = "scrolling",
	},

	scrolling = {
		-- true = una ventana sola ocupa toda la pantalla (se reduce al
		-- abrir la segunda). false = siempre conserva su ancho.
		fullscreen_on_one_column = true,
		column_width = 0.5, -- ancho por defecto de columnas nuevas
		explicit_column_widths = "0.333, 0.5, 0.667, 1.0", -- ciclo de colresize +conf/-conf
		focus_fit_method = 1, -- 1 = fit (mover la tira lo mínimo), 0 = center
		follow_focus = 1, -- el foco mueve la tira; clicks/binds siempre
		follow_min_visible = 0.4,
		direction = "right", -- nuevas columnas a la derecha de la enfocada
		-- Wrap: en el borde de la tira saltar al otro extremo.
		-- Solo aplica a hl.dsp.layout("focus l/r") y ("swapcol l/r"),
		-- que usan SUPER+H/L y SUPER+SHIFT+H/L en modules/keybinds.lua.
		wrap_focus = true, -- foco: de la última columna a la primera y al revés
		wrap_swapcol = true, -- mover columna: de la última al principio y al revés
	},
})

-- ----------------------------------------------
-- ANIMACIÓN DE LA TIRA
-- ----------------------------------------------
-- El desplazamiento de la tira (y de ventanas que entran desde fuera de
-- pantalla) lo anima "windowsMove". Bezier con ~6% de overshoot, 250 ms.
-- Sobrescribe solo esa hoja de modules/animations.lua.
hl.curve("scrollSpring", { type = "bezier", points = { { 0.25, 1.0 }, { 0.35, 1.06 } } })
hl.animation({ leaf = "windowsMove", enabled = true, speed = 2.5, bezier = "scrollSpring", style = "slide" })

-- ----------------------------------------------
-- DIM DE VENTANAS INACTIVAS
-- ----------------------------------------------
local function apply_dim(on)
	hl.config({ decoration = { dim_inactive = on, dim_strength = M.DIM_STRENGTH } })
end
apply_dim(M.DIM_INACTIVE)

-- Alternar en caliente:  hyprctl eval 'require("modules/scrolling").toggle_dim()'
function M.toggle_dim()
	apply_dim(not hl.get_config("decoration.dim_inactive"))
end

-- ----------------------------------------------
-- ACCIONES (sin teclas asignadas todavía)
-- ----------------------------------------------
-- Columnas tileadas del workspace activo, ordenadas de izquierda a derecha.
local function tiled_columns()
	local ws = hl.get_active_workspace()
	if not ws then
		return {}
	end
	local cols = {}
	for _, w in ipairs(hl.get_workspace_windows(ws) or {}) do
		if w.mapped and not w.floating and not w.hidden then
			cols[#cols + 1] = w
		end
	end
	table.sort(cols, function(a, b)
		return a.at.x < b.at.x
	end)
	return cols
end

local function focus_edge(last)
	local cols = tiled_columns()
	local target = last and cols[#cols] or cols[1]
	if target then
		hl.dispatch(hl.dsp.focus({ window = "address:" .. target.address }))
	end
end

M.actions = {
	focus_left = hl.dsp.layout("focus l"),
	focus_right = hl.dsp.layout("focus r"),
	move_col_left = hl.dsp.layout("swapcol l"),
	move_col_right = hl.dsp.layout("swapcol r"),
	focus_first = function() focus_edge(false) end,
	focus_last = function() focus_edge(true) end,
	cycle_width_next = hl.dsp.layout("colresize +conf"),
	cycle_width_prev = hl.dsp.layout("colresize -conf"),
	widen = hl.dsp.layout("colresize +0.1"),
	narrow = hl.dsp.layout("colresize -0.1"),
	full_width = hl.dsp.layout("colresize 1.0"),
	center = hl.dsp.layout("center"),
	toggle_dim = M.toggle_dim,
}

return M
