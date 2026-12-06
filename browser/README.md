# browser

Zen's config. The why behind most of `zen/` is in `zshrc/setup/lessons/theme-live-reload.md`.

- `zen/`: Zen itself. `zen/install` links it into Zen, and `zshrc/setup/scripts/main.sh` runs it
  in `post_install`. It must run again after reinstalling zen-browser-bin, which replaces its
  directory and the links in it, and after renaming anything it links, since it also removes
  links into this checkout whose target is gone. Zen reads the links when it starts, so a Zen
  started before `install` ran has none of it until a restart. `zen/install --help` has the list.
  - `user.js`: prefs.
  - `styles/`: `userChrome.css` and `userContent.css`, which take their colors from `palette/`,
    one file per Catppuccin flavor.
  - `scripts/`: run in each browser window: `tabtree.js` gives the tab sidebar neo-tree keys
    (Ctrl+e), `urlbar.js` makes Tab accept a completion.
  - `autoconfig/`: `zen.cfg` runs when Zen starts: it swaps the palette when the flavor changes
    and loads `scripts/`. `autoconfig-zen.js` points Zen at it. Both are linked into
    `/opt/zen-browser-bin` as `zen.cfg` and `defaults/pref/autoconfig-zen.js`, which is root's,
    so `install` asks for sudo for those links and for removing broken ones there.

## Formatting

Prettier with nvim's config, then Biome's lint fixes (`biome.json`):

```sh
prettier --config ~/.config/prettier/.prettierrc --write .
biome lint --write .
```

Biome skips `zen/styles/`: its CSS parser rejects Firefox's own syntax there (`-moz-pref()`,
XUL elements). `zen.cfg` is JavaScript under AutoConfig's `.cfg` name, which neither picks up.
