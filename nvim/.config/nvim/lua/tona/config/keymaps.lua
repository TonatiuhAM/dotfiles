-- ============================================================
-- KEYMAPS — todos los atajos de teclado del config, por secciones.
-- Excepciones: keymaps buffer-local de ftplugin/markdown.lua y
-- mappings internos configurados en el `setup()` de cada plugin.
-- ============================================================

local M = {}

-- ── General ────────────────────────────────────────────────
vim.keymap.set('n', '<Esc>', '<cmd>nohlsearch<CR>', { desc = 'Clear search highlight' })
vim.keymap.set({ 'n', 'v' }, 'ñ', ':', { noremap = true, desc = 'Abrir línea de comandos' })
vim.keymap.set({ 'n', 'v' }, 'Ñ', ';', { noremap = true, desc = 'Abrir línea de comandos' })
vim.keymap.set('n', '<leader>q', vim.diagnostic.setloclist, { desc = 'Open diagnostic [Q]uickfix list' })

vim.keymap.set('x', 'p', [["_dP]], { desc = 'Paste without yanking' }) -- pega sin sobreescribir el registro
vim.keymap.set('n', 'n', 'nzzzv', { desc = 'Next match (centered)' })
vim.keymap.set('n', 'N', 'Nzzzv', { desc = 'Previous match (centered)' })

vim.keymap.set('n', '<leader>fR', [[:%s/\<<C-r><C-w>\>/<C-r><C-w>/gI<Left><Left><Left>]], { desc = '[F]ind and [r]eplace' })
vim.keymap.set('i', 'jk', '<Esc>', { noremap = true, silent = true, desc = 'Exit insert mode' })

vim.keymap.set('x', '<Tab>', '>gv', { desc = 'Indent selection right' })
vim.keymap.set('x', '<S-Tab>', '<gv', { desc = 'Indent selection left' })

vim.keymap.set('n', '<A-j>', '<cmd>m .+1<cr>==', { desc = 'Mover línea abajo' })
vim.keymap.set('n', '<A-k>', '<cmd>m .-2<cr>==', { desc = 'Mover línea arriba' })
vim.keymap.set('i', '<A-j>', '<esc><cmd>m .+1<cr>==gi', { desc = 'Mover línea abajo' })
vim.keymap.set('i', '<A-k>', '<esc><cmd>m .-2<cr>==gi', { desc = 'Mover línea arriba' })
vim.keymap.set('v', '<A-j>', ":m '>+1<CR>gv=gv", { desc = 'Mover selección abajo' })
vim.keymap.set('v', '<A-k>', ":m '<-2<CR>gv=gv", { desc = 'Mover selección arriba' })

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
vim.keymap.set('n', '<C-l>', '<C-w><C-l>', { desc = 'Move focus to the right window' })
vim.keymap.set('n', '<C-j>', '<C-w><C-j>', { desc = 'Move focus to the lower window' })
vim.keymap.set('n', '<C-k>', '<C-w><C-k>', { desc = 'Move focus to the upper window' })

vim.keymap.set('n', '<C-S-h>', '<C-w>H', { desc = 'Move window to the left' })
vim.keymap.set('n', '<C-S-l>', '<C-w>L', { desc = 'Move window to the right' })
vim.keymap.set('n', '<C-S-j>', '<C-w>J', { desc = 'Move window to the lower' })
vim.keymap.set('n', '<C-S-k>', '<C-w>K', { desc = 'Move window to the upper' })

vim.keymap.set("n", "<S-k>", ":bnext<CR>", { desc = "Buffer siguiente" })
vim.keymap.set("n", "<S-j>", ":bprevious<CR>", { desc = "Buffer anterior" })
vim.keymap.set("n", "<C-b>d", ":bdelete<CR>", { desc = "Delete Buffer" })
vim.keymap.set("n", "<C-b>n", ":enew<CR>", { desc = "New empty buffer" })

-- ── Picker (mini.pick) ─────────────────────────────────────
local function smart_picker()
  local cwd = vim.fn.getcwd()
  local cwd_pattern = '^' .. vim.pesc(cwd) .. '/'
  local seen = {}
  local items = {}

  local function add_item(path)
    if not path or path == '' then return end
    -- Normalizar a ruta relativa si está dentro del cwd
    local rel = path:gsub(cwd_pattern, '')
    -- Verificar si existe el archivo (usando la ruta absoluta o relativa válida)
    local full_path = rel:sub(1, 1) == '/' and rel or (cwd .. '/' .. rel)
    if not seen[rel] and vim.fn.filereadable(full_path) == 1 then
      seen[rel] = true
      table.insert(items, rel)
    end
  end

  for _, buf in ipairs(vim.api.nvim_list_bufs()) do
    if vim.api.nvim_buf_is_loaded(buf) and vim.bo[buf].buflisted then
      local name = vim.api.nvim_buf_get_name(buf)
      add_item(name)
    end
  end

  for _, file in ipairs(vim.v.oldfiles or {}) do
    if file:find(cwd_pattern) then
      add_item(file)
    end
  end

  local fd_cmd = { 'fd', '--type', 'f', '--hidden', '--exclude', '.git' }
  local all_files = vim.fn.systemlist(fd_cmd)
  if vim.v.shell_error == 0 then
    for _, file in ipairs(all_files) do
      add_item(file)
    end
  end

  MiniPick.start({
    source = {
      items = items,
      name = 'Smart Files',
      show = function(buf_id, items_to_show, query)
        MiniPick.default_show(buf_id, items_to_show, query, { show_icons = true })
      end,
    },
  })
end

vim.keymap.set('n', '<C-p>', smart_picker, { desc = 'Buscar archivos' })

vim.keymap.set('n', '<leader>ff', function()
  MiniPick.builtin.cli({
    command = { 'fd', '--type', 'f', '--hidden', '--exclude', '.git' },
  }, {
    source = {
      name = 'Files (hidden)',
    },
  })
end, { desc = '[F]ind [F]iles' })

vim.keymap.set('n', '<leader>fg', function()
  MiniPick.builtin.grep_live()
end, { desc = '[F]ind by [G]rep' })

-- NOTE: DIAGNOSTICS
vim.keymap.set('n', '<leader>fd', function()
  MiniExtra.pickers.diagnostic({ scope = 'all' })
end, { desc = '[F]ind [D]iagnostics' })

vim.keymap.set('n', '<leader>fr', function()
  MiniExtra.pickers.oldfiles()
end, { desc = '[F]ind [R]ecent Files' })

vim.keymap.set('n', '<leader>/', function()
  MiniExtra.pickers.buf_lines({ scope = 'current' })
end, { desc = '[/] Fuzzily search in current buffer' })

vim.keymap.set('n', '<leader>f/', function()
  MiniExtra.pickers.buf_lines({ scope = 'all' })
end, { desc = '[F]ind [/] in Open Files' })

vim.keymap.set('n', '<leader>fn', function()
  local config_dir = vim.fn.stdpath('config')
  local tool = vim.fn.executable('fd') == 1 and 'fd' or 'find'
  local post = tool == 'fd' and { '--follow' } or { '-L' }

  MiniPick.builtin.files(
    { tool = tool, post = post },
    { source = { cwd = config_dir, name = 'Neovim Config' } }
  )
end, { desc = '[F]ind [N]eovim files' })

vim.keymap.set('n', '<leader>fm', function()
  MiniExtra.pickers.marks()
end, { desc = '[F]ind Marks' })

vim.keymap.set('n', '<leader>fb', function() MiniPick.builtin.files() end, { desc = '[F]ind [B]uffers' })

-- ── Pantalla de inicio (mini.starter) ──────────────────────
local function starter_smart_picker()
  local cwd = vim.fn.getcwd()
  local cwd_pattern = '^' .. vim.pesc(cwd) .. '/'
  local seen = {}
  local items = {}

  local function add_item(path)
    if not path or path == '' then return end
    local rel = path:gsub(cwd_pattern, '')
    if not seen[rel] and vim.fn.filereadable(path) == 1 then
      seen[rel] = true
      table.insert(items, rel)
    end
  end

  for _, oldfile in ipairs(vim.v.oldfiles or {}) do
    if oldfile:find(cwd_pattern) then add_item(oldfile) end
  end

  local fd_cmd = { 'fd', '--type', 'f', '--hidden', '--exclude', '.git' }
  local all_files = vim.fn.systemlist(fd_cmd)
  if vim.v.shell_error == 0 then
    for _, file in ipairs(all_files) do
      add_item(file)
    end
  end

  MiniPick.start {
    source = {
      items = items,
      name = 'Smart Files',
      show = function(buf_id, items_to_show, query)
        MiniPick.default_show(buf_id, items_to_show, query, { show_icons = true })
      end,
    },
  }
end

-- Remaps solo para la pantalla de inicio de mini.starter.
-- Se hace en `User MiniStarterOpened` para que sobreescriba los mapas
-- internos que mini.starter aplica al abrir su buffer.
vim.api.nvim_create_autocmd('User', {
  group = vim.api.nvim_create_augroup('mini-starter-keymaps', { clear = true }),
  pattern = 'MiniStarterOpened',
  callback = function()
    local buf = vim.api.nvim_get_current_buf()
    if vim.bo[buf].filetype ~= 'ministarter' then return end

    vim.keymap.set('n', '<C-p>', function()
      MiniStarter.close()
      vim.schedule(starter_smart_picker)
    end, {
      buffer = buf,
      nowait = true,
      silent = true,
      desc = 'Starter: Smart search',
    })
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
  group = vim.api.nvim_create_augroup('telescope-lsp-attach', { clear = true }),
  callback = function(event)
    local buf = event.buf
    vim.keymap.set('n', 'grr', function() MiniExtra.pickers.lsp({ scope = 'references' }) end, { buffer = buf, desc = '[G]oto [R]eferences' })
    vim.keymap.set('n', 'gri', function() MiniExtra.pickers.lsp({ scope = 'implementation' }) end, { buffer = buf, desc = '[G]oto [I]mplementation' })
    vim.keymap.set('n', 'grd', function() MiniExtra.pickers.lsp({ scope = 'definition' }) end, { buffer = buf, desc = '[G]oto [D]efinition' })
    vim.keymap.set('n', 'gO',  function() MiniExtra.pickers.lsp({ scope = 'document_symbol' }) end, { buffer = buf, desc = 'Open Document Symbols' })
    vim.keymap.set('n', 'gW',  function() MiniExtra.pickers.lsp({ scope = 'workspace_symbol' }) end, { buffer = buf, desc = 'Open Workspace Symbols' })
    vim.keymap.set('n', 'grt', function() MiniExtra.pickers.lsp({ scope = 'type_definition' }) end, { buffer = buf, desc = '[G]oto [T]ype Definition' })  end,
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

-- ── Git (mini.extra, lazygit) ──────────────────────────────
vim.keymap.set('n', '<leader>gb', function() MiniExtra.pickers.git_branches() end, { desc = 'Git Branches' })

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
vim.keymap.set('n', '<leader>tb', function() require('dap').toggle_breakpoint() end, { desc = 'Debug: Toggle Breakpoint' })
vim.keymap.set('n', '<leader>B', function() require('dap').set_breakpoint(vim.fn.input 'Breakpoint condition: ') end, { desc = 'Debug: Set Breakpoint' })
vim.keymap.set('n', '<F7>', function() require('dapui').toggle() end, { desc = 'Debug: See last session result.' }) -- ve el output tras una excepción no manejada

-- ── Archivos (oil) ─────────────────────────────────────────
vim.keymap.set('n', '<leader>e', ":Oil --float<CR>", { desc = 'File [E]xplorer (Oil)' })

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
