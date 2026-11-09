vim.pack.add({
  'https://github.com/catppuccin/nvim',
})

-- Mocha con fondo transparente: se ve el blur de Kitty/Hyprland y la paleta
-- coincide con el tema de Kitty (themes/catppuccin-mocha.conf).
require('catppuccin').setup({
  flavour = 'mocha',
  transparent_background = true,
})

if vim.g.colorscheme == 'catppuccin' then vim.cmd.colorscheme(vim.g.colorscheme) end
