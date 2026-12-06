-- Tab management
vim.keymap.set('n', '<leader>tn', '<cmd>tabnew<CR>', { noremap = true, silent = true, desc = '[T]ab [N]ew' })
vim.keymap.set('n', '<leader>tp', '<cmd>tabnext +<CR>', { noremap = true, silent = true, desc = '[T]ab Next' })
vim.keymap.set('n', '<leader>tP', '<cmd>tabnext -<CR>', { noremap = true, silent = true, desc = '[T]ab [P]revious' })
vim.keymap.set('n', '<leader>tc', '<cmd>tabclose<CR>', { noremap = true, silent = true, desc = '[T]ab [C]lose' })

-- Navigation
vim.keymap.set('n', 'G', 'Gzz', { noremap = true, silent = true })
vim.keymap.set({ 'n', 'v' }, '\\', 'zt', { noremap = true, desc = 'Top this line' })

-- Saving and exiting
vim.keymap.set('n', '<leader>W', function ()
  local dap = require 'dap'
  dap.clear_breakpoints()
  if dap.session() then
    dap.terminate()
    vim.defer_fn(function () vim.cmd 'wqa' end, 100)
  else
    vim.cmd 'wqa'
  end
end, { noremap = true, desc = '[Q]uit all' })

vim.keymap.set('n', '<leader>w', function () vim.cmd 'wqa' end, { noremap = true, desc = '[W]rite all and Exit' })
vim.keymap.set('n', '<leader>z', function () vim.cmd [[wa]] end, { noremap = true, desc = '[S]ave [A]ll' })
vim.keymap.set('n', '<leader>;', function ()
  if vim.bo.buftype == '' or vim.bo.buftype == 'acwrite' then vim.cmd [[w]] end
  -- local elipmoc = package.loaded.elipmoc
  -- if elipmoc and elipmoc.compile.is_open() then elipmoc.compile.compile() end
end, { noremap = true, desc = '[S]ave buffer' })

-- Normal mode mappings
vim.keymap.set('n', 'ygg', 'ggyG', { noremap = true, silent = true, desc = 'Yank entire file' })
vim.keymap.set('n', 'dgg', 'ggdG', { noremap = true, silent = true, desc = 'Delete entire file' })
vim.keymap.set('n', 'cgg', 'ggcG', { noremap = true, silent = true, desc = 'Change entire file' })

vim.keymap.set('t', '<Esc><Esc>', '<C-\\><C-n>', { desc = 'Exit terminal mode' })

-- Focus the tmux shell pane below nvim, opening one if there is none. The pane
-- is found by a tmux user option rather than its index, so it keeps its identity
-- as the layout changes around it.
vim.keymap.set('n', '-', function ()
  local herdr = require 'custom.herdr'
  if herdr.active then return herdr.shell_below() end
  if not vim.env.TMUX then return end
  local pane =
    vim.trim(vim.fn.system "tmux list-panes -F '#{pane_index} #{@nvim-shell}' | awk '$2 == \"1\" {print $1; exit}'")
  if pane ~= '' then
    vim.fn.system('tmux select-pane -t :.' .. pane)
  else
    vim.fn.system(
      string.format(
        'tmux split-window -v -l 30%% -c %s \\; set-option -p @nvim-shell 1',
        vim.fn.shellescape(vim.uv.cwd())
      )
    )
  end
end, { noremap = true, desc = '[T]mux horizontal pane' })

-- Text objects (operator-pending + visual)
local textobjects = {
  { 'q', '"', '"' },
  { 'z', "'", "'" },
  { 'e', '`', '`' },
  { 'r', '[', '[]' },
  { 'c', '{', '{}' },
  { 'd', '$', '$' },
}
for _, obj in ipairs(textobjects) do
  local key, char, label = obj[1], obj[2], obj[3]
  vim.keymap.set({ 'o', 'v' }, 'a' .. key, 'a' .. char, { noremap = true, silent = true, desc = 'around ' .. label })
  vim.keymap.set({ 'o', 'v' }, 'i' .. key, 'i' .. char, { noremap = true, silent = true, desc = 'inside ' .. label })
