# VSCodium

The config lives in `editor/`. `scripts/vscodium.sh` (sourced by `main.sh`, or run on its own;
skipped without `vscodium-bin`) links `VSCodium/User/settings.json` and `keybindings.json` to it,
runs `editor/setup.mjs`, which builds them and installs `editor/extensions.txt` and `editor/extensions/`,
and hands `/opt/vscodium-bin/resources/app` to you. Nothing should need clicking
on first launch: Custom UI Style patches and restarts VSCodium once on its own.

## Why
- `VSCodium/` is VSCodium's own folder, mostly caches and storage it writes itself; the config is
  kept apart in `editor/`, so that folder can be deleted, and VSCodium reads it through links.
- `editor/settings.json` and `keybindings.json` are built by `setup.mjs` from `settings/`, `keybindings/`
  and `css/`: VSCodium has no way to include other files, and one file had grown past 700 lines. The
  keys are not declared in the extension's `package.json`: VSCodium orders two extensions' keybindings
  arbitrarily, and vscode-neovim binds `j`, `k` and `za` in every list. The stylesheet is plain CSS in
  `css/`, turned into selector/declaration pairs, in file name order, which is the order of the rules.
- It was a separate extension, neovim.codium, meant to be published, with feature switches and a block
  that its install script merged into personal settings. Nothing in it was for anyone else, so it moved
  back into `editor/`; its internal id `nerdninja420.neovim-codium` stays, as nbvim's window scripts
  find its status bar items by it.
- VSCodium writes into settings.json and keybindings.json when something is changed from its UI or by
  an extension. `setup.mjs` keeps a checksum in their headers and refuses to overwrite such a change
  (`--force` drops it). `editor.inlayHints.enabled`, which `<leader>lh` toggles there, and the theme
  keys thememode.sh writes are kept as found (`KEEP` in `setup.mjs`).
- Most of `settings.json` configures extensions, so without them the config looks unapplied.
- The local extension (`editor/extensions/`) is packed into a `.vsix` file and
  installed: VSCodium only loads extensions it installed.
- VSCodium starts without the sidebar. It restores the sidebar from the last session, no setting
  stops that, and it lays the window out before any extension or injected script runs: closing
  it from `neo-tree` left the window laid out around it for most of a second. So
  `setup.mjs --fixup` patches VSCodium's layout code to start with it hidden (both
  `workbench.desktop.main.js` and the untouched copy Custom UI Style rebuilds it from). Before the
  workbench loads, the main process (`mainImpl.js`) draws a skeleton of the last layout, with the
  sidebar as it was when the folder was last closed (and always for a folder it has not seen),
  so it is patched to draw none either. Should the patches stop matching, `neo-tree` still closes
  it, and `window/neo-tree-startup.js` hides it until then.
  VSCodium checks `workbench.desktop.main.js` against a checksum in `product.json` and otherwise
  says "Your VSCodium installation appears to be corrupt". Custom UI Style updates the checksum
  when it patches, but the sidebar patch comes after, so `setup.mjs --fixup` updates it too.
  `<leader>e` opens it on the active file, or on the first entry through `neotree.openAtTop`,
  and closes it from the explorer, like Neo-tree.
- `neotree.openAtTop` reveals the root folder before `list.focusFirst`: showing the explorer
  re-applies its saved tree state, focus included, in the background, and revealing the root
  waits for that and then clears the focus. Retrying focusFirst on a timer instead yanks the
  cursor back if you have already started moving.
- `lualine` draws lualine in the status bar; `css/30-lualine.css` styles its items
  by id and hides every other item. vscode-neovim does not share the mode, so
  `nvim/lua/custom/vscode/autocmds.lua` sends it on `ModeChanged`. The items show only while an
  editor is on screen. Its LSP list is the active extensions that start for the file's language
  (no API lists language servers), minus the Python ones that run none: debugpy, python,
  python-envs, jupyter.
- The status bar spans the window below the floating cards. `window/lualine-offset.js`, injected by
  Custom UI Style, measures the editor card, which CSS cannot, so the stylesheet can lift the bar
  into the card as its bottom row and extend the sidebar card and its icon row down beside it,
  like lualine beside neo-tree. It also stacks the collapsed panes (Outline, Timeline) on the
  icon row: VSCodium gives each a fixed slot taller than its header.
