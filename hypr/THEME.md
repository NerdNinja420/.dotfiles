# Theme System

The whole desktop runs one Catppuccin flavor at a time — `latte`, `frappe`, `macchiato`, or `mocha` — across
roughly fifteen applications. Switching is instant and requires no logout.

Everything is driven by one script: `~/.config/rofi/scripts/theme/thememode.sh`. Despite living under `rofi/`,
it is the system-wide switcher, not a Rofi-specific one. Rofi is just the UI it happens to be presented
through.

## The core idea

A single plain-text file records the active flavor:

```
~/.local/share/nvim/catppuccin-flavor     # contains one word, e.g. "macchiato"
```

Every application gets a **stable path** that never changes — usually named `current_theme` — which is a
symlink pointing at one of four per-flavor files. Each app's config references only the stable path. Switching
flavors means re-pointing the symlinks and telling each app to re-read its config.

```
                ~/.local/share/nvim/catppuccin-flavor
                                  │  "macchiato"
                                  ▼
                             thememode.sh
                                  │
              ┌───────────────────┼───────────────────┐
              ▼                   ▼                   ▼
       kitty/themes/       waybar/themes/      rofi/themes/
       current_theme      current_theme.css    current_theme.rasi
              │                 │                   │
              ▼                 ▼                   ▼
        catppuccin-        catppuccin-         catppuccin-
        macchiato.conf     macchiato.css       macchiato.rasi
```

The flavor file lives under `nvim/`'s data directory for historical reasons — Neovim was the first consumer.
It is now read by Hyprland, the lock script, and the switcher itself. Treat the location as an arbitrary but
fixed contract, not as something Neovim owns.

## The two entry points

### Interactive switching

`Super + Ctrl + P` (bound in `hypr/lua/bind/misc.lua`) runs `rofi/scripts/theme/pick`, which opens
`thememode.sh` as a Rofi custom mode. Rofi calls the script twice:

- With `ROFI_RETV=0`, it prints the four flavors with icons and a `✓` on the active one.
- With `ROFI_RETV=1 <flavor>`, it performs the switch.

The switch path ends in `exit 1` with stdout redirected to stderr — that is deliberate. It is how a Rofi
custom mode says "I'm done, close the menu" rather than "here is another list of entries."

### Boot initialization

`zshrc/zshrc.zsh` calls `thememode.sh --init` on TTY1, immediately before launching Hyprland:

```zsh
if [ "$TTY" = "/dev/tty1" ]; then
  ~/.config/rofi/scripts/theme/thememode.sh --init
  start-hyprland
fi
```

This exists because **every symlink the system depends on is gitignored**. On a fresh clone none of them
exist, so `--init` recreates them all from the saved flavor (defaulting to `macchiato`) before anything reads
them. It also writes `kitty/machine.conf` with per-machine (hostname) overrides, and restarts `xdg-desktop-portal-gtk`, which
may have started before the GTK symlinks existed.

## What `_set_flavor` links

`_set_flavor` is the shared core of both entry points. It only moves symlinks; it never reloads anything.

| App         | Stable path                                     | Read by                                    |
| ----------- | ----------------------------------------------- | ------------------------------------------ |
| kitty       | `kitty/themes/current_theme`                    | `include themes/current_theme`             |
| waybar      | `waybar/themes/current_theme.css`               | `@import` in `style.css`                   |
| rofi        | `rofi/themes/current_theme.rasi`                | `@theme` in `style.rasi` + 3 script styles |
| swaync      | `swaync/themes/current_theme.css`               | `@import` in `style.css`                   |
| zathura     | `zathura/themes/current_theme`                  | `include` in `zathurarc`                   |
| catzat      | `catzat/themes/current_theme`                   | `include` in `zathurarc`                   |
| lazygit     | `lazygit/config.yml`                            | the config file _is_ the symlink           |
| tmux        | `tmux/themes/current_theme.conf`                | `source-file` in `conf/plugins.conf`       |
| GTK2        | `gtk-2.0/gtkrc`                                 | the config file _is_ the symlink           |
| GTK3        | `gtk-3.0/settings.ini`                          | the config file _is_ the symlink           |
| GTK4        | `gtk-4.0/gtk.css`, `gtk-dark.css`, `assets`     | links into `/usr/share/themes/…`           |
| btop        | `btop/themes/current_theme.theme`               | `color_theme = "current_theme"`            |
| oh-my-posh  | `ohmyposh/themes/current_theme.toml`            | `oh-my-posh init` in `zshrc.zsh`           |
| Zen Browser | `<profile>/chrome/current-{chrome,content}.css` | `@import` in `user{Chrome,Content}.css`    |

