-- ============================================================
-- SNACKS — por ahora solo el picker (reemplaza a mini.pick/mini.extra y a
-- telescope). También toma `vim.ui.select` (ui_select). Atajos en
-- tona/config/keymaps.lua.
-- ============================================================

vim.pack.add { 'https://github.com/folke/snacks.nvim' }

require('snacks').setup {
  picker = {
    enabled = true,
    ui_select = true, -- vim.ui.select usa el picker de snacks
    sources = {
      files = { hidden = true }, -- incluye ocultos (excluye .git); igual que el `fd --hidden` de antes
      grep = { hidden = true },
    },
  },
}
