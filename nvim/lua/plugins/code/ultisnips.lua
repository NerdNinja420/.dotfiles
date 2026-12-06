-- snippet engine, tex only
local saved_tab = {}

local function map_tab (buf)
  vim.keymap.set('i', '<Tab>', '<C-R>=UltiSnips#ExpandSnippetOrJump()<CR>', { buffer = buf, silent = true })
  vim.keymap.set('s', '<Tab>', '<Esc>:call UltiSnips#ExpandSnippetOrJump()<CR>', { buffer = buf, silent = true })
end

return {
  'SirVer/ultisnips',
  ft = 'tex',
  dependencies = { 'honza/vim-snippets' },
  -- init, not config: plugin/UltiSnips.vim reads these when it is sourced.
  init = function ()
    vim.g.UltiSnipsExpandTrigger = '<tab>'
    vim.g.UltiSnipsJumpForwardTrigger = '<tab>'
    vim.g.UltiSnipsJumpBackwardTrigger = '<s-tab>'
    vim.g.UltiSnipsSnippetDirectories = { os.getenv 'HOME' .. '/.config/nvim/mySnippets' }
    -- Neovim's default <Tab> (vim.snippet jump, used by blink's snippets) before UltiSnips overwrites it.
    for _, mode in ipairs { 'i', 's' } do
      saved_tab[mode] = vim.fn.maparg('<Tab>', mode, false, true)
    end
  end,
  config = function ()
    -- UltiSnips maps <Tab> globally; keep it in tex buffers and give every other buffer the original back.
    for _, mode in ipairs { 'i', 's' } do
      pcall(vim.keymap.del, mode, '<Tab>')
      if not vim.tbl_isempty(saved_tab[mode]) then vim.fn.mapset(mode, false, saved_tab[mode]) end
    end
    vim.api.nvim_create_autocmd('FileType', {
      pattern = 'tex',
      callback = function (args) map_tab(args.buf) end,
    })
    map_tab(0)
  end,
}
