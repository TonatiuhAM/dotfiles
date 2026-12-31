# Plan: Azogue + Noctalia híbrido → Azogue como shell única

> Azogue se llamaba ChillPill hasta el 2026-12-27 (ver `README.md`). Este plan ya se cumplió: Noctalia no se usa.

Instrucciones para la sesión de Claude Code que hará esta migración. Léelo completo
antes de tocar nada. Escrito el 2026-12-27 al final de una sesión en la que el usuario
probó Noctalia a fondo y decidió volver a Azogue.

---

## 1. Qué quiere el usuario (la decisión ya está tomada)

- **Azogue vuelve a ser la barra.** Lo que más le gusta de Azogue es lo *slick* que
  se ve: la pastilla **se transforma (morph)** en el launcher, los menús, el mini
  dashboard, el popup de media, el OSD… "como una burbuja que se abre". Noctalia no
  puede hacer eso: su barra y sus paneles son superficies separadas (los paneles
  `attached` salen pegados a la barra, pero la barra no se transforma). Se probó una
  "fase 1" de configuración de Noctalia para imitarlo y el usuario **no notó diferencia**.
- **De Noctalia le gusta todo lo demás:** que ya trae todo resuelto (OSD, notificaciones
  que llegan muy bien, Bluetooth, Wi‑Fi, volumen, ajustes fáciles, plugins).
- **Plan:** modo **híbrido** como puente. Noctalia sigue corriendo **sin barra** y da
  los servicios; Azogue es la barra. Luego, **una por una**, las funciones de
  Noctalia se reimplementan en Azogue y se apagan en Noctalia, hasta que Noctalia ya
  no haga falta y se quite del autostart.
- **Meta final:** Azogue como *su propia shell*: código suyo, sin depender de
  actualizaciones de terceros, modificable cuando quiera (con ayuda de Claude), menos
  "opinionated". Ideal (no indispensable): que lo nuevo se pueda ajustar desde la app de
  configuración de Azogue (`config-app/`).
- **Al final, como extra:** un **script único** en sus dotfiles que arranque y reinicie
  toda su shell (Azogue + servicios + wallpaper + hypridle), como hace Noctalia con
  un solo proceso. Ver §8.

### Importante: no se puede "copiar" código de Noctalia

Noctalia v5 es un **binario nativo en C++** (`/usr/bin/noctalia`), no QML. No hay nada
que portar línea a línea. Se trata de **reimplementar las funciones** en Azogue (QML
sobre Quickshell). Casi todos los servicios que Noctalia implementa en C++ ya los da
Quickshell como módulos nativos (ver §9.3). Noctalia sirve como **referencia de
comportamiento** (qué hace, qué opciones tiene: `noctalia config export full`), no de
código.

---

## 2. Reglas de trabajo

1. **No reinicies ni mates procesos del usuario** (Azogue/`qs`, Noctalia, hypridle,
   Hyprland…). Lo dice `~/.config/quickshell/AGENTS.md` para Quickshell y aplica a todo:
   el usuario recarga y prueba él. Puedes **proponer** el comando exacto para que lo
   ejecute. Excepciones seguras que sí se usaron en la sesión anterior sin problema:
   `noctalia msg config-reload`, `hyprctl reload` (Hyprland además recarga solo al
   guardar sus `.lua`).
2. **Sistema real:** Fedora 45, Hyprland 0.57 con **config en Lua** (`hyprland.lua` +
   `modules/*.lua`, API `hl.*`), UWSM, Quickshell 0.3.2, Noctalia 5.7.0.
   `AGENTS.md` dice Arch/EndeavourOS y Quickshell 0.3.0: **está desactualizado**.
3. **Dotfiles:** todo vive en `~/dotfiles` (repo `git@github.com:TonatiuhAM/dotfiles.git`,
   rama `main`) con estructura tipo stow: `~/.config/X` es un enlace a
   `~/dotfiles/X/.config/X`. Edita siempre la ruta real dentro de `~/dotfiles`.
4. **Commits:** el usuario trabaja directo en `main`, mensajes en español con el formato
   `tema: descripción` (p. ej. `hypr: …`, `azogue: …`, `noctalia: …`). Un commit por
   paso lógico. Haz commit/push **solo cuando el usuario lo pida** o lo apruebe.
5. **Idioma:** habla con el usuario en español, tutéalo, explicaciones claras y sin jerga
   innecesaria.
6. **Verifica antes de decir que algo funciona:** `luajit -bl archivo.lua` para la
   sintaxis Lua de Hyprland, `noctalia config validate <archivo>` para TOML de
   Noctalia, `hyprctl getoption …` para confirmar valores aplicados. Lo visual solo lo
   puede confirmar el usuario: pídeselo explícitamente.
