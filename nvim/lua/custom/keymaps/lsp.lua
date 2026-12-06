vim.api.nvim_create_autocmd('LspAttach', {
  callback = function (event)
    -- Hover Docs
    vim.keymap.set('n', 'K', vim.lsp.buf.hover, { buffer = event.buf, desc = 'Hover Documentation' })

    -- Rename
    vim.keymap.set('n', '<leader>ln', ':IncRename ', {
      buffer = event.buf,
      desc = 'Re[n]ame',
    })

    -- Code Action. The default range is the bare cursor position, so a fix is
    -- only offered with the cursor inside the diagnostic; ask for the whole line
    -- instead (visual mode keeps the selection). lA asks for the whole buffer.
    local function line_range ()
      local row = vim.api.nvim_win_get_cursor(0)[1]
      local line = vim.api.nvim_get_current_line()
      return { start = { row, 0 }, ['end'] = { row, #line } }
    end
    local function buffer_range ()
      local last = vim.api.nvim_buf_line_count(0)
      local line = vim.api.nvim_buf_get_lines(0, last - 1, last, false)[1] or ''
      return { start = { 1, 0 }, ['end'] = { last, #line } }
    end
    vim.keymap.set('n', '<leader>la', function () vim.lsp.buf.code_action { range = line_range() } end, {
      buffer = event.buf,
      desc = 'Code [A]ction (line)',
    })
    vim.keymap.set('x', '<leader>la', vim.lsp.buf.code_action, {
      buffer = event.buf,
      desc = 'Code [A]ction (selection)',
    })
    -- code_action() only attaches the cursor line's diagnostics to the request,
    -- whatever the range, so hand it every diagnostic in the buffer ourselves.
    vim.keymap.set(
      'n',
      '<leader>lA',
      function ()
        vim.lsp.buf.code_action {
          range = buffer_range(),
          context = { diagnostics = vim.lsp.diagnostic.from(vim.diagnostic.get(0)) },
        }
      end,
      {
        buffer = event.buf,
        desc = 'Code [A]ctions (whole file)',
      }
    )

    -- References
    vim.keymap.set('n', '<leader>lr', function () require('telescope.builtin').lsp_references() end, {
      buffer = event.buf,
      desc = 'Goto [R]eferences',
    })

    -- Implementation
    vim.keymap.set('n', '<leader>li', function () require('telescope.builtin').lsp_implementations() end, {
      buffer = event.buf,
      desc = 'Goto [I]mplementation',
    })

    -- Definition
    vim.keymap.set('n', '<leader>ld', function () require('telescope.builtin').lsp_definitions() end, {
      buffer = event.buf,
      desc = 'Goto [D]efinition',
    })

    vim.keymap.set('n', 'gd', function () require('telescope.builtin').lsp_definitions() end, {
      buffer = event.buf,
      desc = 'Goto [D]efinition',
    })

    -- Declaration
    vim.keymap.set('n', '<leader>lD', vim.lsp.buf.declaration, {
      buffer = event.buf,
      desc = 'Goto [D]eclaration',
    })

    -- Workspace Symbols
    vim.keymap.set('n', '<leader>lw', function () require('telescope.builtin').lsp_dynamic_workspace_symbols() end, {
      buffer = event.buf,
      desc = 'Open [W]orkspace Symbols',
    })

    -- Type Definition
    vim.keymap.set('n', '<leader>lt', function () require('telescope.builtin').lsp_type_definitions() end, {
      buffer = event.buf,
      desc = 'Goto [T]ype Definition',
    })

    -- Toggle Inlay Hints
    vim.keymap.set(
      'n',
      '<leader>lh',
      function () vim.lsp.inlay_hint.enable(not vim.lsp.inlay_hint.is_enabled { bufnr = event.buf }) end,
      {
        buffer = event.buf,
        desc = 'Toggle Inlay [H]ints',
      }
    )

    -- Manually run diagnostics
    local client = vim.lsp.get_client_by_id(event.data.client_id)
    if not client then return end
    if client.name == 'rustanal' then
      vim.keymap.set('n', '<leader>lc', function ()
        local result =
          client:notify('rust-analyzer/runFlycheck', { textDocument = vim.lsp.util.make_text_document_params() })
        if result then
          print '[INFO]: Successful execution of rust-analyzer/runFlycheck'
        else
          print '[INFO]: rust-analyzer/runFlycheck has failed!'
        end
      end, { desc = 'Run Fly[C]heck' })
    end

    -- Stop lsp
    vim.keymap.set('n', '<leader>lx', function ()
      for _, c in ipairs(vim.lsp.get_clients()) do
        c:stop()
      end
    end, { buffer = event.buf, desc = 'Stop' })

    -- Toggle virtual lines
    vim.keymap.set('n', '<leader>lT', function ()
      local current = (vim.diagnostic.config() or {}).virtual_lines
      vim.diagnostic.config { virtual_lines = not current }
    end, { desc = '[T]oggle Virtual Lines' })
  end,
})
