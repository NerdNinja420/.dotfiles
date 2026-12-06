-- Treesitter text objects: vaf selects a function, ]F jumps to its end, etc.
-- Python has no brackets for % to match, so these are the block-aware moves.
return {
  'nvim-treesitter/nvim-treesitter-textobjects',
  branch = 'main',
  event = 'VeryLazy',
  dependencies = { 'nvim-treesitter/nvim-treesitter' },
  config = function ()
    require('nvim-treesitter-textobjects').setup {
      select = { lookahead = true },
      move = { set_jumps = true },
    }

    local select = require 'nvim-treesitter-textobjects.select'
    local move = require 'nvim-treesitter-textobjects.move'

    -- 'k' (klass) rather than 'c': ac/ic are already the {} text objects
    local objects = {
      { 'af', '@function.outer', 'around function' },
      { 'if', '@function.inner', 'inside function' },
      { 'ak', '@class.outer', 'around class' },
      { 'ik', '@class.inner', 'inside class' },
      { 'aa', '@parameter.outer', 'around argument' },
      { 'ia', '@parameter.inner', 'inside argument' },
    }
    for _, o in ipairs(objects) do
      vim.keymap.set({ 'x', 'o' }, o[1], function () select.select_textobject(o[2], 'textobjects') end, { desc = o[3] })
    end

    local moves = {
      { ']f', move.goto_next_start, '@function.outer', 'Next function start' },
      { ']F', move.goto_next_end, '@function.outer', 'Next function end' },
      { '[f', move.goto_previous_start, '@function.outer', 'Previous function start' },
      { '[F', move.goto_previous_end, '@function.outer', 'Previous function end' },
      { ']k', move.goto_next_start, '@class.outer', 'Next class start' },
      { ']K', move.goto_next_end, '@class.outer', 'Next class end' },
      { '[k', move.goto_previous_start, '@class.outer', 'Previous class start' },
      { '[K', move.goto_previous_end, '@class.outer', 'Previous class end' },
    }
    for _, m in ipairs(moves) do
      vim.keymap.set({ 'n', 'x', 'o' }, m[1], function () m[2](m[3], 'textobjects') end, { desc = m[4] })
    end
  end,
}