end

-- Reboot log (~/documents/reboot/bin): open today's day file, or add an urge entry to it
local reboot_bin = vim.fn.expand '~/documents/reboot/bin/'
local function reboot_run (script)
  local res = vim.system({ reboot_bin .. script }, { text = true }):wait()
  if res.code ~= 0 then
    vim.notify(script .. ': ' .. vim.trim(res.stderr), vim.log.levels.ERROR)
    return nil
  end
  return vim.trim(res.stdout)
end

vim.keymap.set('n', '<leader>md', function ()
  local file = reboot_run 'day'
  if file then vim.cmd.edit(vim.fn.fnameescape(file)) end
end, { desc = 'Reboot [D]ay file' })

vim.keymap.set('n', '<leader>mu', function ()
  local file = reboot_run 'day'
  if not file then return end
  -- urge rewrites the file on disk, so unsaved edits must be written first and the buffer reloaded after.
  local buf = vim.fn.bufnr(file)
  if buf ~= -1 and vim.bo[buf].modified then vim.api.nvim_buf_call(buf, function () vim.cmd 'silent write' end) end
  if not reboot_run 'urge' then return end
  vim.cmd.edit(vim.fn.fnameescape(file))
  vim.cmd 'silent edit!'
  vim.cmd.normal { 'G', bang = true }
  vim.fn.search('^- place:', 'b')
  vim.cmd 'startinsert!'
end, { desc = 'Reboot [U]rge entry' })

-- ============================================================
-- Archive (disabled keybinds)
-- ============================================================

-- vim.keymap.set('i', '<BS>', '<Nop>', { noremap = true, silent = true })   -- Disable backspace in insert
-- vim.keymap.set('i', '<DEL>', '<Nop>', { noremap = true, silent = true })  -- Disable delete in insert
-- vim.keymap.set({ 'n', 'v', 'i' }, '<Up>', '<Nop>')                       -- Disable arrow keys
-- vim.keymap.set({ 'n', 'v', 'i' }, '<Down>', '<Nop>')
-- vim.keymap.set({ 'n', 'v', 'i' }, '<Right>', '<Nop>')
-- vim.keymap.set({ 'n', 'v', 'i' }, '<Left>', '<Nop>')
-- vim.keymap.set('n', '<leader>q', vim.diagnostic.setloclist, { desc = 'Open diagnostic [Q]uickfix list' })  -- Old quickfix
-- vim.keymap.set('n', '-', function () vim.cmd [[ silent! !tmux split-window -v -p 30 ]] end, { noremap = true, desc = 'tmux horizontal pane' })  -- Old tmux (no cwd)
-- vim.keymap.set('n', '<leader><Tab>', function () vim.cmd [[ sp | term ]] end, { noremap = true, desc = '[R]un [T]erminal' })  -- Neovim terminal split
-- vim.keymap.set('o', 'am', 'aW', { noremap = true, silent = true, desc = 'Around entire WORD' })  -- WORD text objects
-- vim.keymap.set('o', 'im', 'iW', { noremap = true, silent = true, desc = 'Inside entire WORD' })
-- vim.keymap.set('v', 'am', 'aW', { noremap = true, silent = true, desc = 'Around entire WORD' })
-- vim.keymap.set('v', 'im', 'iW', { noremap = true, silent = true, desc = 'Inside entire WORD' })
-- vim.keymap.set({ 'o', 'v' }, 'rg', 'G', { noremap = true, silent = true, desc = 'To end of file' })  -- Custom motions
-- vim.keymap.set({ 'o', 'v' }, 'rp', '}', { noremap = true, silent = true, desc = 'To next paragraph' })

-- Motion text objects
-- vim.keymap.set({ 'o', 'v' }, 'r', 't]', { noremap = true, silent = true, desc = 'To next ]' })
-- vim.keymap.set({ 'o', 'v' }, 'q', 't"', { noremap = true, silent = true, desc = 'To next "' })
