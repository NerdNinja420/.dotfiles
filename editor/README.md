# editor

VSCodium's config, made to work like Neovim. VSCodium reads `settings.json` and `keybindings.json` through
links in `~/.config/VSCodium/User/`, which `zshrc/setup/scripts/vscodium.sh` makes; the why behind most of it
is in `zshrc/setup/lessons/vscodium.md`, and how each part of the extension works in `docs/`.

```
editor/
├── setup.mjs          builds the two .json files, installs extensions.txt and extensions/, patches VSCodium
├── extensions.txt     the Open VSX extensions setup.mjs installs
├── settings.json      built from settings/ and css/
├── keybindings.json   built from keybindings/
├── settings/          settings, one file per topic
├── keybindings/       keys, one file per feature; later files win
├── css/               Custom UI Style's stylesheet, in file name order; 00-palette.css holds every colour
│   └── webview/       the same for webviews (notebook outputs)
├── window/            scripts Custom UI Style injects into the window
├── extensions/        the extension: nbvim/, neo-tree/ and lualine/, each started by extension.js
└── docs/              how nbvim, neo-tree, lualine and the workbench changes work, and the architecture
```

The Neovim side, `<Esc>`, `\` and the mode for lualine, is in `nvim/lua/custom/vscode/`.

## Changing it

Edit `settings/`, `keybindings/` or `css/`, then `./setup.mjs --build`. A change to `css/` or `window/` makes
Custom UI Style patch VSCodium and restart it, as an empty window if VSCodium was open: save first. A change
to `extensions/` needs `./setup.mjs --local`, which packs and reinstalls it, then "Developer: Reload Window".

VSCodium writes into the built files when something is changed in its UI. `setup.mjs` then stops instead of
dropping the change: move it into a part, then `./setup.mjs --build --force`. The settings in its `KEEP` are
written there on purpose, by `<leader>lh` in nvim and by `rofi/scripts/theme/thememode.sh`, and keep their
value.

## setup.mjs

Run without arguments, it builds both files, installs everything in `extensions.txt`, packs `extensions/` with
`vsce` (hence Node.js) and installs it, sets up `vscodium-extensions-fixup.path` and applies the patches. The
path unit runs `setup.mjs --fixup` again whenever an extension or VSCodium is updated, since an update undoes
the patches. Custom UI Style and the patches write into `/opt/vscodium-bin`, which `vscodium.sh` hands to the
user.

## Formatting

Prettier with nvim's config, then Biome's lint fixes (`biome.json`):

```sh
prettier --config ~/.config/prettier/.prettierrc --write .
biome lint --write .
```

`settings.json` and `keybindings.json` are left to `setup.mjs` (`.prettierignore`).
