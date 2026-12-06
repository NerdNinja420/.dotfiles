-- GitHub Copilot: completions surface through blink.cmp, see plugins/code/blink.lua
-- Off by default: no lazy event, so nothing loads until <leader>ae
local function set_enabled (enabled)
  vim.g.copilot_completion = enabled
  -- Lazy already ran setup() when this keymap loaded the plugin, and enable()
  -- calls it again, which force-stops the running client (SIGTERM, exit 143).
  -- Only enable when the client is actually down.
  if not enabled then
    require('copilot.command').disable()
  elseif require('copilot.client').is_disabled() then
    require('copilot.command').enable()
  end
  vim.notify('Copilot completion ' .. (enabled and 'enabled' or 'disabled'))
end

return {
  'zbirenbaum/copilot.lua',
  cmd = 'Copilot',
  opts = {
    -- blink-cmp-copilot drives the UI, so both built-in frontends stay off
    suggestion = { enabled = false },
    panel = { enabled = false },

    -- Don't attach to unlisted/special buffers or secrets
    should_attach = function (buf_id, _)
      if not vim.bo[buf_id].buflisted or vim.bo[buf_id].buftype ~= '' then return false end
      local name = vim.api.nvim_buf_get_name(buf_id)
      if name:match '%.env' or name:match 'secrets?%.' then return false end
      return true
    end,
  },
  keys = {
    { '<leader>ae', function () set_enabled(true) end, desc = 'Copilot [E]nable' },
    { '<leader>ad', function () set_enabled(false) end, desc = 'Copilot [D]isable' },
    { '<leader>ai', '<cmd>Copilot auth info<CR>', desc = 'Copilot auth [I]nfo' },
  },
}