- The bar belongs to the editor, like a vim statusline to its window. With the panel open below,
  the panel takes the bar's row and the bar sits inside the editor card's bottom edge instead
  (`data-lualine-card="inset"`); `z-index: 30` keeps it above the editor's own layers. A
  maximized panel hides the editor, and the bar hangs under the panel.
- The panel's title bar (tabs and actions) is hidden. VSCodium still lays the content out below
  it, so the panel keeps 32px empty at the bottom; no setting hides the title properly.
- `nbvim` makes j/k stop on each cell's code and then its output, and za fold whichever it is on.
  j/k never move focus into an output: outputs live in a webview that confirms focus by a late
  message, after which VS Code moves focus back to that output even when j/k have moved on. So
  focus stays on the cell list, nbvim keeps the position itself and names it in a hidden status
  bar item's aria-label; `editor/window/nbvim-bars.js`, injected by Custom UI Style, turns that into the row
  class the side bar CSS keys on. Cell and part travel in one label: the selection and the status
  bar reach the window separately, and pairing VS Code's focused row with the part lit the wrong
  part for a frame on every move between cells. Every cell shows a grey side bar beside its code
  and its output, and the part j/k are on is lit.
- What the extension API cannot do, `editor/window/nbvim-act.js` (also injected) does in the window, asked
  through a second hidden status bar item: scroll by exact pixels (the API reveals whole cells
  only, and has no geometry) for `\` and for an output j/k land on, and fold for za (whether a
  part is folded is known only in the window, so it clicks the part's side bar, which toggles it).
  za runs in nbvim's queue behind j/k, so a fast `jza` folds where j went. The list has no
  scrolling API in the DOM either; act.js scrolls it with synthetic wheel events that also move
  sideways, which VS Code applies at once instead of smoothing like a mouse wheel. `\` jumps in
  one frame, as `<C-d>` does (VS Code reveals the cursor with a single scroll of the list); an
  output j/k land on is eased in over 120 ms. Every scroll is made after a frame is painted, not
  inside one: VS Code redraws a cell's editor at the next animation frame, and a scroll made
  inside one showed the list a frame ahead of the editor (a flicker in cells taller than the
  screen).
- A cell taller than the screen gets an editor cut to the screen, which VS Code moves along as the
  list scrolls, a frame late, and near the cell's end draws up to 22px (its status bar) above
  where the lines belong. So `\` measures the cursor once, at rest, against where the text would
  be unmoved, and jumps to that spot in the list; measuring every frame of a glide chased the
  late, shifted drawing and jumped.
- za on a part whose top is above the screen keeps what follows it in place, the folded part
  just above it (or at the top, when the part also runs past the bottom of the screen), and
  scrolls in the same frame the fold lands in, so nothing jumps.
- Custom UI Style applies a change by restarting VSCodium: it kills the main process and starts
  `codium` bare, which with `window.restoreWindows` "none" opened an empty window.
  `setup.mjs --fixup` patches the restart to pass the open folder and saved files, and the
  same `--user-data-dir` (the extension host's `VSCODE_CODE_CACHE_PATH` lies in it). Unsaved
  changes are still lost.
- VSCodium keeps the sidebar's width and the panel's height, also across restarts (set at
  startup, before any extension runs), with no setting or command to change them.
  `window/workbench-layout.js` drags their sashes back to VSCodium's defaults (300px, a third of the
  window) each time they open, so `<A-h/j/k/l>` resizing lasts until they close.
- `<A-h/j/k/l>` resize like tmux.nvim. `increase/decreaseViewSize` resize the focused part (the
  sidebar's width, the panel's height); `increase/decreaseViewWidth` and `Height` only ever an
  editor group, whatever has focus. The terminal passes them on via `commandsToSkipShell`.
- The explorer's neo-tree keys that need the focused entry (`-`, `|`, `K`) get it from
  `copyFilePath`, the clipboard put back after: the API cannot read the explorer's selection.
- `Developer: Reload Window` keeps the old Custom UI Style imports (the module stays cached);
  after "Custom UI Style: Reload" patches new ones in, it restarts VSCodium itself.
- On the cell list, `<S-Enter>` folds or unfolds the code or output j/k are on, as za does, and so
  does `<Enter>` on an output (an output has nothing to edit); in the editor `<S-Enter>` folds
  the cell's code too, leaving focus on the cell list as `<Esc>` would. `\` there tops the code (the cell, border and all)
  or output j/k are on, in one jump; it stops a scroll still going, like k's to an output. An
  output the mouse clicks into takes focus; `j`/`k`, `za` and `<Enter>` then continue from it and
  `<Esc>` goes back to the cell list on it (keybindings pass `notebookOutputFocused`, which nbvim
  ignores for 300ms after its own moves, as it trails behind them). Keys typed inside a nested
  iframe, like a Sage 3D graph, never reach VSCodium: notebook webviews drop re-sent untrusted key
  events. The python-sage template's graphs hand focus back to their output after each click and
  pass scrolling through until clicked.
- Startup is nvim-like: no restored windows, editors or terminals, and no hot exit, so quitting
  with unsaved changes asks to save them.
- The workbench grid and its split views clip with an inline `overflow: hidden`, which hides
  anything drawn into the status bar row; the stylesheet unclips them, but not the split views
  inside parts.
- APC (Customize UI++) is dead: 0.4.1 (Aug 2024) hooks the AMD loader that VS Code 1.94 replaced
  with ESM. Custom UI Style (`subframe7536.custom-ui-style`) took over its settings;
  `apc.listRow` and `apc.statusBar` have no equivalent and were dropped.
- Custom UI Style writes into the install dir. `pacman/hooks/90-vscodium-owner.hook` chowns it
  after every `vscodium-bin` install/upgrade, or the patch silently stops applying.
- It also asks Yes/No before its first patch and after every VSCodium upgrade.
  `editor/setup.mjs --fixup` rewrites that prompt to answer Yes, and
  `systemd/user/vscodium-extensions-fixup.path` re-runs the script whenever the extension list
  or the workbench script changes, since an update brings back the unpatched copy. Upgraded by
  pacman, the workbench script is root's until the hook's chown, which triggers nothing; Custom
  UI Style's re-patch after an upgrade does, and the restart it ends with starts patched.
- vscode-animations is injected by Custom UI Style from `~/.vscode-oss/vscode-animations.js`, a
  link the same script points at the installed version. The Open VSX build hard-codes APC as its
  install method and nags at startup; `custom-ui-style.extensions.config` patches that check out.
  `file://` imports must be plain strings: the `{type, url}` form only takes `https://`.
