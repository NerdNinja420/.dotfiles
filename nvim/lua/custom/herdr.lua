-- In herdr, what tmux.nvim does in tmux: <C-hjkl> moves between nvim's windows and, at its edge, to the
-- herdr pane beyond; <M-hjkl> resizes nvim's windows, or the herdr pane when nvim has only one.
-- herdr sends these keys here only while nvim is focused (herdr/scripts/vim-aware).
local M = {}

M.active = vim.env.HERDR_PANE_ID ~= nil and vim.env.TMUX == nil

local directions = { h = 'left', j = 'down', k = 'up', l = 'right' }

local function herdr (...) vim.system({ 'herdr', 'pane', ... }, { text = true }) end

function M.setup ()
  local tmux = require 'tmux'
  local resize = { h = tmux.resize_left, j = tmux.resize_bottom, k = tmux.resize_top, l = tmux.resize_right }
  for key, direction in pairs(directions) do
    vim.keymap.set('n', '<C-' .. key .. '>', function ()
      local window = vim.fn.winnr()
      vim.cmd.wincmd(key)
      if vim.fn.winnr() == window then herdr('focus', '--pane', vim.env.HERDR_PANE_ID, '--direction', direction) end
    end, { desc = 'Window or herdr pane ' .. direction })
    vim.keymap.set('n', '<M-' .. key .. '>', function ()
      if vim.fn.winnr '$' > 1 then return resize[key]() end
      herdr('resize', '--pane', vim.env.HERDR_PANE_ID, '--direction', direction)
    end, { desc = 'Resize window or herdr pane ' .. direction })
  end
end

-- The herdr counterpart of the tmux shell pane under nvim (custom/keymaps/mapping.lua): focus the pane
-- below, or split one off there in nvim's directory.
function M.shell_below ()
  local result = vim
    .system({ 'herdr', 'pane', 'neighbor', '--pane', vim.env.HERDR_PANE_ID, '--direction', 'down' }, { text = true })
    :wait()
  local ok, data = pcall(vim.json.decode, result.stdout or '')
  local layout = ok and data.result and data.result.neighbor and data.result.neighbor.layout
  local own, below
  for _, pane in ipairs(layout and layout.panes or {}) do
    if pane.pane_id == vim.env.HERDR_PANE_ID then own = pane.rect end
  end
  for _, pane in ipairs(own and layout.panes or {}) do
    local r = pane.rect
    if r.y >= own.y + own.height and r.x < own.x + own.width and r.x + r.width > own.x then below = pane end
  end
  if below then
    herdr('focus', '--pane', vim.env.HERDR_PANE_ID, '--direction', 'down')
  else
    herdr('split', vim.env.HERDR_PANE_ID, '--direction', 'down', '--cwd', vim.uv.cwd(), '--focus')
  end
end

return M
