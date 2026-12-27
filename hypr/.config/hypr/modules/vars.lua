-- Variables

local M = {}

M.terminal = "kitty --single-instance"
M.fileManager = "luciole /home/tona/Downloads/"
-- M.fileManager = "dolphin /home/tona/Downloads/" -- KDE

-- ChillPill (barra en ~/.config/quickshell/chillpill); run = lanzarla, ipc = prefijo para llamar a sus estados
-- QML_IMPORT_PATH apunta al plugin compilado (wifi/bluetooth), se genera con chillpill/build-backend.sh
M.chillpill = "/home/tona/.config/quickshell/chillpill"
M.chillpillRun = "QML_IMPORT_PATH=" .. M.chillpill .. "/build/qml qs -p " .. M.chillpill
M.chillpillIpc = "qs ipc -p " .. M.chillpill .. " call"
M.menu = M.chillpillIpc .. " spotlight toggle" -- ChillPill
-- M.menu = "noctalia msg panel-toggle launcher" -- Noctalia

return M
