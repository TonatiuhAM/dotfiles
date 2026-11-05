vim.pack.add({
  'https://github.com/catppuccin/nvim',
})

require('catppuccin').setup({
  flavour = 'mocha',
})

if vim.g.colorscheme == 'catppuccin' then vim.cmd.colorscheme(vim.g.colorscheme) end