Two of these deserve attention. **lazygit and GTK2/GTK3 have no include mechanism**, so the config file itself
is the symlink rather than a file containing a link — editing `lazygit/config.yml` directly writes through to
the flavor file. **Zen's links are relative** (`../../themes/…`) because they must live inside `chrome/` for
`@import` to resolve, and the profile directory name is randomized (`hkvcfupn.Default User`), so the script
globs for `*Default User`.

## Hyprland is the exception

Hyprland does not consume a symlink. Its config is Lua, so it reads the flavor file directly and generates
colors:

- `hypr/lua/config/theme/theme.lua` reads `catppuccin-flavor` and exposes the matching palette (all four are
  hardcoded as Lua tables, each color in both `rgb(…)` and bare-hex `…Alpha` forms, since Hyprland needs
  `rgba(RRGGBBAA)` for anything with opacity).
- `hypr/lua/config/theme/decoration.lua` consumes that palette for borders, blur, and groupbars — and as a
  side effect **writes `hypr/theme/colors.conf`**, a six-variable file that `hyprlock.conf` sources. Hyprlock
  is a separate binary with no Lua support, so this generated file is the bridge between the two.

This is why the switcher runs `hyprctl reload`: reloading re-executes the Lua config, which regenerates
`colors.conf` for the next lock screen. `hypr/theme/colors.conf` is gitignored and should never be edited by
hand — `decoration.lua` overwrites it on every reload.

`hypr/scripts/lock` also reads the flavor file directly, to decide whether to pick a lock wallpaper from the
bright or dark cache (`latte` → bright, everything else → dark).

## How each app is reloaded

Symlink swaps do not trigger inotify, so nothing reloads on its own. The switcher does it explicitly, and the
technique differs per app:

- **Hyprland** — `hyprctl reload`
- **Waybar** — full `pkill` + relaunch; `@import` is only resolved at startup, so a signal is not enough
- **swaync** — `swaync-client --reload-css`
- **kitty** — `kitty @ set-colors` over its control socket. Sockets are discovered by scraping `ss -xlH` for
  `@mykitty*`, since kitty appends its PID to the socket name
- **GTK** — `gsettings set` for the live theme/cursor/color-scheme, plus a `xdg-desktop-portal-gtk` restart
  for GTK4
- **cursor** — `hyprctl setcursor`; `gsettings` alone only reaches GTK apps, see below
- **tmux** — the most involved case: the Catppuccin plugin latches its `@thm_*` variables on first load, so
  they are each explicitly unset with `tmux set -gu` before the plugin is re-run and the status format
  re-applied
- **btop** — `pkill -USR1`
- **Zen** — killed and relaunched (`zen-bin`); no live CSS reload exists
- **Neovim** — `nvim --server … --remote-expr "execute('Catppuccin <flavor>')"` against every discoverable
  socket, best-effort

Everything is `|| true` or otherwise guarded, so a missing or not-running app never aborts the switch.

## System theme packages

Unlike every app above, GTK and the cursor are not themed from files in this repo — they come from installed
system packages. `packages.txt` carries all four flavors of each:

```
catppuccin-gtk-theme-{latte,frappe,macchiato,mocha}    -- /usr/share/themes/
catppuccin-cursors-{latte,frappe,macchiato,mocha}      -- /usr/share/icons/
```