7. **Reversibilidad:** comenta lo viejo en vez de borrarlo cuando cambies de dueño una
   función (así se hizo en toda la sesión anterior: bloques "Azogue (desactivado…)").

---

## 3. Historia: qué se hizo en la sesión anterior (estado de partida)

Todo esto está en `main` (commits `6df9519`…`2154e81`, más los que hayan seguido):

**Hyprland (`~/dotfiles/hypr/.config/hypr/`)**
- `modules/autostart.lua`: lanza `noctalia`; Azogue (`var.azogueRun`) y
  `awww-daemon` están **comentados**.
- `modules/keybinds.lua`: los atajos de Azogue están comentados y apuntan a
  `noctalia msg …`:
  - `SUPER+N` control center · `SUPER+,` ajustes de Noctalia (antes `config-picker.sh`,
    comentado) · `SUPER+V` portapapeles · `SUPER+W` wallpaper · `SUPER+Esc` sesión ·
    `SUPER+ALT+B` control center pestaña bluetooth · `SUPER+ALT+W` pestaña network.
  - `SUPER+ALT+N` (antes mini dashboard de Azogue) quedó **libre**.
  - `SUPER+M` / `SUPER+SHIFT+M`: workspace especial `special:M` (no cambió).
- `modules/vars.lua`: `M.menu = "noctalia msg panel-toggle launcher"` (la línea de
  Azogue `spotlight toggle` comentada); `M.fileManager = "luciole …"`.
  `M.azogue`, `M.azogueRun`, `M.azogueIpc` siguen definidos.
- `hypridle.conf`: `lock_cmd = pidof noctalia || pidof hyprlock || hyprlock`
  (si Noctalia corre, él bloquea; si no, hyprlock). **Hay que revertirlo** (ver §5.4).
- `hyprland.lua`: el borde activo toma `require("noctalia").colors.primary` con
  `pcall` y respaldo `colors.teal`. `noctalia.lua` lo genera Noctalia (plantilla
  integrada "hyprland") y está en `.gitignore`. Rounding `10`, `rounding_power 3`.
- `modules/windows.lua`: regla flotante para Luciole y su selector de archivos.
- `Scripts/.config/Scripts/launch.sh` (`SUPER+SHIFT+R`): `hyprctl reload`,
  `pypr reload`, mata `waybar`/`qs`, **reinicia Noctalia**; el bloque que lanzaba
  Azogue está comentado.

**Noctalia**
- Config del usuario: `~/dotfiles/noctalia/.config/noctalia/` (enlazada en
  `~/.config/noctalia`):
  - `special-workspace.toml`: mete el widget del plugin local en la barra.
  - `theme-templates.toml`: `builtin_ids = ["hyprland"]` (colores del borde).
  - `plugins/special-workspaces/`: copia local del plugin
    `jamesfeeder/special-workspaces` (id `local/special-workspaces`), modificada para
    mostrar el glyph `minus` en vez de "M", círculo cuando está oculto y pastilla cuando
    está abierto. Registrada como fuente `local` (`kind = "path"`).
  - `fase1-look.toml`: **prueba fallida**, sin commit (notificaciones arriba al centro,
    paneles sin borde, OSD sin borde). Además se puso `shell.animation.speed = 1.0`
    con `noctalia msg config-set` (antes 1.5). Pregunta al usuario si se borra; lo
    lógico es borrarlo al pasar al híbrido.
- **Precedencia de config de Noctalia:** primero los `*.toml` de
  `~/.config/noctalia/`, encima `~/.local/state/noctalia/settings.toml` (lo que el
  usuario cambia en Ajustes). **El estado gana.** Si una clave ya está en el estado, un
  archivo en `~/.config/noctalia/` no la cambia: usa `noctalia msg config-set <ruta>
  <valor>` o pídele al usuario que la cambie en Ajustes.
- Plugins activos: `local/special-workspaces`, `nightwatch75/claude-cockpit` (uso de su
  suscripción de Claude; lee `~/.claude`, que es un enlace a `~/.config/claude` porque
  el usuario tiene `CLAUDE_CONFIG_DIR`), `thepunkoff/pomodoro`.
- Barra actual de Noctalia: flotante (`margin_edge 10`, sin esquinas cóncavas,
  `radius 20`). Izquierda: launcher, grupo [workspaces + special-workspaces], widget de
  Claude Cockpit. Derecha: media, tray, grupo [pomodoro, clipboard, bluetooth, network,
  volume], notifications, session. Centro: reloj.

