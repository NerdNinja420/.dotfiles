-- lazy.nvim
return {
  'folke/noice.nvim',
  event = 'VeryLazy',
  dependencies = {
    'MunifTanjim/nui.nvim',
    { 'rcarriga/nvim-notify', opts = { timeout = 1000, stages = 'static' } },
    { 'smjonas/inc-rename.nvim', opts = {} },
  },

  opts = {
    views = {
      confirm = { win_options = { wrap = true } },
    },
    routes = {
      {
        view = 'notify',
        filter = {
          event = 'msg_show',
          kind = { 'shell_out', 'shell_err' },
        },
      },
      -- conform's <leader>f message, echoed so it can carry colours
      { view = 'notify', filter = { event = 'msg_show', find = ' Formatted Successfully: ' } },
    },
    lsp = {
      documentation = {
        opts = {
          win_options = {
            winhighlight = 'NormalFloat:Normal',
            -- winblend = 100,
          },
        },
      },
      progress = { enabled = false },
      hover = { enabled = true },
      signature = { enabled = false },
      override = {
        ['vim.lsp.util.convert_input_to_markdown_lines'] = true,
        ['vim.lsp.util.stylize_markdown'] = true,
      },
    },
    presets = {
      bottom_search = false,
      command_palette = true,
      long_message_to_split = true,
      inc_rename = true,
      lsp_doc_border = true,
    },
  },

  config = function (_, opts)
    require('noice').setup(opts)

    vim.keymap.set('n', '<leader>nd', '<cmd>Noice dismiss<cr>', { desc = 'Dismiss All Notifications' })
    vim.keymap.set('n', '<leader>nh', '<cmd>Noice history<cr>', { desc = 'Notification History' })
    vim.keymap.set('n', '<leader>nl', '<cmd>Noice last<cr>', { desc = 'Last Notification' })
    vim.keymap.set('n', '<leader>nt', '<cmd>Noice telescope<cr>', { desc = 'Notifications in Telescope' })
  end,
}
