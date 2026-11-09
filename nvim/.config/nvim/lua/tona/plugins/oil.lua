vim.pack.add {
  'https://github.com/stevearc/oil.nvim',
}

require('oil').setup {
  default_file_explorer = true, -- reemplaza a netrw
  show_hidden = true,
  columns = { 'icon', 'permissions' },
  -- Al renombrar/mover, pide al LSP que actualice los imports y guarda esas ediciones solo.
  lsp_file_methods = { enabled = true, autosave_changes = true },
  is_hidden_file = function(name, bufnr) return false end,
  keymaps = {
    ['H'] = { 'actions.parent', mode = 'n' }, -- "H" (SHift + H) Subir al directorio padre
    ['L'] = { 'actions.select', mode = 'n' }, -- "L" (Shift + L) Entrar al directorio
    ['q'] = { 'actions.close', mode = 'n' },
    ['<Esc>'] = { 'actions.close', mode = 'n' },
    ['.'] = 'actions.toggle_hidden',
    ['P'] = 'actions.preview',
  },
  float = {
    border = 'double',
  },
  preview_win = {
    update_on_cursor_moved = true,
    preview_method = 'fast_scratch',
    disable_preview = function(filename) return false end,
    win_options = {},
  },
}

-- Oil crea sus buffers sin listar. Los abiertos en ventana normal (`nvim .`, `:Oil`)
-- se listan para que salgan en la tabline (~/foo); el flotante de <leader>e no.
vim.api.nvim_create_autocmd('User', {
  pattern = 'OilEnter',
  callback = function(args)
    local buf = args.data.buf
    local win = vim.fn.bufwinid(buf)
    if win ~= -1 and vim.api.nvim_win_get_config(win).relative == '' then vim.bo[buf].buflisted = true end
  end,
})

vim.api.nvim_create_autocmd("User", {
  pattern = "OilEnter",
  callback = vim.schedule_wrap(function(args)
    local oil = require("oil")
    if vim.api.nvim_get_current_buf() == args.data.buf and oil.get_cursor_entry() then
      oil.open_preview()
    end
  end),
})
