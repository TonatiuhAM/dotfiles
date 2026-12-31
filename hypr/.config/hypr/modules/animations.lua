-- ==============================================
-- ANIMACIONES
-- ==============================================

hl.curve("wind", { type = "bezier", points = { { 0.05, 0.9 }, { 0.1, 1.05 } } })
hl.curve("winIn", { type = "bezier", points = { { 0.1, 1.1 }, { 0.1, 1.1 } } })
hl.curve("winOut", { type = "bezier", points = { { 0.3, -0.3 }, { 0, 1 } } })
hl.curve("liner", { type = "bezier", points = { { 1, 1 }, { 1, 1 } } })
hl.curve("snap", { type = "bezier", points = { { 0.1, 1.0 }, { 0.1, 1.0 } } })

hl.animation({ leaf = "windows", enabled = true, speed = 3, bezier = "wind", style = "slide" })
-- Las ventanas nacen de la pastilla de Azogue: ella suelta una gota que viaja hasta su lugar y
-- toma su forma (WindowDrops.qml), y aquí la ventana aparece justo cuando la gota llega. Por eso
-- "lateFade" casi no se mueve al principio. Los tiempos van juntos con los de WindowDrops.qml.
-- Para volver a lo de antes: windowsIn/windowsOut con style = "slide" (speed 3 y 2, winIn y
-- winOut), y borrar fadeIn, fadeOut y el require de modules/azogue en hyprland.lua.
hl.curve("landing", { type = "bezier", points = { { 0.3, 0.0 }, { 0.2, 1.0 } } })
hl.curve("lateFade", { type = "bezier", points = { { 0.75, 0.0 }, { 0.6, 1.0 } } })
hl.animation({ leaf = "windowsIn", enabled = true, speed = 4, bezier = "landing", style = "popin 70%" })
hl.animation({ leaf = "windowsOut", enabled = true, speed = 2, bezier = "landing", style = "popin 60%" })
hl.animation({ leaf = "windowsMove", enabled = true, speed = 3, bezier = "wind", style = "slide" })
hl.animation({ leaf = "border", enabled = true, speed = 1, bezier = "liner" })
-- desactivado: borde de color sólido, el loop solo forzaba redibujado constante
hl.animation({ leaf = "borderangle", enabled = false, speed = 30, bezier = "liner", style = "loop" })
hl.animation({ leaf = "fade", enabled = true, speed = 4, bezier = "default" })
hl.animation({ leaf = "fadeIn", enabled = true, speed = 4, bezier = "lateFade" })
hl.animation({ leaf = "fadeOut", enabled = true, speed = 1.5, bezier = "default" })
-- Un tramo corto y con desvanecido, al ritmo de la mancha de los números de Azogue
-- (Workspaces.qml). Para volver a lo de antes: bezier = "snap", style = "slidevert"
hl.curve("glide", { type = "bezier", points = { { 0.2, 0.8 }, { 0.2, 1.0 } } })
hl.animation({ leaf = "workspaces", enabled = true, speed = 3, bezier = "glide", style = "slidefadevert 20%" })
-- El especial (SUPER+M) baja desde la pastilla y vuelve a subir
hl.animation({ leaf = "specialWorkspace", enabled = true, speed = 3, bezier = "glide", style = "slidefadevert -20%" })
