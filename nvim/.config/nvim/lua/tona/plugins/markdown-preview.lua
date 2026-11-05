-- Build hook: debe registrarse antes de vim.pack.add para dispararse en la instalación.
vim.api.nvim_create_autocmd('PackChanged', {
  callback = function(ev)
    local name, kind = ev.data.spec.name, ev.data.kind
    if name ~= 'markdown-preview.nvim' or (kind ~= 'install' and kind ~= 'update') then return end

    -- descarga el servidor precompilado (app/bin); sin él :MarkdownPreview no hace nada
    local result = vim.system({ 'bash', 'install.sh' }, { cwd = vim.fs.joinpath(ev.data.path, 'app') }):wait()
    if result.code ~= 0 then
      local output = (result.stderr ~= '' and result.stderr) or result.stdout or 'No output from build command.'
      vim.notify(('Build failed for %s:\n%s'):format('markdown-preview.nvim', output), vim.log.levels.ERROR)
    end
  end,
})

vim.api.nvim_create_autocmd("FileType", {
  pattern = "markdown",
  callback = function()
    -- 1. Añade el plugin al runtimepath al abrir un buffer markdown
    vim.pack.add({
      "https://github.com/iamcco/markdown-preview.nvim",
    })
  end,
})
