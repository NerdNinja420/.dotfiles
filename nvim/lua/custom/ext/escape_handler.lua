-- Global <Esc> handler that coexists with flash.nvim.

-- flash.nvim processes <Esc> via vim.on_key (independent of keymaps),
-- so both our keymap and flash's on_key fire on the same keypress.
-- The strategy is simple: if flash is active, do nothing and let flash
-- handle the ESC itself. If flash is inactive, handle it ourselves:
-- clear multicursors, then hlsearch, or close special buffers (qf, help, man, cmdwin).

local esc = vim.keycode '<Esc>'
local flash_took_esc = false

vim.on_key(function (key)
  if key ~= esc then return end
  flash_took_esc = false

  -- Extmarks are annotations flash renders as jump labels in the buffer.
  -- ns (namespace) is flash's private id for its extmarks.
  -- limit=1: we only need to know if any extmark exists, not fetch all of them.
  local namespace = vim.api.nvim_get_namespaces()['flash']
  if not namespace then return end
  if #vim.api.nvim_buf_get_extmarks(0, namespace, 0, -1, { limit = 1 }) > 0 then flash_took_esc = true end
end)

vim.keymap.set('n', '<Esc>', function ()
  local ok, char = pcall(require, 'flash.plugins.char')
  if ok and char.state and char.state.visible then
    char.state:hide()
    return
  end

  -- Flash.nvim is active; return early.
  if flash_took_esc then
    flash_took_esc = false
    return
  end

  -- Same as the default <C-L>; gQ restores them.
  local mc_ns = vim.api.nvim_create_namespace 'nvim.multicursor'
  if #vim.api.nvim_buf_get_extmarks(0, mc_ns, 0, -1, { limit = 1 }) > 0 then
    vim.api.nvim_buf_clear_namespace(0, mc_ns, 0, -1)
    return
  end

  if vim.v.hlsearch == 1 then
    vim.cmd.nohlsearch()
    return
  end

  local ft = vim.bo.filetype
  if ft == 'qf' or ft == 'help' or ft == 'man' or ft == 'vim' or ft == 'noice' then
    vim.cmd 'close'
    return
  end

  vim.lsp.buf.clear_references()
  local to_close = {}
  -- Only focusable floats (hover, signature help) count as something Esc dismissed;
  -- fidget keeps a non-focusable float around that would otherwise block the diffview close.
  local closed_focusable = false
  for _, winid in ipairs(vim.api.nvim_list_wins()) do
    if vim.api.nvim_win_is_valid(winid) then
      local buf = vim.api.nvim_win_get_buf(winid)
      local config = vim.api.nvim_win_get_config(winid)
      if vim.bo[buf].buftype == 'nofile' and config.relative ~= '' then
        table.insert(to_close, winid)
        if config.focusable then closed_focusable = true end
      end
    end
  end
  for _, winid in ipairs(to_close) do
    if vim.api.nvim_win_is_valid(winid) then
      vim.api.nvim_win_close(winid, false)
    end
  end
  if closed_focusable then return end

  -- package.loaded check keeps this from loading the lazy-loaded diffview.
  local diffview = package.loaded['diffview.lib']
  if diffview and diffview.get_current_view() then vim.cmd 'DiffviewClose' end
end, { silent = true })
