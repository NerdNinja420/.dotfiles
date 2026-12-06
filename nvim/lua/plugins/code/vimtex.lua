-- helper for writin latex
return {
  'lervag/vimtex',
  -- Not lazy: inverse search runs :VimtexInverseSearch in a fresh nvim with no tex buffer.
  lazy = false,
  -- tag = 'v2.15',
  version = '*',
  init = function ()
    vim.g.vimtex_format_enabled = 0
    vim.g.vimtex_compiler_method = 'latexmk'
    vim.g.vimtex_compiler_latexmk_engines = { _ = '-lualatex' }
    vim.g.vimtex_compiler_latexmk = {
      aux_dir = './aux',
      callback = 1,
      continuous = 1,
      options = { '-silent', '-synctex=1', '-interaction=nonstopmode' },
    }
    vim.g.vimtex_view_method = 'zathura_simple'
    vim.g.tex_flavor = 'latex'
    -- vim.opt.conceallevel = 1
    vim.g.vimtex_quickfix_mode = 0
    vim.g.vimtex_doc_confirm_single = false
    vim.g.vimtex_mappings_prefix = '<leader>v'

    -- keymap related to opening inkscape in tex files
  end,
}
