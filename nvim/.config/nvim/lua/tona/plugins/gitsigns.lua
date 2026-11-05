-- ============================================================
-- GIT — gitsigns.nvim (signos en el gutter + hunks).
-- ============================================================

vim.pack.add { 'https://github.com/lewis6991/gitsigns.nvim' }

require('gitsigns').setup {
  signs = {
    add = { text = '+' }, ---@diagnostic disable-line: missing-fields
    change = { text = '~' }, ---@diagnostic disable-line: missing-fields
    delete = { text = '_' }, ---@diagnostic disable-line: missing-fields
    topdelete = { text = '‾' }, ---@diagnostic disable-line: missing-fields
    changedelete = { text = '~' }, ---@diagnostic disable-line: missing-fields
  },

  -- Keymaps locales al buffer: viven en tona/config/keymaps.lua (sección Git).
  on_attach = function(bufnr) require('tona.config.keymaps').gitsigns_on_attach(bufnr) end,
}
