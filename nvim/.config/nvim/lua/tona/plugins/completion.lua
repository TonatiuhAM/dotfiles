-- ============================================================
-- COMPLETION — LuaSnip (snippets) + blink.cmp (autocompletado).
-- ============================================================

-- Build hook: debe registrarse antes de vim.pack.add para dispararse en la instalación.
vim.api.nvim_create_autocmd('PackChanged', {
  callback = function(ev)
    local name, kind = ev.data.spec.name, ev.data.kind
    if name ~= 'LuaSnip' or (kind ~= 'install' and kind ~= 'update') then return end

    if vim.fn.has 'win32' ~= 1 and vim.fn.executable 'make' == 1 then
      local result = vim.system({ 'make', 'install_jsregexp' }, { cwd = ev.data.path }):wait()
      if result.code ~= 0 then
        local output = (result.stderr ~= '' and result.stderr) or result.stdout or 'No output from build command.'
        vim.notify(('Build failed for %s:\n%s'):format('LuaSnip', output), vim.log.levels.ERROR)
      end
    end
  end,
})

-- [[ LuaSnip ]]
vim.pack.add { { src = 'https://github.com/L3MON4D3/LuaSnip', version = vim.version.range '2.*' } }
require('luasnip').setup {}

-- friendly-snippets (deshabilitado):
-- vim.pack.add { 'https://github.com/rafamadriz/friendly-snippets' }
-- require('luasnip.loaders.from_vscode').lazy_load()

-- [[ blink.cmp ]]
vim.pack.add { { src = 'https://github.com/saghen/blink.cmp', version = vim.version.range '1.*' } }
require('blink.cmp').setup {
  keymap = { preset = 'default' }, -- ver `:help blink-cmp-config-keymap`
  appearance = { nerd_font_variant = 'mono' },
  completion = { documentation = { auto_show = false, auto_show_delay_ms = 500 } },

  sources = {
    default = { 'lsp', 'path', 'snippets', 'buffer', 'copilot' },
    providers = {
      copilot = {
        name = 'copilot',
        module = 'blink-copilot', -- plugin instalado en tona/plugins/copilot.lua
        score_offset = 100,       -- prioriza las sugerencias de IA en el menú
        async = true,
      },
    },
  },

  snippets = { preset = 'luasnip' },
  fuzzy = { implementation = 'prefer_rust_with_warning' }, -- alternativa: 'lua'
  signature = { enabled = true },

  -- Cmdline (":") desactivado: choca con vim._core.ui2 (config/options.lua) y se
  -- queda en "Loading...". El autocompletado del cmdline lo cubre mini.cmdline
  -- (tona/plugins/mini.lua), que trabaja sobre el wildmenu nativo en vez de
  -- pasar por la fuente async 'cmdline' de blink.
  cmdline = { enabled = false },
}
