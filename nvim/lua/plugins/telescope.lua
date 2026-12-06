-- Fuzzy Finder (files, lsp, etc)
return {
  'nvim-telescope/telescope.nvim',
  event = 'VimEnter',
  dependencies = {
    'nvim-lua/plenary.nvim',
    { 'nvim-telescope/telescope-ui-select.nvim' },
    { 'nvim-tree/nvim-web-devicons', enabled = vim.g.have_nerd_font },
    {
      'nvim-telescope/telescope-fzf-native.nvim',
      build = 'make',
      cond = function () return vim.fn.executable 'make' == 1 end,
    },
  },
  config = function ()
    require('telescope').setup {
      defaults = { file_ignore_patterns = { '%.git' } },
      pickers = {
        find_files = { file_ignore_patterns = { 'node_modules', '%.git' } },
        live_grep = { file_ignore_patterns = { 'node_modules', '%.git' } },
        grep_string = { file_ignore_patterns = { 'node_modules', '%.git' } },
      },
      extensions = { ['ui-select'] = { require('telescope.themes').get_dropdown() } },
    }

    -- Enable Telescope extensions if they are installed
    pcall(require('telescope').load_extension, 'fzf')
    pcall(require('telescope').load_extension, 'ui-select')

    local builtin = require 'telescope.builtin'

    -- [G]it related keymaps
    vim.keymap.set('n', '<leader>sb', builtin.git_bcommits, { desc = 'buffer [C]ommits' })
    vim.keymap.set('n', '<leader>sc', builtin.git_commits, { desc = '[C]ommits' })
    vim.keymap.set('n', '<leader>ks', builtin.git_status, { desc = '[S]tatus' })

    -- related keymaps
    vim.keymap.set('n', '<leader>sh', builtin.help_tags, { desc = '[H]elp' })
    vim.keymap.set('n', '<leader>sk', builtin.keymaps, { desc = '[K]eymaps' })
    vim.keymap.set('n', '<leader>st', builtin.builtin, { desc = 'select [T]elescope' })
    vim.keymap.set('n', '<leader>sw', builtin.grep_string, { desc = 'current [W]ord' })
    vim.keymap.set('n', '<leader>sg', builtin.live_grep, { desc = 'by [G]rep' })
    vim.keymap.set('n', '<leader>sd', builtin.diagnostics, { desc = '[D]iagnostics' })
    vim.keymap.set('n', '<leader>sr', builtin.resume, { desc = '[R]esume' })
    vim.keymap.set('n', '<leader>s/', builtin.find_files, { desc = '[ ] Find Files' })
    vim.keymap.set(
      'n',
      '<leader>s<leader>',
      builtin.current_buffer_fuzzy_find,
      { desc = '[/] Fuzzily in CN (I)' }
    )
    -- vim.keymap.set('n', '<leader>s.', builtin.oldfiles, { desc = 'Recent Files ("." for repeat)' })
    -- vim.keymap.set('n', '<leader>sf', builtin.buffers, { desc = 'Buffered [F]iles' })

    -- stylua: ignore start
    -- fast document symbols
    vim.keymap.set('n', '<leader>sd', function()
      builtin.lsp_document_symbols(require('telescope.themes').get_dropdown {
            previewer = false,
        })
    end, { desc = '[D]ocument symbols' })

    -- Document symbols
    vim.keymap.set('n', '<leader>sD',
      builtin.lsp_document_symbols
    , { desc = '[D]ocument symbols (I)' })

    -- fast Find files
    vim.keymap.set('n', '<leader>/', function()
      builtin.find_files(require('telescope.themes').get_dropdown {
        previewer = false,
      })
    end, { desc = '[ ] Find Files' })

    -- fast fuzzily search
    vim.keymap.set('n', '<leader><leader>', function()
      builtin.current_buffer_fuzzy_find(require('telescope.themes').get_dropdown {
        previewer = false,
      })
    end, { desc = '[->] Fuzzily in CN' })

    -- fuzzily search in man-pages
    vim.keymap.set('n', '<leader>sm', function()
        builtin.man_pages { sections = { '3' } }
    end, { desc = '[M]an-pages' })

    -- fuzzily search in All man-pages
    vim.keymap.set('n', '<leader>sM', function()
        builtin.man_pages { sections = { 'ALL' } }
    end, { desc = 'all [M]an-pages' })

    -- search in neovim .config files
    vim.keymap.set('n', '<leader>sn', function()
      builtin.find_files { cwd = vim.fn.stdpath 'config' }
    end, { desc = '[N]eovim files' })
    -- stylua: ignore end
  end,
}
