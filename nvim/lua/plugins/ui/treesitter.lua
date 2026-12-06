return {
  'nvim-treesitter/nvim-treesitter',
  branch = 'main',
  lazy = false,
  build = ':TSUpdate',
  config = function ()
    vim.api.nvim_create_autocmd('User', {
      pattern = 'TSUpdate',
      callback = function()
        require('nvim-treesitter.parsers').riscv = {
          install_info = {
            url = 'https://github.com/omeyenburg/tree-sitter-riscv',
            branch = 'main',
            queries = 'queries',
          },
        }
      end,
    })
    vim.treesitter.language.register('riscv', { 'asm', 'vmasm' })

    require('nvim-treesitter').install {
      'bash', 'c', 'cpp', 'diff', 'html',
      'lua', 'luadoc', 'markdown', 'markdown_inline',
      'query', 'vim', 'vimdoc', 'rust', 'latex', 'riscv',
    }
    -- Filetypes whose indent script needs the regex syntax engine (which treesitter
    -- highlighting turns off): python.vim asks synID() whether a bracket sits in a
    -- string/comment, so `foo("(")` leaves every later line "inside parens".
    local ts_indent = { python = true }

    vim.api.nvim_create_autocmd('FileType', {
      callback = function(ev)
        local lang = vim.treesitter.language.get_lang(ev.match)
        if lang and vim.list_contains(require('nvim-treesitter.config').get_available(), lang) then
          pcall(require('nvim-treesitter').install, { lang })
          pcall(vim.treesitter.start)
          if ts_indent[ev.match] then vim.bo[ev.buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()" end
        end
      end,
    })
  end,
}
