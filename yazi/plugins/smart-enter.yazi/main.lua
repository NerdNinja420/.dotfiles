--- @sync entry
--- Enter goes into a hovered directory and opens anything else, like
--- yazi-rs/plugins' smart-enter.

return {
  entry = function ()
    local hovered = cx.active.current.hovered
    ya.emit(hovered and hovered.cha.is_dir and 'enter' or 'open', {})
  end,
}
