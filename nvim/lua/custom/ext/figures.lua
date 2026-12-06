local DEBUG = false
DEBUG = false -- to supress `always falsy` warning
local LOG_PATH = '/home/nerdninja420/.config/nvim/figures.txt'

local function log (level, msg)
  if DEBUG then
    local file = assert(io.open(LOG_PATH, 'a'))
    file:write(string.format('[%s] [%s]: %s\n', os.date '%c', string.upper(level), msg))
    file:close()
  end
end

local function parse_visual_selection (selection)
  return (
    selection
      :gsub('^%s+', '') -- }
      :gsub('%s+$', '') -- }trim
      :gsub('[^%w%s_]', '_') -- punctuation -> _
      :gsub('%s+', '_') -- whitespace -> _
      :gsub('_+', '_') -- collapse __ -> _
      :gsub('^_+', '') --}
      :gsub('_+$', '') -- } trim
  )
end

local function get_selected_text ()
  local s_pos, e_pos = vim.fn.getpos 'v', vim.fn.getpos '.'
  local text = vim.api.nvim_buf_get_text(0, s_pos[2] - 1, s_pos[3] - 1, e_pos[2] - 1, e_pos[3], {})
  local selection = table.concat(text, '\n')

  return parse_visual_selection(selection)
end

local function get_file_path ()
  local selection = get_selected_text()
  local file_name = selection .. '.svg'
  local current_working_dir = vim.fn.expand '%:p:h'
  local file_path = current_working_dir .. '/figures/' .. file_name
  log('info', string.format('selection: %s', selection))
  log('info', string.format('file_name: %s', file_name))
  log('info', string.format('current_working_dir: %s', current_working_dir))
  log('info', string.format('file_path: %s', file_path))

  return file_name, file_path
end

local function inkscape_open ()
  local _, file_path = get_file_path()
  local cmd = ':sil ! inkscape ' .. vim.fn.shellescape(file_path)
  vim.cmd(cmd)
end

local function inkscape_open_current ()
  local file_type = vim.bo.filetype
  if file_type == nil or file_type == '' then
    local path = vim.fn.expand '%:p'
    log('error', string.format('file does not have a filetype: %s', path))
    print(string.format('[ERROR]: file does not have a filetype: %s', path))
  else
    vim.cmd [[:sil ! inkscape %]]
    local path = vim.fn.expand '%:p'
    log('info', string.format('opening file: %s', path))
    print(string.format('[INFO]: opened file: %s', path))
  end
end

local function inkscape_create ()
  local file_name, file_path = get_file_path()

  if file_path == '' then
    log('error', string.format('invalid file path: %s', file_name))
    print(string.format('[ERROR]: invalid file path: %s', file_name))
    return
  end

  vim.fn.mkdir(vim.fn.fnamemodify(file_path, ':h'), 'p')

  local template = vim.env.HOME .. '/.config/inkscape-figures/template.svg'
  vim.cmd(':silent !cp ' .. vim.fn.shellescape(template) .. ' ' .. vim.fn.shellescape(file_path))
  vim.cmd(':silent !inkscape ' .. vim.fn.shellescape(file_path))

  log('info', string.format('created and opened file: %s', file_path))
  print(string.format('[INFO]: created and opened file: %s', file_path))
end

return {
  create = inkscape_create,
  open = inkscape_open,
  open_current = inkscape_open_current,
}
