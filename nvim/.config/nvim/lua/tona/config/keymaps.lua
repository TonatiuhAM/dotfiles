-- ============================================================
-- KEYMAPS — todos los atajos de teclado del config, por secciones.
-- Excepciones: keymaps buffer-local de ftplugin/markdown.lua y
-- mappings internos configurados en el `setup()` de cada plugin.
-- ============================================================

local M = {}

-- ── General ────────────────────────────────────────────────
vim.keymap.set('n', '<Esc>', '<cmd>nohlsearch<CR>', { desc = 'Clear search highlight' })
vim.keymap.set({ 'n', 'v' }, 'ñ', ':', { noremap = true, desc = 'Abrir línea de comandos' })
vim.keymap.set({ 'n', 'v' }, 'Ñ', ';', { noremap = true, desc = 'Repetir último f/t (;)' })
vim.keymap.set('n', '<leader>q', vim.diagnostic.setloclist, { desc = 'Open diagnostic [Q]uickfix list' })

vim.keymap.set('x', 'p', [["_dP]], { desc = 'Paste without yanking' }) -- pega sin sobreescribir el registro
vim.keymap.set('n', 'n', 'nzzzv', { desc = 'Next match (centered)' })
vim.keymap.set('n', 'N', 'Nzzzv', { desc = 'Previous match (centered)' })

vim.keymap.set({ 'n', 'x' }, '+', '<C-a>', { desc = 'Incrementar número' })
vim.keymap.set({ 'n', 'x' }, '-', '<C-x>', { desc = 'Decrementar número' })

-- Sin tocar registros: lo borrado va al black hole ("_), el paste usa el último yank ("0).
vim.keymap.set({ 'n', 'x' }, 'x', '"_x', { desc = 'Borrar carácter sin copiar' })
vim.keymap.set({ 'n', 'x' }, '<leader>d', '"_d', { desc = 'Delete sin copiar' })
vim.keymap.set({ 'n', 'x' }, '<leader>c', '"_c', { desc = 'Change sin copiar' })
vim.keymap.set({ 'n', 'x' }, '<leader>p', '"0p', { desc = 'Paste del último yank' })

vim.keymap.set('n', '<leader>fR', [[:%s/\<<C-r><C-w>\>/<C-r><C-w>/gI<Left><Left><Left>]], { desc = '[F]ind and [r]eplace' })
vim.keymap.set('i', 'jk', '<Esc>', { noremap = true, silent = true, desc = 'Exit insert mode' })

vim.keymap.set('x', '<Tab>', '>gv', { desc = 'Indent selection right' })
vim.keymap.set('x', '<S-Tab>', '<gv', { desc = 'Indent selection left' })

vim.keymap.set('n', '<A-j>', '<cmd>silent! m .+1<cr>==', { desc = 'Mover línea abajo' })
vim.keymap.set('n', '<A-k>', '<cmd>silent! m .-2<cr>==', { desc = 'Mover línea arriba' })
vim.keymap.set('i', '<A-j>', '<esc><cmd>silent! m .+1<cr>==gi', { desc = 'Mover línea abajo' })
vim.keymap.set('i', '<A-k>', '<esc><cmd>silent! m .-2<cr>==gi', { desc = 'Mover línea arriba' })
-- Mover la selección sin pasar por `:` (con ui2 + tiny-cmdline, el cmdline
-- parpadea al mantener la tecla) y sin mensajes que abran el pager.
local function move_selection(dir)
  local s, e = vim.fn.line('v'), vim.fn.line('.')
  if s > e then s, e = e, s end
  if (dir > 0 and e >= vim.fn.line('$')) or (dir < 0 and s <= 1) then return end
  vim.cmd('normal! \27') -- sale de visual y fija las marcas '< y '>
  vim.cmd(('silent %d,%dmove %d'):format(s, e, dir > 0 and e + 1 or s - 2))
  vim.cmd('silent normal! gv=')
  vim.cmd('normal! gv')
end
vim.keymap.set('x', '<A-j>', function() move_selection(1) end, { desc = 'Mover selección abajo' })
vim.keymap.set('x', '<A-k>', function() move_selection(-1) end, { desc = 'Mover selección arriba' })

vim.keymap.set('n', '<C-n>', function() MiniNotify.show_history() end, { desc = '[N]otification [H]istory' })

vim.keymap.set('n', '<leader><Space>', function()
  local current_file = vim.api.nvim_buf_get_name(0)
  local dir = current_file ~= '' and vim.fn.fnamemodify(current_file, ':p:h') or vim.fn.getcwd()

  if not (vim.env.TMUX and vim.env.TMUX ~= '') then
    vim.notify('No estas dentro de una sesion tmux.', vim.log.levels.WARN)
    return
  end

  local out = vim.fn.system({ 'tmux', 'new-window', '-c', dir })
  if vim.v.shell_error ~= 0 then
    vim.notify('No pude crear la nueva window en tmux: ' .. out, vim.log.levels.ERROR)
  end
end, { silent = true, desc = 'Nueva window tmux en directorio del archivo' })

vim.keymap.set('n', '<leader>ud', function()
  vim.diagnostic.enable(not vim.diagnostic.is_enabled())
end, { desc = 'Toggle Diagnostics' })

vim.keymap.set('n', '<leader>uc', function()
  local current = vim.wo.conceallevel
  vim.wo.conceallevel = current > 0 and 0 or 2
  vim.notify('conceallevel: ' .. vim.wo.conceallevel)
end, { desc = 'Toggle Conceallevel' })

-- ── Ventanas y buffers ─────────────────────────────────────
vim.keymap.set('n', '<C-h>', '<C-w><C-h>', { desc = 'Move focus to the left window' })
-- <C-l> también es el atajo nativo (0.13) para quitar los multicursores: si hay
-- alguno en el buffer los borra; si no, cambia a la ventana derecha.
local mcursor_ns = vim.api.nvim_create_namespace 'nvim.multicursor'
vim.keymap.set('n', '<C-l>', function()
  if #vim.api.nvim_buf_get_extmarks(0, mcursor_ns, 0, -1, { limit = 1 }) > 0 then
    vim.api.nvim_buf_clear_namespace(0, mcursor_ns, 0, -1)
  else
    vim.cmd.wincmd 'l'
  end
end, { desc = 'Quitar multicursores / ventana derecha' })
vim.keymap.set('n', '<C-j>', '<C-w><C-j>', { desc = 'Move focus to the lower window' })
vim.keymap.set('n', '<C-k>', '<C-w><C-k>', { desc = 'Move focus to the upper window' })

vim.keymap.set('n', 'ss', '<cmd>split<CR>', { desc = 'Split horizontal (abajo)' })
vim.keymap.set('n', 'sv', '<cmd>vsplit<CR>', { desc = 'Split vertical (derecha)' })

vim.keymap.set('n', '<C-S-h>', '<C-w>H', { desc = 'Move window to the left' })
vim.keymap.set('n', '<C-S-l>', '<C-w>L', { desc = 'Move window to the right' })
vim.keymap.set('n', '<C-S-j>', '<C-w>J', { desc = 'Move window to the lower' })
vim.keymap.set('n', '<C-S-k>', '<C-w>K', { desc = 'Move window to the upper' })

-- NOTE: <Tab> en normal es lo mismo que <C-i> (avanzar en el jumplist) salvo en
-- terminales que los distinguen (kitty sí). Por eso <C-i> sigue funcionando en kitty.
vim.keymap.set('n', '<Tab>', '<cmd>bnext<CR>', { desc = 'Buffer siguiente' })
vim.keymap.set('n', '<S-Tab>', '<cmd>bprevious<CR>', { desc = 'Buffer anterior' })
-- Cierra solo el buffer (no Neovim); con `confirm` pregunta si hay cambios sin guardar.
vim.keymap.set('n', '<leader>bd', '<cmd>bdelete<CR>', { desc = '[B]uffer [D]elete' })
vim.keymap.set({ 'n', 'x' }, '<C-b>', '<Nop>', { desc = 'Desactivado (página arriba)' })

-- ── Picker (snacks.picker) ─────────────────────────────────
-- Solo los básicos, cada uno con dos atajos: `;<letra>` y `<leader>f<letra>`.
-- `files` y `grep` incluyen ocultos (ver tona/plugins/snacks.lua).
local function map_picker(short, long, fn, desc)
  vim.keymap.set('n', short, fn, { desc = desc })
  vim.keymap.set('n', long, fn, { desc = desc })
end

map_picker(';f', '<leader>ff', function() Snacks.picker.files() end, '[F]ind [F]iles')
map_picker(';g', '<leader>fg', function() Snacks.picker.grep() end, '[F]ind by [G]rep (live, con ocultos)')
map_picker('//', '<leader>fb', function() Snacks.picker.buffers() end, '[F]ind [B]uffers abiertos')
map_picker(';d', '<leader>fd', function() Snacks.picker.diagnostics() end, '[F]ind [D]iagnostics')
map_picker(';n', '<leader>fn', function() MiniNotify.show_history() end, '[F]ind [N]otification history')

-- Notas por tag: lista los #tags de ~/Documents/notas y luego grep de las notas con el elegido.
local notes_dir = vim.fn.expand '~/Documents/notas/'

local function pick_notes_by_tag()
  local output = vim.fn.systemlist {
    'rg', '-P', '--no-filename', '--only-matching', '--no-heading',
    '-e', '(?<=^|\\s)#[a-zA-Z][\\w-]*',
    notes_dir,
  }
  if vim.v.shell_error ~= 0 or #output == 0 then
    vim.notify('No se encontraron etiquetas válidas en ' .. notes_dir, vim.log.levels.WARN)
    return
  end

  local seen, items = {}, {}
  for _, raw_tag in ipairs(output) do
    local tag = vim.trim(raw_tag)
    local is_hex_color = tag:match '^#[0-9a-fA-F]+$' and (#tag == 4 or #tag == 7 or #tag == 9)
    if not is_hex_color and not seen[tag] then
      seen[tag] = true
      table.insert(items, { text = tag })
    end
  end
  table.sort(items, function(a, b) return a.text < b.text end)

  Snacks.picker.pick {
    title = 'Etiquetas de Notas',
    items = items,
    format = 'text',
    layout = { preset = 'select' },
    confirm = function(picker, item)
      picker:close()
      if not item then return end
      Snacks.picker.grep { title = 'Notas con: ' .. item.text, cwd = notes_dir, search = item.text, regex = false, live = false }
    end,
  }
end

map_picker(';t', '<leader>ft', pick_notes_by_tag, '[F]ind notes by [T]ag')

-- ── Pantalla de inicio (mini.starter) ──────────────────────
-- Remaps solo para la pantalla de inicio de mini.starter.
-- Se hace en `User MiniStarterOpened` para que sobreescriba los mapas
-- internos que mini.starter aplica al abrir su buffer.
vim.api.nvim_create_autocmd('User', {
  group = vim.api.nvim_create_augroup('mini-starter-keymaps', { clear = true }),
  pattern = 'MiniStarterOpened',
  callback = function()
    local buf = vim.api.nvim_get_current_buf()
    if vim.bo[buf].filetype ~= 'ministarter' then return end

    vim.keymap.set('n', '<C-S-n>', function() MiniStarter.update_current_item 'prev' end, {
      buffer = buf,
      nowait = true,
      silent = true,
      desc = 'Starter: Previous item',
    })
  end,
})

-- ── LSP ────────────────────────────────────────────────────
-- Pickers LSP: si cambias de picker plugin, aquí es donde se actualiza.
vim.api.nvim_create_autocmd('LspAttach', {
  group = vim.api.nvim_create_augroup('picker-lsp-attach', { clear = true }),
  callback = function(event)
    local buf = event.buf
    vim.keymap.set('n', 'grr', function() Snacks.picker.lsp_references() end, { buffer = buf, desc = '[G]oto [R]eferences' })
    vim.keymap.set('n', 'gri', function() Snacks.picker.lsp_implementations() end, { buffer = buf, desc = '[G]oto [I]mplementation' })
    vim.keymap.set('n', 'grd', function() Snacks.picker.lsp_definitions() end, { buffer = buf, desc = '[G]oto [D]efinition' })
    vim.keymap.set('n', 'gO', function() Snacks.picker.lsp_symbols() end, { buffer = buf, desc = 'Open Document Symbols' })
    vim.keymap.set('n', 'gW', function() Snacks.picker.lsp_workspace_symbols() end, { buffer = buf, desc = 'Open Workspace Symbols' })
    vim.keymap.set('n', 'grt', function() Snacks.picker.lsp_type_definitions() end, { buffer = buf, desc = '[G]oto [T]ype Definition' })
  end,
})

vim.api.nvim_create_autocmd('LspAttach', {
  group = vim.api.nvim_create_augroup('keymaps-lsp-attach', { clear = true }),
  callback = function(event)
    local function map(keys, func, desc, mode)
      vim.keymap.set(mode or 'n', keys, func, { buffer = event.buf, desc = 'LSP: ' .. desc })
    end

    map('grn', vim.lsp.buf.rename, '[R]e[n]ame')
    map('gra', vim.lsp.buf.code_action, '[G]oto Code [A]ction', { 'n', 'x' })
    map('grD', vim.lsp.buf.declaration, '[G]oto [D]eclaration') -- WARN: Declaration, no Definition

    local client = vim.lsp.get_client_by_id(event.data.client_id)
    if client and client:supports_method('textDocument/inlayHint', event.buf) then
      map('<leader>th', function() vim.lsp.inlay_hint.enable(not vim.lsp.inlay_hint.is_enabled { bufnr = event.buf }) end, '[T]oggle Inlay [H]ints')
    end
  end,
})

-- ── Git (gitsigns) ─────────────────────────────────────────
-- Lo llama el `on_attach` de tona/plugins/gitsigns.lua: son locales al buffer.
function M.gitsigns_on_attach(bufnr)
  local gitsigns = require 'gitsigns'

  local function map(mode, l, r, opts)
    opts = opts or {}
    opts.buffer = bufnr
    vim.keymap.set(mode, l, r, opts)
  end

  -- Navigation
  map('n', ']c', function()
    if vim.wo.diff then
      vim.cmd.normal { ']c', bang = true }
    else
      gitsigns.nav_hunk 'next'
    end
  end, { desc = 'Jump to next git [c]hange' })

  map('n', '[c', function()
    if vim.wo.diff then
      vim.cmd.normal { '[c', bang = true }
    else
      gitsigns.nav_hunk 'prev'
    end
  end, { desc = 'Jump to previous git [c]hange' })

  -- Actions
  map('v', '<leader>hs', function() gitsigns.stage_hunk { vim.fn.line '.', vim.fn.line 'v' } end, { desc = 'git [s]tage hunk' })
  map('v', '<leader>hr', function() gitsigns.reset_hunk { vim.fn.line '.', vim.fn.line 'v' } end, { desc = 'git [r]eset hunk' })
  map('n', '<leader>hs', gitsigns.stage_hunk, { desc = 'git [s]tage hunk' })
  map('n', '<leader>hr', gitsigns.reset_hunk, { desc = 'git [r]eset hunk' })
  map('n', '<leader>hS', gitsigns.stage_buffer, { desc = 'git [S]tage buffer' })
  map('n', '<leader>hR', gitsigns.reset_buffer, { desc = 'git [R]eset buffer' })
  map('n', '<leader>hp', gitsigns.preview_hunk, { desc = 'git [p]review hunk' })
  map('n', '<leader>hi', gitsigns.preview_hunk_inline, { desc = 'git preview hunk [i]nline' })
  map('n', '<leader>hb', function() gitsigns.blame_line { full = true } end, { desc = 'git [b]lame line' })
  map('n', '<leader>hd', gitsigns.diffthis, { desc = 'git [d]iff against index' })
  map('n', '<leader>hD', function() gitsigns.diffthis '@' end, { desc = 'git [D]iff against last commit' })
  map('n', '<leader>hQ', function() gitsigns.setqflist 'all' end, { desc = 'git hunk [Q]uickfix list (all files in repo)' })
  map('n', '<leader>hq', gitsigns.setqflist, { desc = 'git hunk [q]uickfix list (all changes in this file)' })

  -- Toggles
  map('n', '<leader>tb', gitsigns.toggle_current_line_blame, { desc = '[T]oggle git show [b]lame line' })
  map('n', '<leader>tw', gitsigns.toggle_word_diff, { desc = '[T]oggle git intra-line [w]ord diff' })

  -- Text object
  map({ 'o', 'x' }, 'ih', gitsigns.select_hunk, { desc = 'git select [h]unk' })
end

-- ── Git (lazygit) ─────────────────────────────────────────

local function open_lazygit()
  -- Dimensiones: 90% del ancho y alto de la pantalla
  local width = math.floor(vim.o.columns * 0.9)
  local height = math.floor(vim.o.lines * 0.9)
  local row = math.floor((vim.o.lines - height) / 2)
  local col = math.floor((vim.o.columns - width) / 2)

  -- Crear buffer no listado y ventana flotante
  local buf = vim.api.nvim_create_buf(false, true)
  local win = vim.api.nvim_open_win(buf, true, {
    relative = 'editor',
    width = width,
    height = height,
    row = row,
    col = col,
    style = 'minimal',
    border = 'rounded',
  })

  -- Lanzar lazygit dentro de la terminal
  vim.fn.termopen('lazygit', {
    on_exit = function()
      if vim.api.nvim_win_is_valid(win) then
        vim.api.nvim_win_close(win, true)
      end
      if vim.api.nvim_buf_is_valid(buf) then
        vim.api.nvim_buf_delete(buf, { force = true })
      end
    end,
  })

  -- Entrar en modo inserción directamente para interactuar con lazygit
  vim.cmd('startinsert')
end

vim.keymap.set('n', '<leader>gg', open_lazygit, { desc = 'Lazygit' })

-- ── DAP ────────────────────────────────────────────────────
vim.keymap.set('n', '<F5>', function() require('dap').continue() end, { desc = 'Debug: Start/Continue' })
vim.keymap.set('n', '<F1>', function() require('dap').step_into() end, { desc = 'Debug: Step Into' })
vim.keymap.set('n', '<F2>', function() require('dap').step_over() end, { desc = 'Debug: Step Over' })
vim.keymap.set('n', '<F3>', function() require('dap').step_out() end, { desc = 'Debug: Step Out' })
vim.keymap.set('n', '<F9>', function() require('dap').toggle_breakpoint() end, { desc = 'Debug: Toggle Breakpoint' })
vim.keymap.set('n', '<leader>B', function() require('dap').set_breakpoint(vim.fn.input 'Breakpoint condition: ') end, { desc = 'Debug: Set Breakpoint' })
vim.keymap.set('n', '<F7>', function() require('dapui').toggle() end, { desc = 'Debug: See last session result.' }) -- ve el output tras una excepción no manejada

-- ── Archivos (netrw) ───────────────────────────────────────
-- Abre netrw a la izquierda en el directorio del archivo actual (o el cwd); si ya está abierto, lo cierra.
vim.keymap.set('n', '<leader>e', function()
  local lex = vim.t.netrw_lexbufnr
  if lex and vim.fn.bufwinnr(lex) > 0 then return vim.cmd 'Lexplore' end
  local file = vim.api.nvim_buf_get_name(0)
  local dir = (vim.bo.buftype == '' and file ~= '') and vim.fn.fnamemodify(file, ':p:h') or vim.fn.getcwd()
  local last = vim.fn.bufnr '$'
  vim.cmd('Lexplore ' .. vim.fn.fnameescape(dir))
  -- :Lexplore crea un buffer vacío para su ventana y netrw lo cambia por el árbol;
  -- ese [No Name] queda oculto y listado, así que se borra.
  for buf = last + 1, vim.fn.bufnr '$' do
    if vim.fn.bufexists(buf) == 1 and vim.api.nvim_buf_get_name(buf) == '' and vim.fn.bufwinnr(buf) == -1 then
      vim.api.nvim_buf_delete(buf, { force = false })
    end
  end
end, { desc = 'File [E]xplorer (netrw, toggle)' })

-- ── Formato (conform) ──────────────────────────────────────
vim.keymap.set({ 'n', 'v' }, '<leader>F', function() require('conform').format { async = true } end, { desc = '[F]ormat buffer' })

-- ── Scroll (neoscroll) ─────────────────────────────────────
local neoscroll_keys = {
  ['<C-u>'] = function() require('neoscroll').ctrl_u { duration = 250, post_hook = function() vim.cmd 'normal! zz' end } end,
  ['<C-d>'] = function() require('neoscroll').ctrl_d { duration = 250, post_hook = function() vim.cmd 'normal! zz' end } end,
  ['<C-f>'] = function() require('neoscroll').ctrl_f { duration = 350, post_hook = function() vim.cmd 'normal! zz' end } end,
}
for key, func in pairs(neoscroll_keys) do
  vim.keymap.set({ 'n', 'v', 'x' }, key, func, { desc = 'Scroll suave centrado' })
end

-- ── Comandos (vim.pack) ────────────────────────────────────
-- Función para limpiar los plugins no utilizados
local function pack_clean()
  local active_plugins = {}
  local unused_plugins = {}

  for _, plugin in ipairs(vim.pack.get()) do
    active_plugins[plugin.spec.name] = plugin.active
  end

  for _, plugin in ipairs(vim.pack.get()) do
    if not active_plugins[plugin.spec.name] then
      table.insert(unused_plugins, plugin.spec.name)
    end
  end

  if #unused_plugins == 0 then
    print("No unused plugins.")
    return
  end

  -- Preguntar uno por uno
  for _, name in ipairs(unused_plugins) do
    local msg = string.format("Remove unused plugin '%s'?", name)
    local choice = vim.fn.confirm(msg, "&Yes\n&No\n&Cancel", 2)

    if choice == 1 then
      vim.pack.del({ name })
      print("Removed: " .. name)
    elseif choice == 3 then
      print("Cleanup cancelled.")
      break
    end
  end
end

vim.api.nvim_create_user_command('PackClean', pack_clean, {
  desc = 'Limpiar plugins en desuso',
})

return M
