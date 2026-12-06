-- Window rules, workspace assignment rules, animation rules, and layer rules.

-- Float rules

hl.window_rule {
  name = 'center-float-large-rule',
  float = true,
  size = 'monitor_w*0.9 monitor_h*0.8',
  center = 1,
  match = {
    class = '^(center-float-large)$|^(.*main.py.*)$|^(.*feh.*)$'
      .. '|^(.*Matplotlib.*)$|^(yazi-here)$|^(.*tgpt.*)$|^(.*pavucontrol.*)$'
      .. '|^(.*easyeffects.*)$|^(.*imv.*)$|^(.*mpv.*)$',
  },
}

-- The GTK portal's picker is Xdg-desktop-portal-gtk when it opens for an XWayland app
hl.window_rule {
  name = 'center-float-medium-rule',
  float = true,
  size = 'monitor_w*0.6 monitor_h*0.6',
  center = 1,
  match = {
    class = '^(center-float-medium)$|^(com.center-float-medium)$'
      .. '|^(.*Open Folder.*)$|^(.*Open File.*)$|^(.*Save File.*)$'
      .. '|^(.*Save Folder.*)$|^(.*Save Image.*)$|^(.*Save As.*)$'
      .. '|^(.*Open As.*)$|^([Xx]dg-desktop-portal-gtk)$',
  },
}

hl.window_rule {
  name = 'center-float-mini-rule',
  float = true,
  size = 'monitor_w*0.3 monitor_h*0.4',
  center = 1,
  match = {
    class = '^(center-float-mini)$|^(.*galculator.*)$'
      .. '|^(.*ytdlp-gui.*)$|^(.*udiskie.*)$|^(.*Calculator.*)$',
  },
}

-- Workspace rules

hl.window_rule {
  name = 'workspace-audio',
  workspace = '7',
  match = { class = '^(.*pavucontrol.*)$|^(.*easyeffects.*)$' },
}

hl.window_rule {
  name = 'workspace-music',
  workspace = '7 silent',
  match = { class = '^(.*[Ss]potify.*)$|^(.*You[Tt]ube Music.*)$' },
}

hl.window_rule {
  name = 'workspace-notes',
  workspace = '6 silent',
  match = { class = '^(.*obsidian.*)$|^(.*Zotero.*)$' },
}

hl.window_rule {
  name = 'opacity-code',
  opacity = '0.9 0.8',
  -- scroll_touchpad = 2,
  match = { class = '^(.*Code.*|.*VSCodium.*|codium)$' },
}

-- Animation rules

hl.window_rule {
  name = 'anim-cava',
  animation = 'slide',
  match = { title = '^(.*cava.*)$' },
}

-- Scratchpads

-- pypr only floats the scratchpads it tracks by pid; these have process_tracking = false
hl.window_rule {
  name = 'untracked-scratchpad-float',
  float = true,
  match = { class = '^(com\\.anthropic\\.Claude|geogebra)$' },
}

-- pypr scratchpads: rofi's popin; pypr/config.toml turns pypr's own slide off
hl.window_rule {
  name = 'pypr-popin',
  animation = 'popin',
  match = {
    class = '^(yazi|btop|nvtop|bluetui|impala|cava|dots|calc|spell|pdfs|com\\.anthropic\\.Claude|geogebra)$',
  },
}

hl.window_rule {
  name = 'pypr-noanim',
  no_anim = true,
  match = { tag = 'pypr_noanim' },
}

hl.window_rule {
  name = 'large-scratchpads',
  float = true,
  center = 1,
  size = 'monitor_w*0.7 monitor_h*0.7',
  animation = 'slide',
  workspace = 'special:scratchpad-large silent',
  match = { class = '^(scratchpad-large)$' },
}

hl.window_rule {
  name = 'normal-scratchpads',
  float = true,
  center = 1,
  size = 'monitor_w*0.5 monitor_h*0.5',
  animation = 'slide',
  workspace = 'special:scratchpad silent',
  match = { class = '^(scratchpad)$' },
}

