-- Debug staff

return {
  'mfussenegger/nvim-dap',
  dependencies = {
    'rcarriga/nvim-dap-ui',
    'nvim-neotest/nvim-nio',
    'nvim-treesitter/nvim-treesitter',
    'theHamsta/nvim-dap-virtual-text',
  },

  config = function ()
    local dap = require 'dap'
    local dapui = require 'dapui'

    dapui.setup {
      options = {
        close_on_session_end = false,
      },
    }
    require('nvim-dap-virtual-text').setup()

    -- Python debugger (requires: pip install debugpy)
    dap.adapters.python = {
      type = 'executable',
      command = 'python3',
      args = { '-m', 'debugpy.adapter' },
      options = { source_filetype = 'python' },
    }

    local get_python_path = require('custom.ext.python').get_python_path

    dap.configurations.python = {
      {
        name = 'Launch file',
        type = 'python',
        request = 'launch',
        program = '${file}',
        pythonPath = get_python_path,
      },
      {
        name = 'Launch file with arguments',
        type = 'python',
        request = 'launch',
        program = '${file}',
        args = function () return vim.split(vim.fn.input 'Args: ', ' ') end,
        pythonPath = get_python_path,
      },
      {
        name = 'Attach remote',
        type = 'python',
        request = 'attach',
        connect = { host = '127.0.0.1', port = 5678 },
      },
    }

    -- C debugger
    dap.adapters.gdb = {
      type = 'executable',
      command = 'gdb',
      args = { '--interpreter=dap', '--eval-command', 'set print pretty on' },
    }

    dap.configurations.c = {
      {
        name = 'Launch',
        type = 'gdb',
        request = 'launch',
        program = function () return vim.fn.input('Path to executable: ', vim.fn.getcwd() .. '/', 'file') end,
        args = {},
        cwd = '${workspaceFolder}',
        stopAtBeginningOfMainSubprogram = false,
      },
      {
        name = 'Select and attach to process',
        type = 'gdb',
        request = 'attach',
        program = function () return vim.fn.input('Path to executable: ', vim.fn.getcwd() .. '/', 'file') end,
        pid = function ()
          local name = vim.fn.input 'Executable name (filter): '
          return require('dap.utils').pick_process { filter = name }
        end,
        cwd = '${workspaceFolder}',
      },
    }

    -- Bare-metal RP2350 over the Raspberry Pi Debug Probe: the gdb-openocd
    -- adapter, the OpenOCD lifecycle, and the RISC-V / Arm attach configs that
    -- get appended to dap.configurations.c above.
    local pico = require 'custom.ext.pico'
    pico.setup(dap)

    dap.configurations.cpp = {
      {
        name = 'Launch',
        type = 'gdb',
        request = 'launch',
        program = function () return vim.fn.input('Path to executable: ', vim.fn.getcwd() .. '/', 'file') end,
        -- args = function ()
        --   local args_string = vim.fn.input 'Input arguments: '
        --   return vim.split(args_string, ' ')
        -- end,
        args = {},
        cwd = '${workspaceFolder}',
        stopAtBeginningOfMainSubprogram = false,
        -- runInTerminal = true,
        console = 'integratedTerminal',
      },
      {
        name = 'Select and attach to process',
        type = 'gdb',
        request = 'attach',
        program = function () return vim.fn.input('Path to executable: ', vim.fn.getcwd() .. '/', 'file') end,
        pid = function ()
          local name = vim.fn.input 'Executable name (filter): '
          return require('dap.utils').pick_process { filter = name }
        end,
        cwd = '${workspaceFolder}',
      },
    }

    -- Rust debugger
    dap.adapters['rust-gdb'] = {
      type = 'executable',
      command = 'rust-gdb',
      args = { '--interpreter=dap', '--eval-command', 'set print pretty on' },
    }

    dap.configurations.rust = {
      {
        name = 'Launch',
        type = 'rust-gdb',
        request = 'launch',
        program = function () return vim.fn.input('Path to executable: ', vim.fn.getcwd() .. '/target/debug/', 'file') end,
        args = {}, -- provide arguments if needed
        cwd = '${workspaceFolder}',
        stopAtBeginningOfMainSubprogram = false,
      },
      {
        name = 'Select and attach to process',
        type = 'rust-gdb',
        request = 'attach',
        program = function () return vim.fn.input('Path to executable: ', vim.fn.getcwd() .. '/', 'file') end,
        pid = function ()
          local name = vim.fn.input 'Executable name (filter): '
          return require('dap.utils').pick_process { filter = name }
        end,
        cwd = '${workspaceFolder}',
      },
    }

    dap.configurations.java = {
      {
        name = 'Current Class',
        type = 'java',
        request = 'launch',
        mainClass = function () return vim.fn.expand '%:p' end,
        projectName = function () return vim.fn.fnamemodify(vim.fn.getcwd(), ':p:h:t') end,
      },
      {
        name = 'Launch Main',
        type = 'java',
        request = 'launch',
        mainClass = function () return vim.fn.input('Path to class: ', vim.fn.getcwd() .. '/src/', 'file') end,
        projectName = function () return vim.fn.fnamemodify(vim.fn.getcwd(), ':p:h:t') end,
      },
    }

    dap.listeners.after.event_initialized['dapui_config'] = function () dapui.open() end
    -- dap.listeners.before.event_terminated['dapui_config'] = function () dapui.close() end
    -- dap.listeners.before.event_exited['dapui_config'] = function () dapui.close() end

    -- Core control
    vim.keymap.set('n', '<leader>dc', dap.continue, { desc = '[C]ontinue' })
    vim.keymap.set('n', '<leader>dn', dap.step_over, { desc = 'step [O]ver' })
    vim.keymap.set('n', '<leader>ds', dap.step_into, { desc = '[S]tep into' })
    vim.keymap.set('n', '<leader>do', dap.step_out, { desc = 'step [O]ut' })
    vim.keymap.set('n', '<leader>dr', dap.restart, { desc = '[R]estart' })
    vim.keymap.set('n', '<leader>db', dap.toggle_breakpoint, { desc = 'toggle [B]reakpoint' })
    vim.keymap.set('n', '<leader>dC', dap.clear_breakpoints, { desc = '[C]lear breakpoints' })
    vim.keymap.set('n', '<leader>du', dapui.toggle, { desc = 'toggle [U]I' })
    vim.keymap.set('n', '<Leader>dU', function () dapui.open { reset = true } end, { desc = '[R]eset DapUI layout' })

    vim.keymap.set('n', '<leader>dq', function ()
      pico.resume_if_board(function ()
        require('nvim-dap-virtual-text.virtual_text').clear_virtual_text()
        dap.terminate()
      end)
    end, { desc = 'Terminate' })

    vim.keymap.set('n', '<Leader>dQ', function ()
      pico.resume_if_board(function ()
        require('nvim-dap-virtual-text.virtual_text').clear_virtual_text()
        dap.clear_breakpoints()
        dap.terminate()
        dapui.close()
      end)
    end, { desc = '[Q]uit & Clear' })
  end,
}

-- vim.keymap.set('n', '<leader>dp',  function () require('dap').pause() end, {desc = '[P]ause'} )
-- vim.keymap.set('n', '<leader>dB',  function () require('dap').set_breakpoint(vim.fn.input 'Breakpoint condition: ') end, {desc = '[C]onditional Breakpoint'} )
-- vim.keymap.set('n', '<leader>dl',  function () require('dap').set_breakpoint(nil, nil, vim.fn.input 'Log point message: ') end, {desc = '[L]og Point'} )
-- vim.keymap.set({ 'n', 'v' } , '<leader>de',  function () require('dapui').eval() end,  {desc = '[E]val (hover/selection)'} )
-- vim.keymap.set('n', '<leader>drp', function () require('dapui').repl.toggle() end, {desc = 'Toggle REPL'} )
-- vim.keymap.set('n', '<leader>dlr', function () require('dapui').run_last() end, {desc = 'Run Last'} )
