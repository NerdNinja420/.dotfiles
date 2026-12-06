-- Neovim plugin to browse the file system

-- Rewrite digit runs as `<len><digits>` so a plain string compare orders
-- numbers by value instead of lexically
local function natural_key (path)
  return (path:gsub('0*(%d+)', function (digits) return string.format('%03d%s', #digits, digits) end))
end

local function under (base, path) return path:sub(1, #base + 1) == base .. '/' end

-- :Neotree reveal asks to change the cwd for a file outside it, and a symlink makes one look outside
-- when the buffer and the cwd reach it by different paths. Such a file is revealed where the cwd sees
-- it; given a dir, neo-tree skips a reveal it cannot place instead of asking.
local function reveal ()
  local command = require 'neo-tree.command'
  local file, cwd = vim.api.nvim_buf_get_name(0), vim.fn.getcwd()
  local real, real_cwd = vim.uv.fs_realpath(file), vim.uv.fs_realpath(cwd)
  if not real or not real_cwd or under(cwd, file) or (real == file and real_cwd == cwd) then
    return command.execute { action = 'focus', reveal = true }
  end
  local seen = under(real_cwd, real) and cwd .. real:sub(#real_cwd + 1) or file
  command.execute { action = 'focus', reveal_file = seen, dir = cwd }
end

return {
  'nvim-neo-tree/neo-tree.nvim',
  version = '*',
  dependencies = {
    'nvim-lua/plenary.nvim',
    'nvim-tree/nvim-web-devicons',
    'MunifTanjim/nui.nvim',
  },
  cmd = 'Neotree',
  keys = {
    { '<leader>e', reveal, desc = 'NeoTree reveal' },
  },
  opts = {
    -- event_handlers = { { event = 'file_open_requested', handler = function () vim.cmd 'Neotree close' end } },
    -- Natural (human) ordering: 2.foo before 10.foo
    sort_function = function (a, b)
      if a.type ~= b.type then return a.type < b.type end
      return natural_key(a.path) < natural_key(b.path)
    end,
    filesystem = {
      follow_current_file = {
        enabled = true,
        leave_dirs_open = true,
      },
      filtered_items = {
        visible = false,
        hide_dotfiles = false,
        hide_gitignored = false,
        hide_by_pattern = { '**/.ruff_cache', '**/__pycache__' },
      },
      window = {
        width = 30,
        mappings = {
          ['<leader>e'] = 'close_window',
          ['l'] = 'open',
          ['h'] = 'close_node',
          ['K'] = 'show_file_details',
          ['-'] = 'open_split',
          ['|'] = 'open_vsplit',
          ['Y'] = {
            function (state)
              local node = state.tree:get_node()
              local path = node:get_id()
              vim.fn.setreg('+', path, 'c')
              vim.notify(string.format('Copied Path to Clipboard: "%s"', path), vim.log.levels.INFO)
            end,
            desc = 'Copy Path to Clipboard',
          },
          ['y'] = {
            function (state)
              local node = state.tree:get_node()
              local filename = node.name
              vim.fn.setreg('+', filename, 'c')
              vim.notify(string.format('Copied Name to Clipboard: "%s"', filename), vim.log.levels.INFO)
            end,
          },
        },
      },
    },
  },
}