- `animations.Command-Palette` stays `None`: its CSS forces the closed palette to
  `display: block` and relies on `opacity: 0`, which VS Code 1.140's own close animation
  defeats, so the palette never disappears.
- vscode-neovim's cmdline titles (`Cmdline`, `Search`, as in noice.nvim) are patched by
  `setup.mjs --fixup`, not by Custom UI Style: `extensions.experimental.affinity` runs
  vscode-neovim in its own extension host, and Custom UI Style skips it as "No such extension".
- Custom UI Style patches every `extensions.config` entry onto the original file, so two entries
  for the same file leave only the last one applied.
- `python.analysis.*` are Pylance settings; Pylance is not on Open VSX.
- Open VSX only has the universal Python builds, without `python-env-tools/bin/pet`, so Python
  Environments says any interpreter path "could not be resolved". `vscodium.sh` builds pet with
  cargo and `setup.mjs --fixup` links it into the extension.

## Recurring operations
- Change settings, keys or CSS in `editor/settings/`, `keybindings/` or `css/`, then run
  `editor/setup.mjs --build`. A change made in VSCodium's settings or keybindings UI: copy it into a
  part, then `setup.mjs --build --force`.
- A build that changes a `custom-ui-style.*` setting (any CSS) re-patches and restarts VSCodium on
  its own, as an empty window (no restored windows): save open files first. After changing a file
  it imports, run "Custom UI Style: Reload".
- After changing `editor/extensions/`, or pulling a change to it, run `editor/setup.mjs` (packs and
  reinstalls it) and reload the window: VSCodium runs the installed copy, not the one in this repo.
- Customizations gone after an update: check `/opt/vscodium-bin/resources/app` is yours, then
  run "Custom UI Style: Reload". "Rollback" restores the stock files.
- A patch regex in `extensions.config` that leaves a syntax error breaks that extension; Custom UI
  Style keeps the original next to it as `*.custom-ui-style.js`.