**Sistema**
- Luciole es el file manager por defecto (MIME `inode/directory`,
  `~/.local/share/dbus-1/services/org.freedesktop.FileManager1.service`, y selector de
  archivos del portal en `xdg-desktop-portal/…/hyprland-portals.conf`:
  `FileChooser=luciole;kde`). Yazi sigue igual. No tiene que ver con esta migración;
  no lo toques.

**Azogue (`~/dotfiles/quickshell/.config/quickshell/azogue/`)**
- Se lanza con `QML_IMPORT_PATH=<dir>/build/qml qs -p <dir>` (requiere el backend
  compilado en `build/`; ver `build-backend.sh`, `CMakeLists.txt`).
- IPC: `qs ipc -p <dir> call <objetivo> <función>` (p. ej. `controlCenter toggle`,
  `spotlight toggle`, `cliphist toggle`, `wallpaperSwitcher toggle`,
  `powerMenu toggle`, `bluetoothState toggle`,
  `wifiState toggle`, `theme toggle`).
- Config en `config.jsonc` (cargada por `Config.qml` con `JsonAdapter`). Fuente:
  SFMono Nerd Font.
- El morph está en `shell.qml`: una sola caja (`box`) que anima ancho/alto
  (`Behavior on implicitWidth`, `heightAnim`, `Easing.OutExpo`, 225–650 ms).
- `Workspaces.qml` ya muestra los workspaces especiales (M con el ícono de minimizar
  `0xf05b0`) y su estado activo: con Azogue de vuelta, el plugin
  `special-workspaces` de Noctalia deja de hacer falta.
- Ya tiene (≈16 000 líneas QML + backend C++): servidor de notificaciones
  (`NotificationModule.qml`: cola, pila, DND, deduplicado, apps silenciadas),
  `NotificationStack/Popup`, Bluetooth (`BluetoothPanel.qml` + backend BlueZ con agente
  de emparejamiento), Wi‑Fi (`WifiPanel.qml` + backend **iwd**), audio
  (`AudioOutput*.qml`, Pipewire), `ControlCenterPanel`, `CcButtons`, `CcSliders`,
  `OsdBar`, `FullscreenOsd`, `Brightness`, `Cliphist`, `WallpaperSwitcher` (usa
  **awww**), `PowerMenu`, `MediaPlayer/MediaPopup`, `Weather*`,
  `SystemUsage`, `TimerAlarm`, `Spotlight` (launcher), `ThemePicker`, `config-app/`.

---

## 4. Reparto de funciones durante el híbrido (Fase 0)

Criterio: Azogue se queda con la pastilla y todo lo que es su morph (lo que el
usuario quiere ver); Noctalia se queda con los servicios donde es mejor. **Confirma esta
tabla con el usuario antes de aplicarla**; es la propuesta por defecto.

| Función | Dueño en Fase 0 | Cómo |
|---|---|---|
| Barra / pastilla, workspaces (incl. `special:M`) | **Azogue** | Noctalia `bar.default.enabled = false` |
| Launcher (`SUPER+SPACE`) | **Azogue** (`spotlight`) | es su morph estrella |
| Menú de energía (`SUPER+Esc`), mini dashboard (`SUPER+ALT+N`), media popup, reloj/calendario, clima | **Azogue** | IPC de Azogue |
| **Notificaciones** (daemon) | **Noctalia** | al usuario le encantan. **Apaga el servidor de notificaciones de Azogue** (solo un proceso puede ser `org.freedesktop.Notifications`). Revisa cómo instancia `NotificationServer` y desactívalo limpiamente (flag en `config.jsonc` si existe o agrégalo). |
| OSD volumen/brillo | **Noctalia** | desactiva el OSD de Azogue (`OsdBar`/`FullscreenOsd`) para no duplicar |
| Control center: Bluetooth, Wi‑Fi, volumen (`SUPER+N`, `SUPER+ALT+B`, `SUPER+ALT+W`) | **Noctalia** | sin barra sus paneles no pueden ir `attached`: pon `*_placement = "floating"` y revisa con el usuario cómo se ven. Los botones de Azogue que abran BT/Wi‑Fi pueden llamar a `noctalia msg panel-toggle control-center bluetooth|network`. |
| Portapapeles (`SUPER+V`) | Noctalia (o Azogue `cliphist`) | **pregunta**; Azogue ya lo tiene y morphea |
| Wallpaper (`SUPER+W`) y colores desde el wallpaper | **Noctalia** | `awww-daemon` sigue apagado; el `WallpaperSwitcher` de Azogue (awww) **no** se usa aún |
| Lock screen | **hyprlock + hypridle** | ver §5.4 |
| Bandeja del sistema (tray) | Azogue | |
| Claude Cockpit, Pomodoro | Noctalia (paneles) | sin barra, sus widgets desaparecen. Temporalmente se pueden abrir sus paneles con `noctalia msg panel-toggle nightwatch75/claude-cockpit:panel` (y el equivalente de pomodoro); mapear a un atajo o botón de Azogue. Portarlos va en la lista de §6. |
| Ajustes (`SUPER+,`) | Noctalia | hasta que `config-app` de Azogue cubra lo necesario |

