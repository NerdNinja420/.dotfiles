--- WARN: this module is deprecated, use the alt+hjkl api from tmux.lua plugin

if false then
  local function exit_resize_mode ()
    print '[INFO]: Exited Resize Mode'
    vim.keymap.del('n', 'h', {})
    vim.keymap.del('n', 'j', {})
    vim.keymap.del('n', 'k', {})
    vim.keymap.del('n', 'l', {})
    vim.keymap.del('n', '<Esc>', {})
  end

  local function enter_resize_mode ()
    print '[INFO]: Entered Resize Mode'

    vim.keymap.set('n', 'h', ':vertical resize +1<CR>', { desc = 'Resize left' })
    vim.keymap.set('n', 'j', ':resize +1<CR>', { desc = 'Resize down' })
    vim.keymap.set('n', 'k', ':resize -1<CR>', { desc = 'Resize up' })
    vim.keymap.set('n', 'l', ':vertical resize -1<CR>', { desc = 'Resize right' })
    vim.keymap.set('n', '<Esc>', exit_resize_mode, { desc = 'Exit Resize Mode' })
  end

  local resize_mode_enabled = false
  local function resize_mode ()
    if not resize_mode_enabled then
      resize_mode_enabled = true
      enter_resize_mode()
    else
      resize_mode_enabled = false
      exit_resize_mode()
    end
  end

  vim.keymap.set('n', '<leader>mr', resize_mode, { noremap = true, desc = '[R]esize window' })
else
end
