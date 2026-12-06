vim.diagnostic.config {
  severity_sort = true,
  float = { border = 'rounded', source = true },
  underline = { severity = vim.diagnostic.severity.ERROR },
  virtual_text = {
    source = false,
    spacing = 2,
    format = function (diagnostic)
      -- if diagnostic.severity == vim.diagnostic.severity.ERROR or diagnostic.source == 'Lua Diagnostics.' then
      if not (diagnostic.severity == vim.diagnostic.severity.INFO and diagnostic.source == 'Java') then
        return diagnostic.message
      end
      return nil
    end,
  },
  virtual_lines = false,
}

-- Change breakpoint icons
vim.api.nvim_set_hl(0, 'DapBreak', { fg = '#e51400' })
vim.api.nvim_set_hl(0, 'DapStop', { fg = '#ffcc00' })
local breakpoint_icons = {
  Breakpoint = '',
  BreakpointCondition = '',
  BreakpointRejected = '',
  LogPoint = '',
  Stopped = '',
}

for type, icon in pairs(breakpoint_icons) do
  local tp = 'Dap' .. type
  local hl = (type == 'Stopped') and 'DapStop' or 'DapBreak'
  vim.fn.sign_define(tp, { text = icon, texthl = hl, numhl = hl })
end