---

### Decisiones del usuario (2026-12-27): mandan sobre la tabla de arriba

- **OSD → Azogue**, sin morph de la pastilla: una segunda pastilla sale de la original
  hacia abajo como una gota líquida y al terminar regresa a ella (`OsdDrop.qml` + `share/shaders/liquid.frag`). En Noctalia solo se apagan `volume`, `volume_output`, `brightness` y `media` (`osd.kinds`);
  `privacy` avisa del micrófono en uso (Handy).
  Queda pendiente del punto 4 de §6: mic, teclado, bluetooth y caffeine.
- **Micrófono en uso → Azogue** (hecho): gota a la izquierda de la pastilla (`MicDrop.qml` +
  `MicUsage.qml`, opción `micIndicator`). En Noctalia se ignora con
  `shell.privacy.mic_filter_regex = ".*"` (y `cam_filter_regex`).
- **Portapapeles → Azogue** (`cliphist`). El punto 6 de §6 ya no aplica.
- **Claude Cockpit y Pomodoro: fuera.** Desactivados en Noctalia; no hay que portarlos
  (punto 8 de §6).
- `fase1-look.toml` y `special-workspace.toml` borrados; `hibrido.toml` los reemplaza.
- Notificaciones: `notificationServer` en `config.jsonc` (false = las muestra Noctalia).
- Polkit: lo da `hyprpolkitagent.service`, no Noctalia (punto 7 de §6).

- **Diseño: la pastilla es una sola masa líquida.** Todo sale de ella y vuelve a ella viéndose
  el ajuste; nada aparece ni desaparece de golpe. Piezas: `PillBody.qml` + `mass.frag` (la
  pastilla se derrite en panel; tiempos `meltTime`/`absorbTime` en `shell.qml`),
  `PanelHeader.qml` (workspaces y hora viajan de la barra a la cabecera de cada panel),
  `OsdDrop.qml` y `MicDrop.qml` + `liquid.frag` (gotas). Los `.frag` se recompilan con `qsb`
  (comando en su cabecera).

### Estado (2026-12-27, mediodía)

- Fase 0, gota del micrófono, cabecera, primer morph (barra y panel fundidos) y ajustes de
  `hibrido.toml` y `kitty.conf`: con commit y push. `7cb1efb` es la versión a la que volver si
  no convencen las gotas separadas.
- **Paneles como gotas separadas:** aprobado, con commit (`ef54edd`, sin push). La barra se
  queda arriba y solo cambia de ancho; el panel cae de ella y queda debajo (`panelGap`).
- **Música (`MediaDrop.qml`), aprobado:** sustituye al popup de abajo
  (`MediaPopup.qml`, borrado). Gota fija a la derecha mientras suena algo; barra y gota quedan
  centradas juntas (`extent`); 5 s tras pausar se absorbe (`mediaPopupDuration`). En videos
  sin anterior/siguiente los botones mueven 10 s.
- **Iconos y OSD de Wi-Fi, aprobados:** iconos de Tabler (`share/fonts`, `Theme.iconFontFamily`),
  barra sin fecha ni «Eth», y aviso de Wi-Fi como gota que sale del icono de red (§6.4).
- **Notificaciones, parte 1, aprobada:** las recibe Azogue
  (`notificationServer: true`; Noctalia con `enable_daemon = false`). Gotas apiladas bajo la
  barra (`NotificationDrops.qml`, `NotificationDrop.qml`), línea de tiempo que se detiene con el
  cursor, texto completo y botones al pasar por encima. El clic avisa a la app y trae su ventana
  al frente (`NotificationOpener.qml`: Claude Code en kitty, WhatsApp Web, webs, apps).
- **Notificaciones, parte 2, hecho:** historial (`SUPER+ALT+N`,
  `NotificationHistoryPanel.qml`) con pestañas por día, tarjetas por app, silenciar app, borrar
  y no molestar (`DndIndicator.qml` en la barra). Se guarda en
  `~/.local/state/azogue/notifications.json`, máximo 300 (`NotificationHistory.qml`).
