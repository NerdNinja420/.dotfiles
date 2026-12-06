#!/usr/bin/env bash
# menu-mode.sh — the picker-of-pickers, as a rofi script mode.
#
# A custom modi rather than -dmenu so the mode-switcher under the search bar
# shows this mode's title (display-menu in menu.rasi), the way every other
# picker here does. It stays flat on purpose: selecting an entry launches that
# picker's own script, which owns its rofi invocation and its own .rasi (the
# wallpaper grid, powermenu's confirm step, emoji's built-in modi). None of
# that is reproduced here.
#
# The chosen command is written to $MENU_CHOICE_FILE rather than run directly,
# so the launcher can start it only once this rofi has exited — otherwise the
# two briefly fight over the display.
#
# Adding a picker is one line in PICKERS: "<icon> name — description|command".
# Wrap the icon in <span foreground='@colour'> to tint it; the colour names are
# the Catppuccin accents below and follow whichever flavor is active.

SCRIPTS="$HOME/.config/rofi/scripts"
FLAVOR_FILE="$HOME/.local/share/nvim/catppuccin-flavor"
# ── palette ───────────────────────────────────────────────────────────────────
# Self-contained on purpose: the rofi themes carry only semantic colours
# (background/accent/urgent), and reaching into another app's palette to borrow
# accents would couple this to that app's file layout.
declare -A PALETTE
case "$(cat "$FLAVOR_FILE" 2>/dev/null || echo macchiato)" in
  latte)  PALETTE=([red]=#d20f39 [peach]=#fe640b [yellow]=#df8e1d [green]=#40a02b
                   [teal]=#179299 [sky]=#04a5e5 [blue]=#1e66f5 [mauve]=#8839ef
                   [pink]=#ea76cb [lavender]=#7287fd) ;;
  frappe) PALETTE=([red]=#e78284 [peach]=#ef9f76 [yellow]=#e5c890 [green]=#a6d189
                   [teal]=#81c8be [sky]=#99d1db [blue]=#8caaee [mauve]=#ca9ee6
                   [pink]=#f4b8e4 [lavender]=#babbf1) ;;
  mocha)  PALETTE=([red]=#f38ba8 [peach]=#fab387 [yellow]=#f9e2af [green]=#a6e3a1
                   [teal]=#94e2d5 [sky]=#89dceb [blue]=#89b4fa [mauve]=#cba6f7
                   [pink]=#f5c2e7 [lavender]=#b4befe) ;;
  *)      PALETTE=([red]=#ed8796 [peach]=#f5a97f [yellow]=#eed49f [green]=#a6da95
                   [teal]=#8bd5ca [sky]=#91d7e3 [blue]=#8aadf4 [mauve]=#c6a0f6
                   [pink]=#f5bde6 [lavender]=#b7bdf8) ;;
esac

# Fields: icon | colour | name | description | command.
# The markup and the — column are built in emit(), so a row here stays readable
# and adding one never means hand-counting spaces.
PICKERS=(
    "󰀻|blue|Apps|launch an application|rofi -show drun"
    # ── Files  ─────────────────────────────────────────
    "󰈙|pink|Pdf|open a PDF from the notes tree|pypr show pdfs"
    # ── Capture / visuals ─────────────────────────────────────────
    "󰹑|sky|Screenshot|capture a region, output or window|$SCRIPTS/screenshot/screenshot"
    "󰸉|mauve|Wallpaper|set the wallpaper for the active flavor|$SCRIPTS/wallpaper/wallpaper"
    "󰏘|lavender|Theme|switch Catppuccin flavor|$SCRIPTS/theme/pick"
    # ── Text / clipboard ──────────────────────────────────────────
    "󰅇|green|Clipboard|paste from the cliphist history|$SCRIPTS/clipboard/clipboard"
    "󰞅|yellow|Emoji|copy an emoji|$SCRIPTS/emoji/emoji"
    "|peach|Gitemoji|copy a commit message prefix|$SCRIPTS/gitemoji/gitemoji.sh"
    "󰓆|teal|Spell|find a word from a rough spelling|pypr show spell"
    # ── reference ─────────────────────────────────────────
    "󰌌|teal|Keybindings|browse the keyb bindings|$SCRIPTS/keybindings/keybindings"
    # ── System ────────────────────────────────────────────────────
    "󰐥|red|Power|lock, suspend, reboot, shut down|$SCRIPTS/powermenu/powermenu"
)

# Width of the longest name, so the — column lines up whatever is added.
WIDTH=0
for _e in "${PICKERS[@]}"; do
  IFS='|' read -r _ _ _name _ _ <<<"$_e"
  (( ${#_name} > WIDTH )) && WIDTH=${#_name}
done

# Hand rofi "plain\0display\x1f<markup>": it matches and returns the plain
# text, so filtering covers the whole line and the dispatch never parses markup.
emit() {
  local entry icon colour name desc
  printf '\0prompt\x1fPickers\n'
  printf '\0markup-rows\x1ftrue\n'
  printf '\0no-custom\x1ftrue\n'
  for entry in "${PICKERS[@]}"; do
    IFS='|' read -r icon colour name desc _ <<<"$entry"
    printf '%s\0display\x1f%s\n' \
      "$(printf '%s  %-*s — %s' "$icon" "$WIDTH" "$name" "$desc")" \
      "$(printf "<span foreground='%s'>%s</span>  <b>%-*s</b> — %s" \
          "${PALETTE[$colour]}" "$icon" "$WIDTH" "$name" "$desc")"
  done
}

# RETV=0: rofi is asking for the entries.
if [[ "${ROFI_RETV:-0}" -eq 0 ]]; then
  emit
  exit 0
fi

# RETV=1: a picker was chosen. Record it and print nothing, which closes rofi.
for entry in "${PICKERS[@]}"; do
  IFS='|' read -r icon colour name desc cmd <<<"$entry"
  if [[ "$(printf '%s  %-*s — %s' "$icon" "$WIDTH" "$name" "$desc")" == "$1" ]]; then
    [[ -n ${MENU_CHOICE_FILE:-} ]] && printf '%s\n' "$cmd" > "$MENU_CHOICE_FILE"
    break
  fi
done
exit 0
