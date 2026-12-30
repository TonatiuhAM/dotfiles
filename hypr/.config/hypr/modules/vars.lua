-- Variables

local M = {}

M.terminal = "kitty --single-instance"
M.fileManager = "luciole /home/tona/Downloads/"
-- M.fileManager = "dolphin /home/tona/Downloads/" -- KDE

-- Azogue (barra en ~/.config/quickshell/azogue); run = lanzarla, ipc = prefijo para llamar a sus estados
-- QML_IMPORT_PATH apunta al plugin compilado (wifi/bluetooth), se genera con azogue/build-backend.sh
M.azogue = "/home/tona/.config/quickshell/azogue"
M.azogueRun = "QML_IMPORT_PATH=" .. M.azogue .. "/build/qml qs -p " .. M.azogue
M.azogueIpc = "qs ipc -p " .. M.azogue .. " call"
M.menu = M.azogueIpc .. " spotlight toggle" -- Azogue

return M