- **Barra, hecho:** solo workspaces en uso, texto más grande, hora siempre al
  centro, red y volumen juntos; clic abre su panel y clic derecho apaga o silencia.
- **Colores del wallpaper (§6.2, opción a), hecho:** Noctalia escribe la paleta en
  `~/.local/state/azogue/wallpaper-colors.json` (plantilla `noctalia/templates/azogue.json`)
  y `WallpaperPalette.js` arma el tema `wallpaper`. Al quitar Noctalia, otra herramienta debe
  escribir ese mismo archivo. Falta la app de ajustes (`config-app/Theme.qml`, colores fijos).
- **Menú (centro de control), hecho:** `SUPER+N` o clic en la barra. Wi-Fi,
  Bluetooth, salida, temporizador, avisos, luz cálida (`NightLight.qml`, hyprsunset), energía,
  volumen y bandeja. Arriba usuario, tiempo encendida, botón de apagado (abre `PowerMenu`), fecha
  (calendario) y clima (pronóstico); en medio CPU, RAM y baterías de mouse y teclado (`CcInfo.qml`).
  Sustituye al `MiniDashboard` del clic derecho, ya eliminado. Es el menú general y crece por
  bloques. Sin música ni notificaciones: cada una tiene lo suyo. La bandeja se queda
  aquí mientras el usuario decide si la quiere en la barra. Caffeine descartado.
- **Reproductor, hecho:** cae centrado bajo la pastilla de música al tocar el título
  (`MediaPanel.qml`, reutiliza `MediaPlayer.qml`).
- **Fondos y colores (puntos 2 y 3 de §6), hecho:** `SUPER+W` abre el carrusel
  de una sola fila (`WallpaperSwitcher.qml`). `scripts/wallpaper.sh` pone el fondo (awww), genera
  la paleta (matugen `scheme-content`, misma receta que Noctalia; plantillas en el paquete `matugen/` de los dotfiles, transición en `awww/`)
  y lo restaura al iniciar (`autostart.lua`, `launch.sh`). Último fondo en
  `~/.local/state/azogue/last_wallpaper`. Bordes: `~/.config/hypr/wallpaper_colors.lua`.
  En Noctalia: `wallpaper.enabled = false` y sin plantillas; sus paneles que quedan ya no
  cambian de color.
- **Wi-Fi y Bluetooth, de Azogue:** `SUPER+ALT+W` y `SUPER+ALT+B` abren `WifiPanel` y
  `BluetoothPanel` (los de Noctalia ya no tienen atajo). En español, con olvidar red (dos clics
  derechos). Azogue pide ser el agente de emparejamiento predeterminado de BlueZ y abre el panel
  cuando otro dispositivo quiere emparejarse.
- **Sonido, hecho:** clic en el volumen de la barra, botón Salida del menú o `SUPER+ALT+V`.
  `AudioOutputPanel.qml`: salida, micrófono y volumen por app (`AudioStreams.qml`, `LevelSlider.qml`).
- **Calendario y clima, hechos:** columna derecha de `SUPER+N` (`CalendarBox.qml` cuadrado,
  `WeatherBox.qml` debajo). Ya no hay ventanas sueltas.
- **Decidido por el usuario:** el menú de apagado se queda como está, con números del 1 al 5 como en Noctalia (actúan sin confirmar); sin redes Wi-Fi ocultas; los
  ajustes (punto 9 de §6), para después.
- **Avisos en pantalla (punto 4 de §6), hecho:** `Notices.qml` (Bluetooth, nivel y silencio del
  micrófono, luz cálida, energía, no molestar) en la gota de `OsdDrop.qml`; pantalla compartida
  junto al micrófono en `MicDrop.qml`. En Noctalia `osd.enabled = false`. Sin aviso de Bloq Mayús
  (keyd la reasigna, nunca se activa).
- **Cámara en uso, hecho:** misma gota, detrás del micrófono (`CameraUsage.qml`,
  `scripts/camera-watch.sh`: vigila `/dev/video*`). Probado sin cámara real, solo simulado.
- **Capturas, hecho:** `SUPER+SHIFT+S` elige un área y la copia, como siempre
  (`scripts/capture.sh`, funciona aunque Azogue no esté). Azogue la muestra en una gota
  con vista previa, Editar y Guardar (`Captures.qml`, `announce()` en `NotificationModule.qml`).
  Editor (`ScreenshotEditor.qml`) con las herramientas y teclas del de Noctalia; guarda en
  `~/Pictures/Capturas`. Solo se conservan las últimas 5 capturas, en memoria.
