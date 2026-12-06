-- Autoformat

-- Prettier only looks for a config in the file's own directories, so ~/.config/prettier never
-- applies by itself; pass it to files whose project has no config of its own. (Biome needs no
-- such help: it falls back to ~/.config/biome/biome.json.)
local prettier_configs = {
  '.prettierrc',
  '.prettierrc.json',
  '.prettierrc.json5',
  '.prettierrc.yaml',
  '.prettierrc.yml',
  '.prettierrc.toml',
  '.prettierrc.js',
  '.prettierrc.cjs',
  '.prettierrc.mjs',
  '.prettierrc.ts',
  'prettier.config.js',
  'prettier.config.cjs',
  'prettier.config.mjs',
  'prettier.config.ts',
}
local function global_prettierrc (_, ctx)
  if vim.fs.find(prettier_configs, { upward = true, path = ctx.dirname })[1] then return {} end
  return { '--config', vim.fn.expand '~/.config/prettier/.prettierrc' }
end

return {
  'stevearc/conform.nvim',
  dependencies = { 'folke/noice.nvim' },
  cmd = { 'ConformInfo' },
  keys = {
    {
      '<leader>f',
      function ()
        local conform = require 'conform'
        local names = vim.tbl_map(
          function (f) return f.name:sub(1, 1):upper() .. f.name:sub(2) end,
          conform.list_formatters_to_run(0)
        )
        if #names == 0 then
          vim.notify(string.format('No formatter for filetype "%s"', vim.bo.filetype), vim.log.levels.ERROR)
          return
        end
        local file = vim.fn.expand '%:t'
        -- Errors are already reported by notify_on_error.
        conform.format({ async = true }, function (err)
          if err then return end
          -- echo rather than vim.notify: only echo chunks keep their highlights through noice, which
          -- routes this to the notify view.
          local chunks = {}
          for i, name in ipairs(names) do
            if i > 1 then table.insert(chunks, { ', ' }) end
            table.insert(chunks, { name, 'Special' })
          end
          table.insert(chunks, { ' Formatted Successfully: ' })
          table.insert(chunks, { file, 'Directory' })
          vim.api.nvim_echo(chunks, true, {})
        end)
      end,
      mode = 'n',
      desc = '[F]ormat buffer',
    },
  },
  opts = {
    lsp_format = 'never',
    notify_on_error = true,
    format_on_save = false,
    formatters_by_ft = {
      rust = { 'rustfmt' },
      python = { 'ruff_fix', 'ruff_format', 'ruff_organize_imports' },
      javascript = { 'prettier' },
      css = { 'prettier' },
      lua = { 'stylua' },
      c = { 'clang-format' },
      cpp = { 'clang-format' },
      json = { 'prettier' },
      tex = { 'tex-fmt' },
      java = { 'astyle' },
      kotlin = { 'ktlint' },
      typescript = { 'biome', 'biome-check', 'biome-organize-imports' },
      typescriptreact = { 'biome', 'biome-check', 'biome-organize-imports' },
      html = { 'biome' },
      markdown = { 'prettierd' },
      toml = { 'tombi' },
      asm = { 'trim_whitespace', 'trim_newlines' },
    },
    formatters = {
      ruff_format = { append_args = { '--line-length=110' } },
      prettier = { append_args = global_prettierrc },
      rustfmt = { append_args = { '--config', 'max_width=120' } },
      stylua = { append_args = { '--collapse-simple-statement', 'always' } },
      astyle = {
        append_args = {
          '--style=java',
          '--squeeze-ws',
          '--indent-switches',
          '--indent-cases',
          '--suffix=none',
          '--indent-after-parens',
          '--indent-continuation=1',
        },
      },
      ['tex-fmt'] = { append_args = { '--config', '/home/nerdninja420/.config/LaTeX/tex-fmt.toml' } },
    },
  },
}
