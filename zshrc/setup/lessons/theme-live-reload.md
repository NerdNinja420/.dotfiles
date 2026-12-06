# Live theme switching (rofi/scripts/theme/thememode.sh)

Nothing gets restarted — every app is repainted in place. Signal (`btop`, `hyprctl
reload`, `swaync-client --reload-css`), socket (`kitty @ set-colors`), or the two
below, which needed real work.

## Why

### oh-my-posh — the already-drawn prompt kept the old colors

- [] `zshrc/zshrc.zsh` defines `TRAPWINCH`; `thememode.sh` broadcasts it:
    `pkill -WINCH -u "$USER" -x zsh`
    # omp bakes PS1 into a static string in its precmd hook and unsets PROMPT_SUBST,
    # so the trap must re-render (`_omp_get_prompt`) before redrawing
    # WINCH not USR1: USR1's default action would kill any zsh without the trap

- [] the DOT in `zle .reset-prompt` is required, don't "clean it up"
    # zsh-vi-mode wraps the reset-prompt widget into a no-op; the dot calls the
    # builtin directly. Symptom: PS1 updates correctly, screen never repaints.

### Zen — used to need a full browser restart

Shared, in `~/.config/browser/zen`: the palette, the AutoConfig bridge, and the
var-based userChrome/userContent. The only optional machine-specific piece is
`styles/machine.css`, symlinked into the profile when it exists. zen.cfg
registers it after the palette so it has the last word, and skips it when
absent — which is the state on both machines today.

Zen is only restarted where the bridge is not installed:

    if [[ ! -e /opt/zen-browser-bin/zen.cfg ]] && pgrep -x zen-bin; then ... restart ... fi

Keyed on the bridge, not the distro, so a machine gets the right behaviour from
what is actually installed on it — install the bridge and the restart stops.

- [] to enable it on a new machine: `zshrc/setup/scripts/main.sh` post_install runs
     `browser/zen/install`, which asks for sudo for /opt/zen-browser-bin; then restart Zen
     once, after that switches are live
- [] renaming a linked file leaves a broken link in /opt/zen-browser-bin or the profile, and
     a Zen started in between has no bridge at all: run `install`, which removes those links
     as well, then restart Zen

- [] never hardcode Zen's profile root either. Zen >= 1.22 follows XDG and creates
     `~/.config/zen`, but keeps using a legacy `~/.zen` when one already exists, so
     old installs stay on it. Both machines were migrated to `~/.config/zen`
     (2026-09-22, `mv ~/.zen ~/.config/zen` with Zen closed — the ini files hold
     only relative paths, so nothing else needed fixing). `install` only
     looks in `~/.config/zen` now.

- [] `zen-keyboard-shortcuts.json` is deliberately NOT linked into dotfiles. Zen
     rewrites it itself whenever `zen.keyboard.shortcuts.version` bumps
     (`ZenKeyboardShortcuts.mjs` → `_saveShortcuts()` → `IOUtils.writeJSON`), so a
     symlink means the browser dirties the repo on every update. It is profile
     state now, like history and cookies.

- [] Zen's application directory is /opt/zen-browser-bin, written out in `browser/zen/install`
     and thememode.sh: every machine installs zen-browser-bin (`packages.txt`). The other AUR
     packages use /opt/zen-browser or /usr/lib/zen-browser; switching to one means changing both.

- [] no hex literals in `~/.config/browser/zen/styles/user{Chrome,Content}.css`, only `var(--ctp-*)`
    # Firefox reads userChrome.css exactly once per session, so a flavor cannot live there

- [] colors come from `~/.config/browser/zen/styles/palette/catppuccin-<flavor>.css`;
     `/opt/zen-browser-bin/zen.cfg` (AutoConfig) registers one as a USER_SHEET and swaps it when
     `~/.local/share/nvim/catppuccin-flavor` changes
    # USER_SHEET applies to chrome AND content docs, so one file themes the UI and about: pages
    # AutoConfig, not an extension: privileged JS on a release build, no add-on signing
    # one file per flavor, not a current_theme.css symlink — the sheet service caches by URI

