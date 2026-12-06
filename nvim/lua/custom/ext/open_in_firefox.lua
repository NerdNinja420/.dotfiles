-- keymap to open 'pdf' files in firefox
local function open_pdf_in_firefox()
  local file_path = vim.fn.fnamemodify(vim.fn.expand '%:t', ':r') .. '.pdf'
  local firefox_path = '"/mnt/c/Users/Timor/AppData/Local/Firefox Developer Edition/firefox.exe"'
  local command = string.format('%s %s', firefox_path, file_path)
  print('Opened' .. file_path)
  vim.cmd('silent !' .. command)
end
vim.keymap.set('n', '<leader>lf', open_pdf_in_firefox, { noremap = true, silent = true, desc = 'Open PDF in Firefox' })
