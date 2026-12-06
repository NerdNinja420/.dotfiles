-- Application launch keybindings, rofi pickers, notifications, and pypr scratchpads.
local Vars = require 'lua.vars'
local M = Vars.MAINMOD
local S = Vars.PATHS.SCRIPTS
local R = Vars.PATHS.ROFI
local home = os.getenv 'HOME'

-- Applications
hl.bind(M .. ' + W', hl.dsp.exec_cmd(Vars.DEFAULT.BROWSER))
hl.bind(M .. ' + A', hl.dsp.exec_cmd(S .. '/launch-kitmux.sh'))
hl.bind(M .. ' + SHIFT + A', hl.dsp.exec_cmd 'kitty herdr')
hl.bind(M .. ' + O', hl.dsp.exec_cmd 'env --unset=WAYLAND_DISPLAY obsidian --force-device-scale-factor=1.4')
hl.bind(M .. ' + G', hl.dsp.exec_cmd 'pypr toggle geogebra')

-- Notifications
hl.bind(M .. ' + N', hl.dsp.exec_cmd 'swaync-client -t')
hl.bind(M .. ' + SHIFT + N', hl.dsp.exec_cmd 'swaync-client --hide-all')
hl.bind(M .. ' + CTRL + R', hl.dsp.exec_cmd 'swaync-client -R && swaync-client -rs')

-- Pickers and launchers
hl.bind(M .. ' + TAB', hl.dsp.exec_cmd(Vars.DEFAULT.LAUNCHER))
hl.bind(M .. ' + SPACE', hl.dsp.exec_cmd(R .. '/menu/menu.sh'))
hl.bind(M .. ' + SHIFT + W', hl.dsp.exec_cmd(R .. '/wallpaper/wallpaper'))
hl.bind(M .. ' + ESCAPE', hl.dsp.exec_cmd(R .. '/powermenu/powermenu'))
hl.bind(M .. ' + SHIFT + Y', hl.dsp.exec_cmd(R .. '/clipboard/clipboard'))
hl.bind(M .. ' + SHIFT + E', hl.dsp.exec_cmd(R .. '/emoji/emoji'))
hl.bind(M .. ' + SHIFT + P', hl.dsp.exec_cmd 'pypr toggle pdfs')
hl.bind(M .. ' + SHIFT + G', hl.dsp.exec_cmd(R .. '/gitemoji/gitemoji.sh'))
hl.bind(M .. ' + SHIFT + B', hl.dsp.exec_cmd(R .. '/pdfmode/pdf.sh ' .. home .. '/porn/elec/books/'))
hl.bind(M .. ' + V', hl.dsp.exec_cmd 'waybar')

-- Pypr scratchpads
hl.bind(M .. ' + SHIFT + T', hl.dsp.exec_cmd 'pypr toggle nvtop')
hl.bind(M .. ' + T', hl.dsp.exec_cmd 'pypr toggle btop')
hl.bind(M .. ' + I', hl.dsp.exec_cmd 'pypr toggle wifi')
hl.bind(M .. ' + B', hl.dsp.exec_cmd 'pypr toggle bluetooth')
hl.bind(M .. ' + Y', hl.dsp.exec_cmd 'pypr toggle yazi')
hl.bind(M .. ' + D', hl.dsp.exec_cmd 'pypr toggle dots')
hl.bind(M .. ' + C', hl.dsp.exec_cmd 'pypr toggle claude')
hl.bind(M .. ' + SHIFT + C', hl.dsp.exec_cmd 'pypr toggle calc')
hl.bind(M .. ' + SHIFT + S', hl.dsp.exec_cmd 'pypr toggle spell')

-- Pypr other
hl.bind(M .. ' + Z', hl.dsp.exec_cmd 'pypr zoom')
hl.bind(M .. ' + M', hl.dsp.exec_cmd 'pypr wall next')
