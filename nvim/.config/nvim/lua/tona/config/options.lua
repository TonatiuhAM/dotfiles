-- ============================================================
-- OPTIONS — ajustes core de Neovim (vim.o/vim.opt, diagnostics).
-- Nada de plugins ni autocomandos aquí.
-- ============================================================

vim.loader.enable()

-- [[ Leaders ]]
-- NOTE: Debe ir antes que cualquier plugin/keymap.
vim.g.mapleader = ' '
vim.g.maplocalleader = ','
vim.g.have_nerd_font = true

-- Colorscheme activo: "catppuccin" o "matugen". Lo aplica el archivo de ese tema.
vim.g.colorscheme = "catppuccin"

-- [[ Clipboard ]]
-- Yank/paste pasan por el portapapeles del sistema.
vim.schedule(function() vim.o.clipboard = 'unnamedplus' end) -- tras UiEnter: evita penalizar el startup

-- [[ Aspecto del buffer ]]
vim.o.number = true -- número híbrido: la línea del cursor muestra su número real
vim.o.relativenumber = true
vim.o.cursorline = true
vim.o.wrap = false
vim.o.scrolloff = 10 -- no subir a 999: rompe el centrado al final del archivo (ver StayCentered en autocmds.lua)
vim.o.sidescrolloff = 8
vim.o.signcolumn = 'yes' -- siempre visible: el texto no salta con marcas de git/diagnostics
vim.o.cmdheight = 0 -- máximo espacio vertical (los mensajes van por ui2, al final de este archivo)
vim.o.laststatus = 3 -- una sola statusline global
vim.o.winborder = 'rounded' -- borde redondeado en todos los floats
vim.o.pumheight = 10 -- popup menu: máximo 10 filas
vim.o.pumblend = 10 -- popup menu ligeramente transparente
vim.o.showmatch = true -- resalta brevemente el bracket que cierra
vim.o.matchtime = 2
vim.o.title = true -- la pestaña de la terminal muestra el archivo
vim.opt.fillchars:append { diff = '╱' } -- relleno diagonal en zonas vacías de un diff
require('tona.utils.tabline').setup() -- tabline propia de buffers, solo con 2+ (tona/utils/tabline.lua)

-- [[ Búsqueda, archivos y undo ]]
vim.o.ignorecase = true -- sin distinguir mayúsculas…
vim.o.smartcase = true -- …hasta que escribes una
vim.opt.path:append '**' -- :find busca en subcarpetas
vim.opt.wildmenu = true
-- 'wildmode' NO se fija aquí: mini.cmdline autocompleta en cada tecla y, si no está
-- definido, pone 'noselect,full'. Con 'longest' insertaba el texto común solo y
-- volvía a rellenarlo al borrar con Backspace.
vim.opt.wildignore:append { '*/node_modules/*', '*.o', '*.obj', '*.pyc', '*.class', '*.jar' }
vim.o.swapfile = false
vim.o.writebackup = false
vim.o.undofile = true -- el undo sobrevive al cerrar el archivo
vim.o.undodir = vim.fn.stdpath 'state' .. '/undo//' -- ~/.local/state/nvim/undo
vim.o.updatetime = 300 -- CursorHold más rápido
vim.o.timeoutlen = 500
vim.o.ttimeoutlen = 0 -- las secuencias de teclas se resuelven sin lag

-- [[ Opciones generales ]]
vim.o.mouse = 'a'
vim.o.showmode = false -- ya vive en la statusline

vim.o.breakindent = true

vim.o.list = true
vim.opt.listchars = { tab = '» ', trail = '·', nbsp = '␣' }
vim.opt.fillchars:append { eob = ' ' } -- oculta los "~" en líneas vacías

vim.o.inccommand = 'split'
vim.o.confirm = true

-- [[ Diagnostics ]]
vim.diagnostic.config {
  update_in_insert = false,
  severity_sort = true,
  float = { border = 'rounded', source = 'if_many' },
  underline = { severity = { min = vim.diagnostic.severity.WARN } },
  virtual_text = true,
  virtual_lines = false,
  jump = {
    on_jump = function(_, bufnr)
      vim.diagnostic.open_float { bufnr = bufnr, scope = 'cursor', focus = false }
    end,
  },
}

-- [[ Splits ]]
vim.o.splitright = true
vim.o.splitbelow = true

-- [[ Mensajes (ui2, experimental) ]]
-- Destinos: 'msg' = popup en la esquina, 'pager' = ventana con scroll, 'cmd' = línea de comandos.
-- El `:` como caja flotante lo pone tiny-cmdline (tona/plugins/ui.lua).
vim.opt.messagesopt:append 'timeout:5000' -- el popup dura 5 s (desde 0.13 va aquí, no en ui2)
require('vim._core.ui2').enable {
  msg = {
    targets = {
      default = 'msg', -- por defecto: mensajes cortos al popup de la esquina
      -- Lo que escribo en `:` sale en la línea de comandos, sea del tipo que sea
      -- (Enter lo pasa al pager). El trigger tiene prioridad sobre el kind.
      typed_cmd = 'cmd',
      -- Se quedan en la línea de comandos.
      search_cmd = 'cmd',
      search_count = 'cmd',
      completion = 'cmd',
      wildlist = 'cmd',
      confirm = 'cmd',
      -- Errores: al popup de la esquina. En el pager robaban el foco al editar.
      -- Para releer uno largo: `:messages`.
      emsg = 'msg',
      echoerr = 'msg',
      lua_error = 'msg',
      rpc_error = 'msg',
      -- Salida larga de comandos que escribo: verbose, shell y progreso van al pager.
      -- list_cmd NO va al pager: Neovim también usa ese kind para "N fewer/more lines"
      -- (al borrar/pegar varias líneas) y el pager robaría el foco. Un `:ls` escrito
      -- sigue saliendo en la línea de comandos por typed_cmd.
      verbose = 'pager',
      shell_cmd = 'pager',
      shell_out = 'pager',
      shell_err = 'pager',
      shell_ret = 'pager',
      progress = 'pager',
      -- …salvo el progreso interno de Neovim (autocompletado, guardar, indentar): desde
      -- 0.13 llega como `progress` con id "nvim.*" y el pager robaría el foco al editar.
      ['^nvim%.'] = 'cmd',
    },
    msg = { height = 0.3 }, -- popup: hasta 30% de alto
    pager = { height = 0.5 }, -- pager: hasta media pantalla
  },
}