- **Temporizador en la barra, hecho:** gota a la derecha con el tiempo que falta, pausa y
  cancelar (`TimerDrop.qml`); con música, sale de la de música. Las dos se mueven con `SideDrop.qml`.
- **El temporizador sobrevive a reinicios:** guarda la hora a la que termina en
  `~/.local/state/azogue/countdown.json` (`CountdownModule.qml`).
- **Las ventanas nacen de la pastilla, hecho:** Hyprland avisa de cada una
  (`hypr/modules/azogue.lua`), Azogue suelta la gota (`WindowDrops.qml`) y la ventana aparece
  cuando llega (`hypr/modules/animations.lua`). Los tiempos de los dos van juntos.
- **Cambio de escritorio, hecho:** la marca del número fluye de uno a otro (`Workspaces.qml`),
  la pastilla da un tirón (`wsTug` en `shell.qml`) y el escritorio recorre un tramo corto con
  desvanecido (`hypr/modules/animations.lua`). El especial (SUPER+M) hace lo mismo y baja de la barra.
- **Velocidad (2026-12-27):** gotas y paneles tardan alrededor de un 40 % menos. Control general:
  `animationSpeed` en `config.jsonc` (1 = normal, 1.5 = más rápido). En reposo Azogue no usa
  CPU; la línea de tiempo de los avisos ya no obliga a redibujar sin parar (la mitad de CPU).
  `QSG_RENDER_LOOP=threaded` en `shell.qml`: 120 cuadros por segundo en vez de 60 con NVIDIA;
  si algún día la shell se congela al animar, es lo primero que hay que quitar.
- **Selector de color, hecho:** `SUPER+SHIFT+C` o botón Color del menú (hyprpicker).
- **Descartado por el usuario:** mantener pantalla encendida (quizá después), luz cálida con
  horario, selector de ventanas, dock y widgets de escritorio.
- **Script único (§8), hecho pero sin conectar:** `Scripts/azogue.sh start | stop | restart |
  status | install`. Falta que el usuario decida si sustituye a `launch.sh` y al autostart.
- **Noctalia, fuera (2026-12-27):** cerrada, quitada del inicio y de los atajos, y desinstalada.
  `SUPER+,` abre los ajustes propios (`config-app`). Su configuración sigue en `noctalia/` y su
  estado en `~/.local/state/noctalia`, por si hiciera falta volver.
- **Por verificar con el usuario:** cambiar de un panel a otro, abrir y cerrar rápido, y
  `loginctl lock-session` con solo hyprlock.
---

## 5. Fase 0: armar el híbrido (pasos)

Haz cada paso, verifica y pide al usuario que pruebe antes de seguir.

### 5.1 Noctalia sin barra (y limpiar la prueba de la fase 1)
- Crea `~/dotfiles/noctalia/.config/noctalia/hibrido.toml` con
  `[bar.default] enabled = false` y los `*_placement = "floating"` que hagan falta
  (comprueba en `~/.local/state/noctalia/settings.toml` que el estado no tenga ya esas
  claves; si las tiene, `noctalia msg config-set`).
- Borra `fase1-look.toml` si el usuario está de acuerdo, y `special-workspace.toml`
  pierde sentido sin barra (la carpeta `plugins/special-workspaces` se puede quedar o
  quitarse; desactiva el plugin con `noctalia msg plugins disable local/special-workspaces`).
- `noctalia msg config-reload`.

### 5.2 Azogue de vuelta como barra
- `modules/autostart.lua`: descomenta `hl.exec_cmd(var.azogueRun)` y **mantén**
  `noctalia`. `awww-daemon` sigue comentado.
- Apaga en Azogue lo que en la tabla es de Noctalia (servidor de notificaciones, OSD).
  Hazlo con opciones en `config.jsonc` (+ `Config.qml`) para poder reactivarlo luego
  desde config, no borrando código.

### 5.3 Atajos (`modules/keybinds.lua`, `modules/vars.lua`)
- Reasigna según la tabla: `M.menu` vuelve a `spotlight toggle` de Azogue;
  `SUPER+Esc`, `SUPER+ALT+N` a Azogue; `SUPER+N`, `SUPER+ALT+B/W`, `SUPER+W`,
  `SUPER+,` se quedan en Noctalia; `SUPER+V` según lo que elija el usuario.
- Deja comentarios claros de quién es dueño de cada atajo (facilita las fases
  siguientes).

