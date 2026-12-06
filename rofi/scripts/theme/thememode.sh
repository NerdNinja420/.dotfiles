#!/usr/bin/env bash
# Catppuccin flavor switcher — Rofi custom mode + boot init
# Usage:  thememode.sh --init          (Called before hyprland lanuches)
#         ROFI_RETV=0 thememode.sh     (Rofi: output entries)
#         ROFI_RETV=1 thememode.sh F   (Rofi: switch to flavor F)

DOTFILES="$HOME/.config"
CURRENT_FILE="$HOME/.local/share/nvim/catppuccin-flavor"
DEFAULT_FLAVOR="macchiato"

declare -A ICONS=([latte]="󰖙" [frappe]="󰖔" [macchiato]="󰖔" [mocha]="󰖔")
declare -A LABELS=([latte]="Latte" [frappe]="Frappé" [macchiato]="Macchiato" [mocha]="Mocha")
declare -A GTK3=(
    [latte]="catppuccin-latte-lavender-standard+default"
    [frappe]="catppuccin-frappe-lavender-standard+default"
    [macchiato]="catppuccin-macchiato-lavender-standard+default"
    [mocha]="catppuccin-mocha-lavender-standard+default"
)
declare -A CURSOR=(
    [latte]="catppuccin-latte-lavender-cursors"
    [frappe]="catppuccin-frappe-lavender-cursors"
    [macchiato]="catppuccin-macchiato-lavender-cursors"
    [mocha]="catppuccin-mocha-lavender-cursors"
)
declare -A COLOR_SCHEME=(
    [latte]="prefer-light"
    [frappe]="prefer-dark"
    [macchiato]="prefer-dark"
    [mocha]="prefer-dark"
)

