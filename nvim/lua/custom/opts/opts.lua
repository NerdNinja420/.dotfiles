vim.opt.fillchars = {
  eob = ' ', -- Hide tildes
  diff = '/', -- Fix DiffView UI
}

-- Enable 24 bit colors
vim.opt.termguicolors = true

-- Enable per project config
vim.opt.exrc = true

-- Enable rounded border for floating windows
vim.o.winborder = 'rounded'

-- Enable automatic indentation. Not smartindent: filetype indent scripts override
-- it anyway, and it stops `>>` from shifting lines that start with `#`.
vim.opt.autoindent = true

-- pynvim comes from pacman, so only the system python has it; exepath would pick
-- up an activated venv's python instead.
vim.g.python3_host_prog = '/usr/bin/python3'

-- ftplugin/python.vim's [[ ]] [m ]m [M ]M regex motions; treesitter's [f ]f [k ]k replace them
vim.g.no_python_maps = 1

-- Configure backspace behavior
vim.opt.backspace = { 'indent', 'eol', 'start' }

-- Turn off folding feature in .snippet files
vim.o.foldenable = false

-- Set <space> as the leader key
-- Must happen before plugins are loaded (otherwise wrong leader will be used)
vim.g.mapleader = ' '
vim.g.maplocalleader = ' '

-- Set to true if you have a Nerd Font installed and selected in the terminal
vim.g.have_nerd_font = true

-- Make line number to hybrid
vim.opt.relativenumber = true
vim.opt.number = true

-- disaable mouse mode
vim.opt.mouse = ''

-- Don't show the mode, since it's already in the status line
vim.opt.showmode = false

-- Sync clipboard between OS and Neovim.
vim.schedule(function () vim.opt.clipboard = 'unnamedplus' end)

-- Enable break indent
vim.opt.breakindent = true

-- Save undo history
vim.opt.undofile = true

-- Case-insensitive searching UNLESS \C or one or more capital letters in the search term
vim.opt.ignorecase = true
vim.opt.smartcase = true

-- Keep signcolumn on by default
vim.opt.signcolumn = 'yes'

-- Decrease update time
vim.opt.updatetime = 250

-- Decrease mapped sequence wait time
-- Displays which-key popup sooner
vim.opt.timeoutlen = 300

-- Configure how new splits should be opened
vim.opt.splitright = true
vim.opt.splitbelow = true

-- Sets how neovim will display certain whitespace characters in the editor.
vim.opt.list = true
vim.opt.listchars = { tab = '» ', trail = '·', nbsp = '␣' }

-- Preview substitutions live, as you type!
vim.opt.inccommand = 'split'

-- Show which line your cursor is on
vim.opt.cursorline = true

-- Minimal number of screen lines to keep above and below the cursor.
vim.opt.scrolloff = 5

-- set the text-width to 100
vim.o.textwidth = 100

vim.filetype.add { filename = { ['zen.cfg'] = 'javascript' } }
