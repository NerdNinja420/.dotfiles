-- Keyboard, mouse, touchpad, and device input configuration.
hl.config {
  input = {
    kb_layout = 'us, no',
    kb_options = 'grp:alt_shift_toggle',
    follow_mouse = 1,
    mouse_refocus = false,
    numlock_by_default = true,
    repeat_rate = 25,
    repeat_delay = 170,
    touchpad = {
      natural_scroll = true,
      disable_while_typing = true,
      scroll_factor = 0.4,
    },
  },
  cursor = {
    inactive_timeout = 3,
  },
}

hl.device {
  name = 'zsa-technology-labs-moonlander-mark-i',
  kb_options = 'grp:alt_shift_toggle',
}
hl.device {
  name = 'zsa-technology-labs-moonlander-mark-i-keyboard',
  kb_options = 'grp:alt_shift_toggle',
}