# ── Update all per-app symlinks ──────────────────────────────────────────────
_set_flavor() {
    local f="$1"

    ln -sf "$DOTFILES/kitty/themes/catppuccin-${f}.conf"         "$DOTFILES/kitty/themes/current_theme"
    ln -sf "$DOTFILES/waybar/themes/catppuccin-${f}.css"         "$DOTFILES/waybar/themes/current_theme.css"
    ln -sf "$DOTFILES/rofi/themes/catppuccin-${f}.rasi"          "$DOTFILES/rofi/themes/current_theme.rasi"
    ln -sf "$DOTFILES/swaync/themes/catppuccin-${f}.css"         "$DOTFILES/swaync/themes/current_theme.css"
    ln -sf "$DOTFILES/zathura/themes/catppuccin-${f}.zathurarc"  "$DOTFILES/zathura/themes/current_theme"
    ln -sf "$DOTFILES/zathura/themes/catppuccin-${f}.zathurarc"  "$DOTFILES/catzat/themes/current_theme"
    ln -sf "$DOTFILES/lazygit/themes/catppuccin-${f}.yml"        "$DOTFILES/lazygit/config.yml"
    # bat has no include directive and picks its theme by name, so the whole
    # config is the theme file, as with lazygit.
    ln -sf "$DOTFILES/bat/themes/catppuccin-${f}.config"         "$DOTFILES/bat/config"
    ln -sf "$DOTFILES/tmux/themes/catppuccin-${f}.conf"          "$DOTFILES/tmux/themes/current_theme.conf"
    ln -sf "$DOTFILES/gtk-2.0/themes/catppuccin-${f}.gtkrc"      "$DOTFILES/gtk-2.0/gtkrc"
    ln -sf "$DOTFILES/gtk-3.0/themes/catppuccin-${f}.ini"        "$DOTFILES/gtk-3.0/settings.ini"
    local _gtk4_name="catppuccin-${f}-lavender-standard+default"
    local gtk4
    if   [[ -d "$HOME/.local/share/themes/${_gtk4_name}" ]]; then
        gtk4="$HOME/.local/share/themes/${_gtk4_name}/gtk-4.0"
    elif [[ -d "/usr/share/themes/${_gtk4_name}" ]]; then
        gtk4="/usr/share/themes/${_gtk4_name}/gtk-4.0"
    fi
    if [[ -n "$gtk4" ]]; then
        ln -sf "${gtk4}/gtk.css"      "$DOTFILES/gtk-4.0/gtk.css"
        ln -sf "${gtk4}/gtk-dark.css" "$DOTFILES/gtk-4.0/gtk-dark.css"
        rm -rf "$DOTFILES/gtk-4.0/assets"
        ln -sf "${gtk4}/assets"       "$DOTFILES/gtk-4.0/assets"
    fi
    ln -sf "$DOTFILES/btop/themes/catppuccin-${f}.theme"         "$DOTFILES/btop/themes/current_theme.theme"
    ln -sf "$DOTFILES/ohmyposh/themes/catppuccin-${f}.toml"      "$DOTFILES/ohmyposh/themes/current_theme.toml"
    # Qt (Kvantum) has no include/symlink hook either: the active theme is a key
    # in kvantum.kvconfig. Running Qt apps keep their style; new ones pick it up.
    sed -i "s/^theme=.*/theme=catppuccin-${f}-lavender/" "$DOTFILES/Kvantum/kvantum.kvconfig"
    # Ripes keeps its own light/dark switch (Ripes.conf color_scheme: 1 light, 2
    # dark) on top of the Qt style. Not in dotfiles, so only when Ripes has run.
    # QSettings is read at startup and written back on exit: a Ripes left open
    # across a switch keeps the old scheme and restores it when it quits.
    if [[ -f "$HOME/.config/Ripes/Ripes.conf" ]]; then
        local ripes_dark=true ripes_scheme=2
        [[ "${COLOR_SCHEME[$f]}" == "prefer-light" ]] && { ripes_dark=false; ripes_scheme=1; }
        sed -i -e "s/^color_scheme=.*/color_scheme=${ripes_scheme}/" \
               -e "s/^darkmode=.*/darkmode=${ripes_dark}/" "$HOME/.config/Ripes/Ripes.conf"
    fi

    # VSCodium applies its settings.json as it changes, and editor/setup.mjs keeps these keys when it
    # rebuilds the file. Written in place, so the file under its symlink stays.
    if [[ -f "$DOTFILES/editor/settings.json" ]]; then
        python3 - "$DOTFILES/editor/settings.json" "Catppuccin ${LABELS[$f]}" "catppuccin-${f}" <<'EOF' || true
import json, re, sys
path, theme, icons = sys.argv[1:]
with open(path, "r+", encoding="utf-8") as file:
    text = file.read()
    new = text
    for key, value in (("workbench.colorTheme", theme), ("workbench.iconTheme", icons)):
        new = re.sub(rf'^(  "{re.escape(key)}": ).*?,$', lambda m: m.group(1) + json.dumps(value, ensure_ascii=False) + ",",
                     new, count=1, flags=re.M)
    if new != text:
        file.seek(0)
        file.write(new)
        file.truncate()
EOF
    fi

    # GTK4/libadwaita apps and the portals read gsettings, not settings.ini. Here, not only
    # on a switch, so --init also sets them on a fresh install (dconf starts out Adwaita).
    gsettings set org.gnome.desktop.interface gtk-theme    "${GTK3[$f]}"         || true
    gsettings set org.gnome.desktop.interface icon-theme   "Catppuccin-SE"       || true
    gsettings set org.gnome.desktop.interface cursor-theme "${CURSOR[$f]}"       || true
    gsettings set org.gnome.desktop.interface color-scheme "${COLOR_SCHEME[$f]}" || true
    gsettings set org.gnome.desktop.interface font-name    "JetBrainsMono Nerd Font 10" || true

    # Zen Browser needs no symlink here: browser/zen/autoconfig/zen.cfg watches
    # CURRENT_FILE (written just below) and swaps the registered palette sheet
    # inside the running browser. See zshrc/setup/lessons/theme-live-reload.md.

    mkdir -p "$HOME/.local/share/nvim"
    echo "$f" > "$CURRENT_FILE"

    # Re-point the theme-filtered wallpaper set at the new flavor (latte = light
    # walls, rest = dark). Must run after CURRENT_FILE is written — that file is
    # what wall-theme reads to decide which set is active.
    "$DOTFILES/hypr/scripts/wall-theme" sync || true
}