hl.window_rule {
  name = 'mini-scratchpads',
  float = true,
  center = 1,
  size = 'monitor_w*0.3 monitor_h*0.4',
  animation = 'slide',
  workspace = 'special:scratchpad-mini silent',
  match = { class = '^(scratchpad-mini)$' },
}

hl.window_rule {
  name = 'pdfcraft-scroll',
  scroll_touchpad = 2,
  match = { class = '^(ai.storyteller.pdfcraft)$' },
}

hl.window_rule {
  name = 'emulator',
  float = true,
  no_anim = true,
  workspace = '10 silent',
  match = { class = '^(Emulator)$' },
}

-- Round the window to match the Pixel 10 frame's outer corner (~35-42dp, which
-- measures ~72px / 36 logical px on the phone window at its current size).
-- Matched by title (only the phone window becomes "Android Emulator - ...") so
-- the thin control toolbar and dialogs keep the normal rounding. This is a fixed
-- logical-pixel radius, so re-tune it if the emulator window is scaled larger.
hl.window_rule {
  name = 'emulator-phone-rounding',
  border_size = 0,
  rounding = 20, -- framework caps this at 20; the frame corner is really ~36
  match = { title = '^(Android Emulator - .*)$' },
}

hl.window_rule {
  name = 'nazanin',
  float = true,
  center = 1,
  match = { title = '^(nazanin)$' },
}

-- Specific app rules

hl.window_rule {
  name = 'xwaylandvideobridge',
  opacity = '0.0 override 0.0 override',
  no_anim = true,
  no_blur = true,
  no_initial_focus = true,
  max_size = '1 1',
  match = { class = '^(.*xwaylandvideobridge.*)$' },
}

hl.window_rule {
  name = 'apps-fullscreen',
  idle_inhibit = 'fullscreen',
  match = {
    class = '^(.*LibreWolf.*)$|^(.*floorp.*)$|^(.*Brave.*)$'
      .. '|^(.*firefox.*)$|^(.*chromium.*)$|^(zen)$'
      .. '|^(.*celluloid.*)$|^(.*mpv.*)$|^(.*vlc.*)$',
  },
}

hl.window_rule {
  name = 'sudden',
  immediate = true,
  opacity = '1.0 override 1.0 override',
  match = { class = '^(.*zen.*)$' },
}

hl.window_rule {
  name = 'jetbrains-tooltips',
  no_focus = true,
  no_initial_focus = true,
  match = { class = '^(jetbrains-.*)$', title = '^(win\\d+)$' },
}

hl.window_rule {
  name = 'zathura',
  opacity = '1 override 1 override',
  scroll_touchpad = 0.5,
  match = { class = '^(org.pwmt.zathura)$|^(zathura)$' },
}

-- Hyprland floats it on its own (an XWayland window opening at a fixed 900x620)
hl.window_rule {
  name = 'icestudio-tile',
  tile = true,
  match = { class = '^(icestudio)$' },
}

hl.window_rule {
  name = 'jetbrains-opacity',
  opacity = '1 override 1 override',
  match = { class = '^(jetbrains-.*)$' },
}

-- Layer rules

hl.layer_rule {
  name = 'slide',
  ignore_alpha = 0,
  animation = 'slide',
  match = { namespace = 'swaync-notification-window|swaync-control-center' },
}

hl.layer_rule {
  name = 'popin',
  animation = 'popin',
  blur = true,
  ignore_alpha = 0,
  match = { namespace = 'rofi|^(.*wleave.*)$' },
}

hl.layer_rule {
  name = 'fade',
  animation = 'fade',
  match = { namespace = 'swayosd|selection|hyprlock' },
}

hl.layer_rule {
  name = 'no-anim',
  no_anim = true,
  match = { namespace = 'hyprpicker' },
}
