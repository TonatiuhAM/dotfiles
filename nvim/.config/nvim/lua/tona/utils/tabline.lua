-- ============================================================
-- TABLINE — tabline propia que muestra los buffers listados.
-- Se activa con `require('tona.utils.tabline').setup()` en config/options.lua.
-- Solo visible con 2+ buffers. Cada buffer: bloque rectangular separado por un
-- hueco transparente de 1 columna. Colores de la paleta catppuccin mocha.
-- ============================================================

local M = {}

local PAD = '   ' -- 3 espacios a cada lado del contenido
local MAX_LEN, CUT_LEN = 20, 17 -- nombres de más de 20 se cortan a 17 + "…"

local function listed_buffers()
  return vim.tbl_filter(function(b) return vim.bo[b].buflisted end, vim.api.nvim_list_bufs())
end

local function set_highlights()
  local p = require('catppuccin.palettes').get_palette 'mocha'
  vim.api.nvim_set_hl(0, 'TonaTabActive', { fg = p.crust, bg = p.mauve, bold = true })
  vim.api.nvim_set_hl(0, 'TonaTabInactive', { fg = p.subtext0, bg = p.surface0 })
  vim.api.nvim_set_hl(0, 'TonaTabFill', { bg = 'NONE' }) -- huecos y zona después del último buffer
end

-- Texto de un buffer: "[+] <icono> <nombre>", "[Terminal]" o "[No Name]".
local function buf_label(buf)
  local modified = vim.bo[buf].modified and '[+] ' or ''

  if vim.bo[buf].buftype == 'terminal' then return modified .. '[Terminal]' end

  -- Oil: muestra el directorio (~/foo), sin icono; si es largo se corta por la izquierda.
  local full = vim.api.nvim_buf_get_name(buf)
  if vim.bo[buf].filetype == 'oil' or full:match '^oil://' then
    local dir = vim.fn.fnamemodify(full:gsub('^oil://', ''), ':~'):gsub('(.)/$', '%1')
    if vim.fn.strchars(dir) > MAX_LEN then dir = '…' .. vim.fn.strcharpart(dir, vim.fn.strchars(dir) - CUT_LEN) end
    return modified .. dir
  end

  local name = vim.fn.fnamemodify(full, ':t')
  if name == '' then return modified .. '[No Name]' end

  if vim.fn.strchars(name) > MAX_LEN then name = vim.fn.strcharpart(name, 0, CUT_LEN) .. '…' end

  local icon = _G.MiniIcons and (MiniIcons.get('file', name)) or nil
  return modified .. (icon and (icon .. ' ') or '') .. name
end

function M.render()
  set_highlights() -- barato; así siempre sobrevive a un :colorscheme

  local current = vim.api.nvim_get_current_buf()
  local parts = {}
  for i, buf in ipairs(listed_buffers()) do
    local hl = buf == current and '%#TonaTabActive#' or '%#TonaTabInactive#'
    local label = buf_label(buf):gsub('%%', '%%%%') -- escapa "%" para la statusline
    if i > 1 then parts[#parts + 1] = '%#TonaTabFill# ' end -- hueco de 1 columna
    parts[#parts + 1] = hl .. PAD .. label .. PAD
  end
  parts[#parts + 1] = '%#TonaTabFill#'
  return table.concat(parts)
end

-- Muestra la tabline solo con 2+ buffers listados (`showtabline` nativo solo cuenta tabs).
local function update_visibility() vim.o.showtabline = #listed_buffers() >= 2 and 2 or 0 end

function M.setup()
  vim.o.tabline = "%!v:lua.require'tona.utils.tabline'.render()"
  update_visibility()
  vim.api.nvim_create_autocmd({ 'BufAdd', 'BufEnter', 'BufDelete', 'BufWipeout', 'TermOpen' }, {
    group = vim.api.nvim_create_augroup('tona-tabline', { clear = true }),
    -- schedule: en BufDelete/BufWipeout el buffer todavía cuenta como listado.
    callback = function() vim.schedule(update_visibility) end,
  })
  vim.api.nvim_create_autocmd('OptionSet', {
    group = 'tona-tabline',
    pattern = 'buflisted',
    callback = function() vim.schedule(update_visibility) end,
  })
end

return M