### 5.4 Lock screen: volver a hypridle + hyprlock
- `hypridle.conf`: `lock_cmd = pidof hyprlock || hyprlock` (quita `pidof noctalia`).
- Noctalia: `lockscreen.enabled = false` y `lockscreen.lock_before_suspend = false`
  (el usuario los tenía activados desde Ajustes → revisa el estado; si están ahí, usa
  `noctalia msg config-set`). Así no compiten dos lockers (en Wayland solo uno puede
  tener el *session lock*; antes ambos escuchaban la señal `Lock` de logind).
- Tarea posterior (pregunta prioridad): **estilizar hyprlock** (`hyprlock.conf`,
  `themes/hyprlock-*.conf`) para que se parezca al lock de Noctalia (desenfoque/tinte
  del wallpaper, caja de login centrada, reloj, media, clima). Los colores pueden salir
  de la paleta (§6, colores).

### 5.5 `launch.sh` (`SUPER+SHIFT+R`)
- Que reinicie **Azogue y Noctalia**: descomenta el bloque de Azogue y conserva el
  de Noctalia (que ya espera a que salga antes de relanzar).

### 5.6 Verificación con el usuario
- Una sola barra (Azogue), sin la de Noctalia.
- Notificación de prueba: `notify-send "prueba" "hola"` → la muestra **Noctalia**, no
  Azogue (y no aparecen dos).
- Volumen/brillo → OSD de Noctalia una sola vez.
- `SUPER+SPACE` abre el launcher de Azogue con morph; `SUPER+N` el control center de
  Noctalia.
- `loginctl lock-session` → aparece **solo hyprlock**.
- Workspace especial M visible en la pastilla de Azogue.

Commit sugerido: `hypr: modo híbrido (Azogue barra + Noctalia servicios)` y
`noctalia: sin barra para el modo híbrido`, `azogue: opciones para ceder
notificaciones y OSD a Noctalia`.

---

## 6. Migración: pasar funciones de Noctalia a Azogue (una por una)

Por cada función: implementar en Azogue → que el usuario la pruebe → apagarla en
Noctalia → reasignar atajo → commit. Orden sugerido (por lo que más le importa al
usuario):

