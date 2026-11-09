vim.pack.add({
  'https://github.com/daedlock/matugen.nvim',
})

-- Al ejecutarse directamente tras vim.pack.add(), garantizas
-- la prioridad alta (se aplica antes del resto de la UI)
require('matugen').setup({
  colors_path = vim.fs.normalize('~/.config/matugen/generated/nvim-colors.json'),
})

if vim.g.colorscheme == 'matugen' then vim.cmd.colorscheme(vim.g.colorscheme) end
