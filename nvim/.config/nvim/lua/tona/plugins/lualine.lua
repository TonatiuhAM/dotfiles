-- ============================================================
-- LUALINE — una sola statusline global (laststatus=3), theme auto.
--   a: modo · b: rama git · c: raíz del proyecto (si difiere del cwd), icono, ruta
--   x: registro de macro grabando, diagnostics · y: progreso · z: línea:columna
-- ============================================================

vim.pack.add { 'https://github.com/nvim-lualine/lualine.nvim' }

local ROOT_MARKERS = { '.git', 'lua', 'package.json', 'Makefile', 'Cargo.toml', 'go.mod', 'pyproject.toml' }

-- Lista anidada = misma prioridad: gana el directorio más cercano con cualquiera de
-- los marcadores. (Una lista plana sería por prioridad: buscaría .git hasta arriba primero.)
local function project_root() return vim.fs.root(0, { ROOT_MARKERS }) end

-- Nombre de la raíz del proyecto, solo cuando no es el cwd.
local function root_name()
  local root = project_root()
  if not root or vim.fs.normalize(root) == vim.fs.normalize(vim.fn.getcwd()) then return '' end
  return '󱉭 ' .. vim.fn.fnamemodify(root, ':t')
end

-- Ruta relativa a la raíz (o al cwd); con más de 3 partes: "primera/…/padre/archivo".
local function pretty_path()
  local name = vim.api.nvim_buf_get_name(0)
  if name == '' then return '[No Name]' end
  if vim.bo.buftype == 'terminal' then return '[Terminal]' end

  local base = project_root() or vim.fn.getcwd()
  local rel = vim.fs.relpath(base, name) or vim.fn.fnamemodify(name, ':~')
  local parts = vim.split(rel, '/', { plain = true })
  if #parts > 3 then rel = table.concat({ parts[1], '…', parts[#parts - 1], parts[#parts] }, '/') end
  if vim.bo.modified then rel = rel .. ' [+]' end
  return rel
end

-- Indicador de grabación de macro: sustituye al mensaje de la cmdline oculta (cmdheight=0).
local function macro_recording()
  local reg = vim.fn.reg_recording()
  return reg ~= '' and ('󰑋 @' .. reg) or ''
end

require('lualine').setup {
  options = {
    theme = 'auto',
    globalstatus = true,
    -- refresh: los eventos por defecto de lualine ya incluyen CursorMoved/CursorMovedI.
  },
  sections = {
    lualine_a = { 'mode' },
    lualine_b = { 'branch' },
    lualine_c = {
      { root_name, color = { gui = 'bold' } },
      { 'filetype', icon_only = true, padding = { left = 1, right = 0 } },
      { pretty_path },
    },
    lualine_x = { { macro_recording, color = { gui = 'bold' } }, 'diagnostics' },
    lualine_y = { 'progress' },
    lualine_z = { { 'location', fmt = function() return string.format('%d:%d', vim.fn.line '.', vim.fn.virtcol '.') end } },
  },
}

-- Refresca al empezar/terminar una macro. En RecordingLeave reg_recording() aún
-- devuelve el registro, por eso se refresca en el siguiente ciclo.
vim.api.nvim_create_autocmd({ 'RecordingEnter', 'RecordingLeave' }, {
  group = vim.api.nvim_create_augroup('tona-lualine-macro', { clear = true }),
  callback = function() vim.schedule(function() require('lualine').refresh { place = { 'statusline' } } end) end,
})
