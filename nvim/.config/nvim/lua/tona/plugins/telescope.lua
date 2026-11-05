-- ============================================================
-- TELESCOPE — fuzzy finder. Atajos en tona/config/keymaps.lua.
-- ============================================================

-- Build hook: debe registrarse antes de vim.pack.add para dispararse en la instalación.
vim.api.nvim_create_autocmd('PackChanged', {
  callback = function(ev)
    local name, kind = ev.data.spec.name, ev.data.kind
    if name ~= 'telescope-fzf-native.nvim' or (kind ~= 'install' and kind ~= 'update') then return end

    if vim.fn.executable 'make' == 1 then
      local result = vim.system({ 'make' }, { cwd = ev.data.path }):wait()
      if result.code ~= 0 then
        local output = (result.stderr ~= '' and result.stderr) or result.stdout or 'No output from build command.'
        vim.notify(('Build failed for %s:\n%s'):format('telescope-fzf-native.nvim', output), vim.log.levels.ERROR)
      end
    end
  end,
})

---@type (string|vim.pack.Spec)[]
local telescope_plugins = {
  'https://github.com/nvim-lua/plenary.nvim',
  'https://github.com/nvim-telescope/telescope.nvim',
  'https://github.com/nvim-telescope/telescope-ui-select.nvim',
}
if vim.fn.executable 'make' == 1 then table.insert(telescope_plugins, 'https://github.com/nvim-telescope/telescope-fzf-native.nvim') end
vim.pack.add(telescope_plugins)

require('telescope').setup {
  defaults = {
    vimgrep_arguments = {
      'rg',
      '--color=never',
      '--no-heading',
      '--with-filename',
      '--line-number',
      '--column',
      '--smart-case',
      '--hidden',          -- incluye archivos/carpetas ocultas
      '--glob=!**/.git/*', -- ignora la base de datos interna de .git
    },
  },
  extensions = {
    ['ui-select'] = require('telescope.themes').get_dropdown(),
  },
}

pcall(require('telescope').load_extension, 'fzf')
pcall(require('telescope').load_extension, 'ui-select')
