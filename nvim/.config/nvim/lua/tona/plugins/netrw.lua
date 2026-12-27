-- netrw nativo como explorador por defecto; netrw.nvim le agrega iconos.
-- Las variables de netrw deben existir antes de que se abra cualquier directorio.
vim.g.loaded_nvim_dir_plugin = 1 -- desde 0.13 `nvim <dir>` usa un listado nativo plano; esto devuelve netrw
vim.g.netrw_liststyle = 3 -- vista de árbol
local MIN_WIDTH, MAX_WIDTH = 25, 40 -- ancho (%) del panel de :Lexplore; ver fit_lexplore
vim.g.netrw_winsize = MIN_WIDTH
vim.g.netrw_banner = 0 -- sin header

-- netrw toma <C-l> (refresh) y <C-h> (hide edit) si nadie mapea sus <Plug>; eso pisa la
-- navegación entre ventanas y además da E225 con el <C-h> global. Con estos alias (sin
-- tecla real) netrw ve sus <Plug> ya mapeados y deja libres <C-h>/<C-l>.
vim.keymap.set('n', '<Plug>(TonaNetrwRefresh)', '<Plug>NetrwRefresh', { remap = true })
vim.keymap.set('n', '<Plug>(TonaNetrwHideEdit)', '<Plug>NetrwHideEdit', { remap = true })

vim.pack.add {
  'https://github.com/prichrd/netrw.nvim',
}

local DIR = require('netrw.parse').TYPE_DIR

-- Un directorio del árbol está expandido si la línea siguiente está más indentada.
local function is_expanded(node)
  local next_line = vim.fn.getline(vim.fn.line '.' + 1)
  local prefix = next_line:match '^[|%s]*'
  return next_line ~= '' and #prefix > node.col
end

local function feed(keys) vim.api.nvim_feedkeys(vim.keycode(keys), 'm', false) end

-- netrw.nvim ejecuta `norm lh` (con remap) al redibujar, desde un autocmd; ignóralo para
-- que l/h solo respondan a teclas reales.
local function from_autocmd() return vim.fn.state():find 'x' ~= nil end

require('netrw').setup {
  use_devicons = true, -- iconos vía nvim-web-devicons (mockeado por mini.icons)
  mappings = {
    -- l: expande el directorio bajo el cursor.
    ['l'] = function(node)
      if from_autocmd() then return end
      if node and node.type == DIR and node.node ~= '..' and not is_expanded(node) then feed '<CR>' end
    end,
    -- h: contrae el directorio bajo el cursor; si no está expandido (o es un archivo),
    -- contrae el directorio que lo contiene.
    ['h'] = function(node)
      if from_autocmd() or not node then return end
      if node.type == DIR and is_expanded(node) then
        feed '<CR>'
      else
        feed '<Plug>NetrwTreeSqueeze'
      end
    end,
    -- H: muestra / oculta los dotfiles (el `gh` de netrw). Con función y feed, no con
    -- string: netrw.nvim mapea los strings con noremap y daría el `gh` nativo de Vim.
    ['H'] = function() feed 'gh' end,
  },
}

-- Los buffers de directorio no se listan: `nvim <dir>` deja el del directorio vacío y
-- :Lexplore convierte su ventana nueva en otro; así la tabline solo muestra archivos.
-- (El árbol vive en NetrwTreeListing, que netrw ya crea sin listar.)
local function unlist_dir_buffers()
  for _, buf in ipairs(vim.api.nvim_list_bufs()) do
    if vim.bo[buf].buflisted then
      local name = vim.api.nvim_buf_get_name(buf)
      if vim.bo[buf].filetype == 'netrw' or (name ~= '' and vim.fn.isdirectory(name) == 1) then
        vim.bo[buf].buflisted = false
      end
    end
  end
end
vim.api.nvim_create_autocmd({ 'VimEnter', 'BufEnter', 'BufFilePost', 'FileType' }, {
  callback = vim.schedule_wrap(unlist_dir_buffers),
})

-- Panel de :Lexplore (<leader>e): el ancho se ajusta a la línea más larga visible,
-- entre MIN_WIDTH y MAX_WIDTH % de la pantalla. Se identifica por `winfixwidth`, que
-- :Lexplore activa; con `nvim <dir>` netrw ocupa la ventana completa y no se toca.
-- (No se usa g:netrw_winsize como mínimo: :Lexplore lo vuelve negativo al cerrarse.)
local function fit_lexplore(win)
  if not vim.api.nvim_win_is_valid(win) or not vim.wo[win].winfixwidth then return end
  local buf = vim.api.nvim_win_get_buf(win)
  if vim.bo[buf].filetype ~= 'netrw' then return end
  local longest = 0
  for _, line in ipairs(vim.api.nvim_buf_get_lines(buf, 0, -1, false)) do
    longest = math.max(longest, vim.fn.strdisplaywidth(line))
  end
  local min = math.floor(vim.o.columns * MIN_WIDTH / 100)
  local max = math.floor(vim.o.columns * MAX_WIDTH / 100)
  local width = longest + 2 + 2 -- signcolumn (iconos de primer nivel) + margen
  vim.api.nvim_win_resize(win, math.min(math.max(width, min), max), -1)
end
vim.api.nvim_create_autocmd('OptionSet', {
  pattern = { 'modified', 'winfixwidth' }, -- redibujo del árbol / apertura de :Lexplore
  callback = function()
    local win = vim.api.nvim_get_current_win()
    vim.schedule(function() fit_lexplore(win) end)
  end,
})

-- netrw.nvim decora en OptionSet, que no se dispara durante el arranque: con `nvim <dir>`
-- el primer listado quedaba sin iconos ni l/h. Al terminar de arrancar se aplica a mano.
vim.api.nvim_create_autocmd('VimEnter', {
  once = true,
  callback = vim.schedule_wrap(function()
    for _, win in ipairs(vim.api.nvim_list_wins()) do
      local buf = vim.api.nvim_win_get_buf(win)
      if vim.bo[buf].filetype == 'netrw' then
        vim.api.nvim_win_call(win, function()
          vim.wo.signcolumn = 'yes'
          require('netrw.ui').embelish(buf)
          require('netrw.actions').bind(buf)
        end)
      end
    end
  end),
})
