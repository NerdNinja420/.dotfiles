#!/bin/bash

bar="▁▂▃▄▅▆▇█"
dict="s/;//g"

bar_length=${#bar}

for ((i = 0; i < bar_length; i++)); do
	dict+=";s/$i/${bar:$i:1}/g"
done

config_file="/tmp/bar_cava_config"
cat >"$config_file" <<EOF
[general]
bars = 16
# Default is 60. A 16-bar meter looks the same at 30, and waybar repaints
# its label half as often.
framerate = 30
# After 3s of silence cava stops doing FFT entirely and just polls for
# input once a second. It wakes the moment audio returns.
sleep_timer = 3

[input]
method = pipewire
source = auto

[output]
method = raw
raw_target = /dev/stdout
data_format = ascii
ascii_max_range = 7

[color]
gradient = 1

gradient_color_1 = '#8bd5ca'
gradient_color_2 = '#91d7e3'
gradient_color_3 = '#7dc4e4'
gradient_color_4 = '#8aadf4'
gradient_color_5 = '#c6a0f6'
gradient_color_6 = '#f5bde6'
gradient_color_7 = '#ee99a0'
gradient_color_8 = '#ed8796'
EOF

pkill -f "cava -p $config_file"

# gawk replaces the old sed: it maps digits to bar glyphs *and* drops frames
# identical to the last one. During silence every frame is the same, so waybar
# stops being handed redundant updates to repaint.
cava -p "$config_file" | gawk -v bars="$bar" '
	BEGIN { split(bars, ch, "") }
	$0 != prev {
		prev = $0
		gsub(/;/, "")
		out = ""
		for (i = 1; i <= length($0); i++) out = out ch[substr($0, i, 1) + 1]
		print out
		fflush()
	}'

