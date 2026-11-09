-- ============================================================
-- INCLINE — etiqueta con el nombre del archivo en la esquina superior
-- derecha de cada ventana. Con una sola statusline global (laststatus=3),
-- cada split sigue diciendo qué archivo tiene.
-- ============================================================

vim.pack.add { 'https://github.com/b0o/incline.nvim' }

require('incline').setup {
  hide = { cursorline = true }, -- se oculta cuando el cursor llega a su línea
  window = {
    placement = { vertical = 'top', horizontal = 'right' },
  },
  render = function(props)
    local name = vim.fn.fnamemodify(vim.api.nvim_buf_get_name(props.buf), ':t')
    if name == '' then name = '[No Name]' end
    local icon, icon_hl = MiniIcons.get('file', name)
    return {
      { icon .. ' ', group = icon_hl },
      { name },
      vim.bo[props.buf].modified and { ' [+]' } or '',
    }
  end,
}
