return {
  'folke/flash.nvim',
  event = 'BufReadPre',
  branch = 'main',
  ---@type Flash.Config
  opts = {},
  config = function (_, opts)
    require('flash').setup(opts)

    -- Flash's f/F/t/T/;/, break the built-in multicursor: each cursor replays them wrong, and zq
    -- cannot take Lua mappings. With cursors (or in zq) they fall back to the built-in keys.
    local mc_ns = vim.api.nvim_create_namespace 'nvim.multicursor'
    for _, key in ipairs { 'f', 'F', 't', 'T', ';', ',' } do
      for _, mode in ipairs { 'n', 'x', 'o' } do
        local flash = vim.fn.maparg(key, mode, false, true)
        if flash.callback then
          local plug = '<Plug>(flash-char-' .. key .. ')'
          vim.keymap.set(mode, plug, flash.callback)
          vim.keymap.set(mode, key, function ()
            local mc = vim.v.operator == 'zq' or #vim.api.nvim_buf_get_extmarks(0, mc_ns, 0, -1, { limit = 1 }) > 0
            -- A rhs starting with its own lhs is not remapped, so this is the built-in key.
            return mc and key or plug
          end, { expr = true, remap = true, desc = flash.desc })
        end
      end
    end
  end,
  keys = {
    { 's', mode = { 'n', 'x', 'o' }, function () require('flash').jump() end, desc = 'Flash' },
    { 'S', mode = { 'n', 'x', 'o' }, function () require('flash').treesitter() end, desc = 'Flash Treesitter' },
    { 'r', mode = 'o', function () require('flash').remote() end, desc = 'Remote Flash' },
    { 'R', mode = { 'o', 'x' }, function () require('flash').treesitter_search() end, desc = 'Treesitter Search' },
    { '<c-s>', mode = { 'c' }, function () require('flash').toggle() end, desc = 'Toggle Flash Search' },
  },
}
