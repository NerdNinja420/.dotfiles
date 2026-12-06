-- Autocompletion
return {
  'saghen/blink.cmp',
  version = '1.*',
  build = 'cargo +nightly build --release',
  event = 'BufEnter',
  dependencies = { 'rafamadriz/friendly-snippets', 'giuxtaposition/blink-cmp-copilot' },
  opts = {
    keymap = {
      preset = 'default',
      ['<Enter>'] = { 'accept', 'fallback' },
      ['<Tab>'] = false,
      ['<S-Tab>'] = false,
    },

    appearance = { nerd_font_variant = 'mono' },

    completion = {
      documentation = { auto_show = true, auto_show_delay_ms = 0 },
      list = { selection = { preselect = true, auto_insert = false } },
      menu = {
        draw = {
          treesitter = { 'lsp' },
          columns = {
            { 'label', 'label_description', gap = 1 },
            { 'kind_icon', 'kind', 'source_name', gap = 1 },
          },
        },
      },
    },

    sources = {
      default = { 'lazydev', 'lsp', 'path', 'snippets', 'buffer', 'copilot' },
      providers = {
        snippets = { score_offset = 2 },
        buffer = { opts = { get_bufnrs = vim.api.nvim_list_bufs } },
        lazydev = { name = 'LazyDev', module = 'lazydev.integrations.blink', score_offset = 100 },
        copilot = {
          name = 'copilot',
          module = 'blink-cmp-copilot',
          score_offset = 100,
          async = true,
          -- Gated on <leader>ae so copilot stays dormant until asked for.
          -- A provider-level enabled replaces the source's own rather than
          -- composing with it, and blink-cmp-copilot's enabled() is what
          -- resolves its lsp client, so delegate instead of just returning.
          enabled = function ()
            if vim.g.copilot_completion ~= true then return false end
            return require('blink-cmp-copilot'):enabled()
          end,
        },
      },
    },
    fuzzy = { implementation = 'prefer_rust_with_warning' },
    signature = { enabled = true },
  },
}