Each package ships every accent for its flavor; this setup uses `lavender` throughout. The names the switcher
constructs are therefore `catppuccin-<flavor>-lavender-standard+default` for GTK and
`catppuccin-<flavor>-lavender-cursors` for the pointer. `_set_flavor` checks `~/.local/share/themes/` before
`/usr/share/themes/`, so a locally built theme wins over the packaged one.

If a flavor's package is missing, GTK4 fails **silently**: the `if [[ -n "$gtk4" ]]` guard finds no source
directory, skips the relink, and `gtk-4.0/gtk.css` keeps pointing at whatever flavor it last resolved. GTK3
and the cursor are noisier only in the sense that `gsettings` ends up naming a theme that does not exist, and
GTK falls back to its default. Neither case aborts the switch. If a flavor looks stale after switching, check
that its package is installed before suspecting the script.

## The cursor needs `hyprctl setcursor`

The cursor is the one thing `gsettings` cannot fully drive. `gsettings set cursor-theme` reaches GTK
applications, but the pointer drawn over the desktop and over most Hyprland surfaces belongs to **the
compositor**, and Hyprland will not re-read it on `hyprctl reload`.

`hypr/lua/config/env.lua` exports `XCURSOR_THEME` and `HYPRCURSOR_THEME`, which covers the boot path — but
`hl.env` writes `env = …` into the Hyprland config, and those variables are exported to _child processes_, not
into the compositor's own environment. So they fix the cursor at launch and can do nothing afterwards.

The live control is `hyprctl setcursor <theme> <size>`, which the switcher calls right after the `gsettings`
block. Both mechanisms must name the same theme, so `env.lua` and the `CURSOR` map in `thememode.sh` have to
be kept in step — as do the `gtk-cursor-theme-name` lines inside `gtk-2.0/themes/*.gtkrc` and
`gtk-3.0/themes/*.ini`, which hardcode the cursor theme per flavor.

Note that `dark` and `light` are _accents_ in Catppuccin's cursor set, sitting alongside `lavender`, `blue`,
and the rest — not brightness variants of a flavor. Naming `catppuccin-<flavor>-dark-cursors` therefore gives
a nearly identical pointer across all four flavors, which reads as "the cursor never changes." Using the
`lavender` accent instead matches the GTK theme and makes the flavor switch visible.

These packages ship both XCursor data and a hyprcursor `manifest.hl`, so `HYPRCURSOR_THEME` resolves natively
rather than falling back to XCursor.

## Adding an application

1. Create `<app>/themes/catppuccin-{latte,frappe,macchiato,mocha}.<ext>` — four files, one per flavor.
2. Point the app's config at a stable path, ideally via the app's own include/import directive.
3. Add one `ln -sf` line to `_set_flavor` in `thememode.sh`.
4. Add a reload step to the `RETV=1` section, guarded so it cannot fail the switch.
5. Add the stable path to `.gitignore` — `*/themes/current_theme` and `*/themes/current_theme.*` already cover
   the common naming, so following that convention means no change is needed.

Test with `thememode.sh --init` from a fresh state, since that is the path a new clone takes.

## Adding a flavor

Catppuccin has exactly four flavors, so this only applies to a non-Catppuccin scheme. It would require
touching, at minimum: the `ICONS`/`LABELS`/`GTK3`/`CURSOR`/`COLOR_SCHEME` maps and the `for flavor in …` loop
in `thememode.sh`, the `palettes` table in `hypr/lua/config/theme/theme.lua`, and one new theme file per app
in the table above. The flavor name is a bare string with no validation anywhere — an unrecognized value in
the flavor file causes each consumer to fall back to `macchiato` independently.

## Why everything is gitignored

The symlinks are machine state, not configuration. Committing them would mean the repo carries a hardcoded
flavor, and a `git pull` after switching would conflict on every one of them. `.gitignore` covers the
symlinks, `hypr/theme/colors.conf`, `kitty/machine.conf`, and the Zen profile links — all recreated by
`thememode.sh --init` at boot. The four per-flavor source files for each app are committed; the pointer to the
active one never is.
