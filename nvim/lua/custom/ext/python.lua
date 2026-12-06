local M = {}

function M.get_python_path()
  if string.find(vim.api.nvim_buf_get_name(0), 'school') then
    return '/home/nerdninja420/.config/venvs/school_venv/bin/python'
  end
  return '/usr/bin/python'
end

return M
