# Architecture

How the extension's features start, how they reach the window, and the invariants that must hold. The layout is in
the [README](../README.md).

## Two halves

A feature can have code in two places that cannot call each other:

```
extension host                        window
extensions/<feature>/index.js         window/<feature>-<job>.js
  the extension API                     the DOM, nothing else
  no DOM, no geometry                   no API
         │                                  ▲
         └── hidden status bar item ────────┘
             its aria-label is the message
```

The extension host has the API and no DOM. The window has the DOM and no API. A status bar item's `aria-label` is
the one thing the extension can set and the window can see, so the features talk through hidden items, watched with
a `MutationObserver`. `nbvim` uses two of them: one for its position, one for requests.

A status bar item's id in the DOM is the extension's id, then the id given to `createStatusBarItem`, so the window
scripts and the CSS depend on the extension's name: `nerdninja420.neovim-codium` stays, whatever the folder is called.

## Starting

`activationEvents` is `*`: `lualine` has to draw and `neo-tree` has to close the sidebar as early as possible.
`extension.js` starts each feature inside a `try`, so one that fails leaves the others running.

There are deliberately no `extensionDependencies`. VSCodium activates dependencies first, so depending on
vscode-neovim would hold `neo-tree` and `lualine` back until Neovim has booted.

## Installed files

Past the extension host and the window there is a third place: VSCodium's and other extensions' installed files. What
neither of the others can reach is patched there by `setup.mjs --fixup`. That is the least stable of the three, so
each patch finds its target with a pattern, checks for its own marker, and is skipped with a warning when the pattern
no longer matches.

## Invariants

**The extension never writes to settings.json or keybindings.json.** `setup.mjs` builds them, and only when it is run.

**Colours come from `css/00-palette.css`.** Every other rule uses a `--codium-*` variable falling back to a theme
colour, so without the palette the theme fills in.

**`contributes.keybindings` stays empty.** Every key is in `keybindings/`, built into keybindings.json: VSCodium
orders two extensions' keys arbitrarily, and vscode-neovim binds `j`, `k` and `za` in every list.
