--- @sync entry
--- Esc clears whatever is active (visual mode, selection, find, filter,
--- search) and only quits once there is nothing left to clear.
--- Sync on purpose: an async entry runs as a task, and `quit` then counts that
--- very task as unfinished and asks for confirmation.

--- The selection is a yazi iterator, not a table, so `next()` rejects it.
local function any_selected (tab)
  for _ in pairs(tab.selected) do return true end
  return false
end

return {
  entry = function ()
    local tab = cx.active
    local busy = not tab.mode.is_normal
      or any_selected(tab)
      or tab.finder ~= nil
      or tab.current.files.filter ~= nil
      or tab.current.cwd.spec.is_search
    ya.emit(busy and 'escape' or 'quit', {})
  end,
}
