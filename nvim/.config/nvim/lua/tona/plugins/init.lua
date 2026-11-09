-- Primero, en orden explícito, los plugins con dependencias de carga.
local ordered = {
  'catppuccin', 'matugen', -- colorscheme
  'mini', -- pronto: mockea nvim-web-devicons para los plugins que lo usan (lualine, ...)
  'treesitter',
  'completion',
  'conform',
  'lsp',
  'gitsigns',
  'dap',
}

local loaded = {}
for _, name in ipairs(ordered) do
  require('tona.plugins.' .. name)
  loaded[name] = true
end

-- Después, el resto de lua/tona/plugins/*.lua.
local dir = vim.fn.stdpath 'config' .. '/lua/tona/plugins'
for _, file in ipairs(vim.fn.readdir(dir)) do
  local name = file:gsub('%.lua$', '')
  if name ~= 'init' and not loaded[name] then require('tona.plugins.' .. name) end
end