- [] the palette is only half of it — Zen's own light/dark must match, or you get
     its dark-theme text on a latte background (unreadable). Two levers, need both:
    `color-scheme: var(--ctp-scheme)` in userChrome/userContent (fixes UA defaults:
    CanvasText, form controls, scrollbars)
    `browser.theme.{toolbar,content}-theme` pinned by zen.cfg (fixes Zen's own theme)
    # the prefs default to 2 = follow the desktop portal, which can disagree with the flavor
    # zen.cfg re-asserts them every tick, not once: the theme system rewrites them
    # during its own startup, after AutoConfig has run

- [] Zen builds its whole palette with `light-dark()` from two seeds that are NOT
     ours by default — pin both in userChrome.css or latte is unreadable:
    `--zen-primary-color` defaults to `AccentColor`, the DESKTOP accent
    `--toolbox-textcolor` is computed in Zen's JS from its own toolbar background
    # --toolbox-textcolor feeds --toolbar-color, --toolbar-field-color, folder and
    # workspace labels — it was the invisible text in latte
    # AccentColor is also why the same config looked different on Fedora vs Arch

- [] the search-box rectangle is `--zen-toolbar-element-bg`, which Zen builds as a
     translucent tint OF `--toolbox-textcolor` (8% light / 15% dark) — so theming the
     text colour turns every toolbar element into a wash of it. Pin it to a surface.
    # also pin --zen-urlbar-background-{base,transparent} for the expanded urlbar
    # NB the element is `.urlbar-background` (class), not `#urlbar-background` (id) —
    # an id rule for it silently matches nothing in Zen

- [] menus/popups escape everything else — toolkit/popup.css sets
     `:is(menupopup, panel) { color-scheme: light dark }` (re-reads the DESKTOP
     preference, discarding the scheme forced on :root) and then uses the raw system
     colors `Menu` / `MenuText` / `ThreeDShadow`. On a light desktop that is plain
     white whatever the flavor. Re-force color-scheme and `--panel-*` on those.

- [] the floating urlbar fallback: pin `--zen-urlbar-background-{base,transparent}`
    # zen-omnibox.css falls back to a hardcoded #fbfbfb in light mode, because
    # `zen.theme.acrylic-elements` defaults to FALSE so the transparent variant is
    # never defined. Which branch you get depends on the Zen build and on what the
    # desktop reports for prefers-reduced-transparency — hence Fedora-only.

- [] Zen decides light/dark in THREE more places, all of which had to be pinned or
     latte came out light-text-on-light. In cascade order, outermost first:
    `--toolbar-color-scheme` — Zen JS writes it inline on :root; drives the toolbox
    `:root[zen-should-be-dark-mode] #browser { color-scheme }` — its own dark-mode attr
    `<zen-workspace>` — PER-WORKSPACE inline style carrying both color-scheme and
    its own `--toolbox-textcolor: rgba(255,255,255,.8)`
    # an inline style on a descendant beats anything inherited from :root, so the
    # :root block alone is never enough — re-assert on zen-workspace/zen-folder/tabs

- [] the FirefoxColor extension is installed and enabled. Extensions apply themes at
     RUNTIME via browser.theme.update(), which does NOT change extensions.activeThemeID,
     so nothing in about:addons or Zen's picker shows it. Overridden via the --lwt-* block.

- [] `toolkit.legacyUserProfileCustomizations.stylesheets` must be true or NONE of
     this chrome theming loads and Zen just renders its own look. It is set in
     browser/zen/user.js. It was missing there for a long time and only true on
     Fedora because it had been set by hand in that profile — which is the entire
     reason Arch "worked fine" and showed no rectangle: it was never loading the CSS.
    # prefs.js is only rewritten on shutdown, so after adding it expect one more
    # full restart before it reads true

- [] the "rectangle" is not a bug so much as a choice: Zen builds its chrome from
     translucent color-mix values (the glass look) and this theme replaces them
     with solid palette colours, so a solid block appears where Zen wanted glass.
     Deliberate — the goal is the flat catppuccin/zen-browser look. Undo by
     tinting instead of replacing (color-mix against transparent).

- [] adding a color = add a `--ctp-*` var to all four palette files
     (and `--ctp-scheme: light|dark` is one of them)

- [] read Zen's own CSS before guessing: `unzip /opt/zen-browser-bin/browser/omni.ja` then grep
     `chrome/browser/content/browser/zen-styles/*.css`

- [] needs `toolkit.legacyUserProfileCustomizations.stylesheets = true` (in `~/.config/browser/zen/user.js`)

### VSCodium

- [] the theme is `workbench.colorTheme` and `workbench.iconTheme` in `editor/settings.json`, which
     thememode.sh rewrites; VSCodium applies a settings.json change at once, no reload
    # KEEP in editor/setup.mjs, so a build leaves what thememode.sh wrote
    # written in place, not with sed -i: the file is VSCodium's settings.json through a symlink
- [] colours that differ per flavor go in `catppuccin.customUIColors` under "all", by palette name
     ("pink 0.125" is pink at 12.5%), never in `workbench.colorCustomizations` under one theme's name
- [] `editor/css/00-palette.css` (the `--codium-*` colours the rest of `css/` uses) has a block per flavor: VSCodium puts the theme in a class on `.monaco-workbench`
     (`Catppuccin-catppuccin-vsc-themes-<flavor>-json`), matched case-insensitively
    # wrapped in :where(), so the blocks weigh no more than :root and an html:root rule still wins

### Wallpaper

- [] `_set_flavor` runs `wall-theme sync` (re-points the brightness-filtered set)
     and `pypr reload` re-reads the list — but neither repaints. thememode.sh then
     swaps the wallpaper itself, only when the current one left the active set
    # so macchiato -> mocha (both dark, same set) does not churn the wallpaper
    # compare by BASENAME, so the same file through a symlinked path still matches

## Recurring operations

### Install

- [] done by `zshrc/setup/scripts/main.sh` → `post_install`, which runs
     `browser/zen/install`. Restart Zen once after; from then on switches are live.

- [] re-run `install` after reinstalling zen-browser-bin — the application
     directory is replaced and takes both sudo symlinks with it. A plain upgrade leaves them alone.

- [] debug: `cat ~/.cache/zen-catppuccin.log` — zen.cfg appends every flavor change
     and every failure there. AutoConfig has NO visible error channel (Cu.reportError
     only reaches the Browser Console), so without that file a broken cfg looks
     exactly like "the theme just stopped working".
    # a silent no-op with no log line at all = the cfg never ran; check
    # `ls -l /opt/zen-browser-bin/{zen.cfg,defaults/pref/autoconfig-zen.js}`

- [] never let the stylesheet half and the pref half share a try block: an exception
     in one silently skipped the other, leaving Zen in its own theme with no clue why
    # and guard loadAndRegisterSheet with sheetRegistered() — re-registering a URI
    # throws, and AutoConfig can be evaluated more than once in a single process

- [] to reproduce without touching the live browser: `cp -a` the profile, delete
     `parent.lock`, and run `zen-browser --headless --no-remote -profile <copy>`

- [] to find WHICH element is off-theme, do not guess — probe from a temp copy of
     zen.cfg that logs from a `browser-delayed-startup-finished` observer:
    walk `getComputedStyle(el).colorScheme` from documentElement down to the bad
    element; the level where it flips is the culprit
    # elementFromPoint() is NOT enough: overlays carry pointer-events:none and it
    # walks straight past them (that is how the gradient layer hid for so long).
    # Enumerate every element whose getBoundingClientRect() contains the pixel.
    # `grim -g "$(hyprctl clients -j | ...)"` + PIL pixel sampling beats eyeballing;
    # my visual read of "the sidebar is lighter" was backwards, the samples were not.

- [] hyprctl on this box speaks LUA (hyprland.lua): `hyprctl dispatch focuswindow class:x`
     fails with a Lua parse error. Correct form: `hyprctl dispatch "hl.dsp.focus { direction = 'right' }"`
