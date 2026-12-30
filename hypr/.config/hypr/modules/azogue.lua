-- Avisa a Azogue de cada ventana que se abre o se cierra y de dónde está, para que salga de la
-- pastilla en forma de gota y vuelva a ella (WindowDrops.qml). El resto de la animación está en
-- modules/animations.lua.
local function tell(what)
	return function(win)
		if not win or not win.at or not win.size then
			return
		end
		local at, size, ws = win.at, win.size, win.workspace
		local shown = ws ~= nil and ws.visible and not win.hidden -- win.visible aún es falso al abrirse
		hl.dispatch(hl.dsp.event(string.format(
			"azogue-window,%s,%d,%d,%d,%d,%d,%d",
			what, at.x, at.y, size.x, size.y, shown and 1 or 0, (win.fullscreen or 0) > 0 and 1 or 0
		)))
	end
end

hl.on("window.open", tell("open"))
hl.on("window.close", tell("close"))