# ── Live-reload the TUI layer (safe without a graphical session) ─────────────
# Split out of the Rofi path so --remote can reuse it. Everything here targets
# a process directly — tmux server, signals, nvim sockets — so it works over
# ssh, unlike the waybar/Zen restarts below, which kill a process and then fail
# to bring it back when there is no Wayland display to reconnect to.
_reload_tui() {
    local _f="$1" TMUX_CTP_PLUGIN _var _mod sock

    # Tmux: unset locked @thm_* vars so the plugin can re-initialize from new flavor
    TMUX_CTP_PLUGIN="$HOME/.config/tmux/plugins/tmux/catppuccin.tmux"
    if tmux info &>/dev/null; then
        tmux source-file "$HOME/.config/tmux/themes/current_theme.conf"
        for _var in bg fg rosewater flamingo pink mauve red maroon peach yellow green \
                    teal sky sapphire blue lavender subtext_1 subtext_0 \
                    overlay_2 overlay_1 overlay_0 surface_2 surface_1 surface_0 mantle crust; do
            tmux set -gu "@thm_${_var}" 2>/dev/null || true
        done
        for _mod in session application battery cpu uptime date_time directory host user; do
            tmux set -gu "@catppuccin_status_${_mod}_text_fg" 2>/dev/null || true
            tmux set -gu "@catppuccin_status_${_mod}_icon_fg" 2>/dev/null || true
        done
        if [[ -x "$TMUX_CTP_PLUGIN" ]]; then
            tmux run-shell "$TMUX_CTP_PLUGIN" || true
            sleep 0.3
        fi
        tmux set -g window-status-separator ""
        tmux set -g window-status-format \
            "#[fg=#{@thm_overlay_2},bg=default]#{@catppuccin_status_left_separator}#[fg=#{@thm_crust},bg=#{@thm_overlay_2}] #I #[fg=#{@thm_fg},bg=#{@thm_surface_0}] #W "
        tmux set -g window-status-current-format \
            "#[fg=#{@thm_mauve},bg=default]#{@catppuccin_status_left_separator}#[fg=#{@thm_crust},bg=#{@thm_mauve}] #I #[fg=#{@thm_fg},bg=#{@thm_surface_1}] #W "
        tmux refresh-client -S
    fi

    # Btop
    pkill -USR1 btop || true

    # oh-my-posh — repaint the prompt that is already on screen. omp bakes PS1 into
    # a static string in its precmd hook, so a running shell keeps the old colors
    # until it renders again; TRAPWINCH in zshrc.zsh re-renders and calls
    # `zle reset-prompt`. WINCH rather than USR1: its default action is "ignore", so
    # a zsh without the trap is left alone instead of killed.
    pkill -WINCH -u "$USER" -x zsh || true

    # Nvim: best-effort live reload across all running instances
    for sock in \
        "/tmp/nvim-$USER"/*/nvim.*.0 \
        "${XDG_RUNTIME_DIR:-/run/user/$UID}"/nvim.* \
        /tmp/nvim*.sock; do
        [[ -S "$sock" ]] && \
            nvim --server "$sock" --remote-expr "execute('Catppuccin ${_f}')" || true
    done
}

# ── Boot init: restore symlinks from saved flavor (called before Hyprland) ───
if [[ "$1" == "--init" ]]; then
    _set_flavor "$(cat "$CURRENT_FILE" 2>/dev/null || echo "$DEFAULT_FLAVOR")"

    # Machine-specific kitty overrides (globinclude machine.conf in kitty.conf).
    # Keyed on hostname: both machines run Arch. The ThinkPad's panel is 1366x768.
    case "$HOSTNAME" in
        thinkpad) printf 'font_size 10.0\nwindow_padding_width 8\n' > "$DOTFILES/kitty/machine.conf" ;;
        *)        : > "$DOTFILES/kitty/machine.conf" ;;
    esac

    # GTK4 portal may have started before symlinks were set; restart to pick up gtk.css
    systemctl --user restart xdg-desktop-portal-gtk 2>/dev/null || true

    exit 0
fi

# ── Remote flip: run over ssh so this box follows the client's flavor ────────
# TUI-only, and deliberately so: an ssh session has no handle on the graphical
# session here, so the waybar and Zen blocks in the Rofi path would pkill a
# running process and then fail to restart it, leaving the desktop with no bar
# and no browser. The symlinks and CURRENT_FILE that _set_flavor writes are
# what the TUIs actually read. Invoked from zshrc.zsh on login, off the
# $CATPPUCCIN_FLAVOR the client forwards. See zshrc/setup/lessons/remote-ssh.md §6.
if [[ "$1" == "--remote" ]]; then
    _rf="${2:-}"
    if [[ -z "${LABELS[$_rf]:-}" ]]; then
        echo "thememode: unknown flavor '${_rf}'" >&2
        exit 2
    fi
    # Already there: skip the symlink churn and the tmux/nvim round-trips.
    [[ "$_rf" == "$(cat "$CURRENT_FILE" 2>/dev/null)" ]] && exit 0
    _set_flavor "$_rf"
    _reload_tui "$_rf"
    exit 0
fi

# ── RETV=0: output entries ────────────────────────────────────────────────────
CURRENT="$(cat "$CURRENT_FILE" 2>/dev/null || echo "$DEFAULT_FLAVOR")"
if [[ "${ROFI_RETV:-0}" -eq 0 ]]; then
    for flavor in latte frappe macchiato mocha; do
        [[ "$flavor" == "$CURRENT" ]] && mark="  ✓" || mark=""
        printf "%s\x00display\x1f%s  %s%s\n" \
            "$flavor" "${ICONS[$flavor]}" "${LABELS[$flavor]}" "$mark"
    done
    exit 0
fi

# ── RETV=1: handle selection ──────────────────────────────────────────────────
# Redirect stdout → stderr so Rofi sees no output and closes on exit 1
exec 1>&2

FLAVOR="$1"
[[ -z "$FLAVOR" ]] && exit 1
[[ "$FLAVOR" == "$CURRENT" ]] && exit 1

_set_flavor "$FLAVOR"

# Hyprland (re-runs decoration.lua which regenerates theme/colors.conf for hyprlock)
hyprctl reload &

# Pyprland caches the wallpaper list at load; _set_flavor just re-synced the
# filtered directory underneath it, so make it re-read that list.
pypr reload || true

# ...but re-reading the list does not repaint anything, so the wallpaper on
# screen can still be from the old flavor's set (a dark one under latte). Swap it
# only when it no longer belongs to the new set — macchiato -> mocha share the
# dark set, and re-randomising there would churn the wallpaper for no reason.
# Compared by basename, so the same file reached through a symlinked path still
# matches.
_cur_wall="$(awww query 2>/dev/null | sed -n 's/.*currently displaying: image: //p' | head -1)"
if [[ -z "$_cur_wall" ]] ||
   ! "$DOTFILES/hypr/scripts/wall-theme" list | sed 's|.*/||' | grep -qxF "${_cur_wall##*/}"; then
    "$DOTFILES/hypr/scripts/random_wallpaper" &
fi

# Waybar (full restart required for @import to take effect)
if pkill -x waybar; then sleep 0.3; fi
waybar >/dev/null 2>&1 &
disown

# Swaync
swaync-client --reload-css || true


# Kitty — find actual socket (kitty appends PID: @mykitty-<pid>)
KITTY_THEME="$(realpath "$HOME/.config/kitty/themes/current_theme" 2>/dev/null)"
while IFS= read -r sock; do
    kitty @ --to "unix:$sock" set-colors --all --configured "$KITTY_THEME" &
done < <(ss -xlH 2>/dev/null | grep -oP '@mykitty\S*')

# Compositor cursor — gsettings only reaches GTK apps; Hyprland draws its own pointer
hyprctl setcursor "${CURSOR[$FLAVOR]}" 24 || true

# GTK4 portal — restart so it picks up new gtk.css (symlink swaps don't trigger inotify)
systemctl --user restart xdg-desktop-portal-gtk 2>/dev/null || true

# Zen Browser. Where the AutoConfig bridge is installed it watches CURRENT_FILE
# and repaints the running browser, so there is nothing to do here. Where it is
# not, the only way to pick up a flavor change is a restart. Keyed on the bridge
# rather than on the distro, so each machine gets the right behaviour from what
# is actually installed on it — install the bridge and the restart stops.
if [[ ! -e /opt/zen-browser-bin/zen.cfg ]] && pgrep -x zen-bin >/dev/null 2>&1; then
    pkill -x zen-bin || true
    sleep 0.8
    zen-browser &>/dev/null &
    disown
fi

_reload_tui "$FLAVOR"

notify-send -i "preferences-desktop-theme" \
    "Theme switched" "Catppuccin ${LABELS[$FLAVOR]:-$FLAVOR}" || true

exit 1
