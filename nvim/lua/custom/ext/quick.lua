local function qf_resize () vim.cmd('resize ' .. math.min(5, math.max(1, #vim.fn.getqflist()))) end

vim.keymap.set('n', '<leader>q', function ()
  local qf_winid = vim.fn.getqflist({ winid = 0 }).winid

  if qf_winid ~= 0 and qf_winid == vim.api.nvim_get_current_win() then
    vim.cmd 'cclose'
  elseif qf_winid ~= 0 then
    if vim.tbl_isempty(vim.diagnostic.get()) then
      vim.cmd 'cclose'
      print 'No diagnostics'
    else
      vim.diagnostic.setqflist { open = false }
      local new_winid = vim.fn.getqflist({ winid = 0 }).winid
      if new_winid ~= 0 and vim.api.nvim_win_is_valid(new_winid) then vim.api.nvim_set_current_win(new_winid) end
      qf_resize()
    end
  else
    if not vim.tbl_isempty(vim.diagnostic.get()) then
      vim.diagnostic.setqflist()
      qf_resize()
    else
      print 'No diagnostics'
    end
  end
end, { desc = 'Open quickfix' })

-- Auto-refresh the list when diagnostics change; close it when they clear
vim.api.nvim_create_autocmd('DiagnosticChanged', {
  callback = vim.schedule_wrap(function ()
    local qf_winid = vim.fn.getqflist({ winid = 0 }).winid
    if qf_winid == 0 then return end
    if vim.tbl_isempty(vim.diagnostic.get()) then
      vim.cmd 'cclose'
    else
      vim.diagnostic.setqflist { open = false }
      local new_winid = vim.fn.getqflist({ winid = 0 }).winid
      if new_winid ~= 0 and vim.api.nvim_win_is_valid(new_winid) then vim.api.nvim_win_call(new_winid, qf_resize) end
    end
  end),
})