1. **Notificaciones nivel Noctalia** (prioridad #1). La base ya existe en
   `NotificationModule.qml`. Faltan, tomando a Noctalia como referencia
   (`[notification]` en `noctalia config export full`): historial que persista entre
   reinicios (archivo en `~/.local/state/azogue/`), agrupar por app, botones de acción
   (`actionsSupported`), imagen/ícono, barra de progreso (hint `value`), urgencia,
   reglas por app, DND con estado visible, y que **salgan de la pastilla** (morph, como
   antes en Azogue; el usuario lo pidió explícitamente). Al terminar:
   Noctalia `notification.enable_daemon = false` y se reactiva el servidor de Azogue.
2. **Colores desde el wallpaper para todo el sistema.** Hoy Noctalia genera la paleta y
   plantillas (`hyprland` → `~/.config/hypr/noctalia.lua`). Opciones: (a) mientras
   Noctalia siga, una **plantilla propia de Noctalia** que escriba la paleta en un archivo
   que Azogue lea (revisa cómo `Theme.qml`, `share/themes/` y `scripts/set_theme.py`
   cargan temas), para que ambos cambien juntos; (b) a largo plazo, `matugen` (u otra
   herramienta) disparado por Azogue al cambiar wallpaper, generando también el
   archivo para Hyprland (mantén el contrato de `noctalia.lua`: un módulo Lua que
   devuelve `{ colors = { primary = "rgb(...)", ... } }`, o cambia `hyprland.lua` a la
   par).
3. **Wallpaper**: volver a `awww` + `WallpaperSwitcher` de Azogue (o el que el usuario
   prefiera), integrado con (2). Al terminar: Noctalia `wallpaper.enabled = false`,
   `awww-daemon` de vuelta en el autostart.
4. **OSD** con el estilo de la pastilla (Azogue ya tiene `OsdBar`/`FullscreenOsd`;
   igualar lo que cubre Noctalia: volumen, mic, brillo, teclado, bluetooth, caffeine).
   Al terminar: `osd.enabled = false` en Noctalia.
5. **Control center** al nivel de Noctalia: volumen por app y micrófono (Pipewire),
   Bluetooth y Wi‑Fi (ya hay backend propio), perfiles de energía (UPower /
   power-profiles-daemon), luz nocturna, caffeine (inhibidor de inactividad), DND.
6. **Portapapeles** (si quedó en Noctalia).
7. **Agente de polkit** (`Quickshell.Services.Polkit`): la ventana de contraseña de
   administrador. Hoy probablemente la da Noctalia (`polkit_placement` existe en su
   config): confirma quién la provee antes de apagarla.
8. **Plugins**: Claude Cockpit (sus scripts bash en
   `~/.local/state/noctalia/plugins/materialized/community/claude-cockpit/`
   — `get-claude-usage`, `live-claude-sessions`, `list-claude-sessions`… — son
   reutilizables; licencia MIT, conserva el aviso de autoría. Solo se rehace la UI en
   QML) y Pomodoro (o el `TimerAlarm` de Azogue si le basta).
9. **Ajustes**: ir agregando a `config-app/` las opciones de lo que se vaya portando.
10. ~~Lock screen propio~~: descartado por el usuario, se queda **hyprlock** (ver §8).

Cuando nada dependa de Noctalia: quitar `noctalia` del autostart, de `launch.sh` y los
atajos `noctalia msg`; la carpeta `noctalia/` de dotfiles puede archivarse.

---

## 7. Riesgos a vigilar
- **Conflictos de dueño único:** notificaciones (D-Bus), session lock, bandeja del
  sistema (StatusNotifierWatcher) y agente de polkit solo admiten **un** proveedor. Al
  mover cada uno, apaga primero el otro.
- **Quickshell aún es pre-1.0**: actualizaciones pueden romper APIs. Anota la versión en
  `AGENTS.md` y actualízalo (hoy dice 0.3.0 y Arch).
- Reasignar `M.menu`/atajos sin dejar alguno apuntando a algo apagado.
- El estado de Noctalia (`~/.local/state/…/settings.toml`) pisa sus archivos de config.

---

## 8. Extra final: script único "mi shell"

Cuando Azogue esté completo (o antes si el usuario lo pide), crear un script en
`~/dotfiles/Scripts/.config/Scripts/` (nombre a elegir con el usuario) que reemplace a
`launch.sh` y al autostart disperso, con subcomandos tipo `start | restart | stop |
status`:
- arranca/reinicia **Azogue** (con su `QML_IMPORT_PATH`), sus servicios auxiliares,
  el **daemon de wallpaper** (awww o el que se use) restaurando el último wallpaper,
  `hypridle`, y mientras exista, **Noctalia**;
- espera a que cada proceso salga antes de relanzar (como hace hoy `launch.sh` con
  Noctalia), y no deja procesos duplicados;
- **bloqueo: siempre hyprlock** (con `hypridle`), decidido por el usuario; Azogue no tendrá
  pantalla de bloqueo propia. El script lo incluye como parte de la shell;
- el fondo ya tiene su pieza: `azogue/scripts/wallpaper.sh restore`;
- `hyprctl reload` / `pypr reload` opcionales;
- se llama desde `autostart.lua` (start) y desde `SUPER+SHIFT+R` (restart).
El objetivo es que la shell del usuario se maneje "como un solo programa", igual que
Noctalia.

---

## 9. Referencia rápida

### 9.1 Noctalia
- `noctalia config export full` (toda la config efectiva con valores por defecto),
  `noctalia config export` (solo la del usuario), `noctalia config validate <archivo>`.
- `noctalia msg --help` (lista completa de comandos), `noctalia msg config-get|config-set
  <ruta> [valor]`, `noctalia msg config-reload`, `noctalia msg panel-toggle <id>
  [contexto]` (ids: `clipboard, control-center, launcher, polkit, session,
  setup-wizard, tray-drawer, wallpaper`; contextos del control center: `home, media,
  audio, monitor, system, power, network, bluetooth, weather, calendar,
  notifications, screen-time`), `noctalia msg plugins list|enable|disable`,
  `noctalia msg notification-show <título> <cuerpo>`.
- Plantillas integradas: `/usr/share/noctalia/assets/templates/` (incluye `hyprland/`,
  `kitty/`, `gtk/`, `qt/`…). Plantillas propias: sección `[theme.templates]`.
- Plugins: Luau, API en los plugins de ejemplo de
  `~/.local/state/noctalia/plugins/sources/{official,community}/repo` (`git ls-tree`).

### 9.2 Hyprland (Lua)
- `hyprctl dispatch 'hl.dsp.…'` (sintaxis Lua), `hyprctl repl '<lua>'`,
  `hyprctl getoption <opción>`, `hyprctl reload`, `hyprctl configerrors`.

### 9.3 Módulos de Quickshell 0.3.2 disponibles
`Quickshell.{Io, Widgets, Wayland, Hyprland, Networking, Bluetooth, DBusMenu}` y
`Quickshell.Services.{Notifications, Pipewire, Mpris, UPower, SystemTray, Pam, Polkit,
Greetd}`. (En `/usr/lib64/qt6/qml/Quickshell/`.)
