# nbvim

Vim-like notebooks. `j`/`k` stop on each cell's code and then its output, `za` folds whichever they are on, and
`<Esc>`/`<Enter>` walk between focus levels.

## Focus levels

```text
cell editor  --<Esc>-->  cell list  --<Esc>-->  scroll mode
             <-<Enter>--            <-<Enter>--
```

In a **cell editor** Neovim has the keys. On the **cell list** `j`/`k` step code, output, next code, and so on.
In **scroll mode** they scroll the notebook. VS Code never lets the cell list drop its focused cell, so scroll
mode is a flag in the extension rather than a real focus state, and the stale cell keeps its highlight until
`<Enter>` picks a visible one. Every side bar turns `--codium-scroll` meanwhile, so that highlight is not mistaken for
where you are.

An output the mouse clicked into holds focus itself. `j`/`k`, `za` and `<Enter>` continue from it and `<Esc>` goes
back to the cell list on it. The keybindings pass `"output"` for this, from `notebookOutputFocused`, which the
extension ignores for 300ms after its own moves because it trails behind them.

## The Neovim side

A cell's editor is Neovim's, so `<Esc>`, `za`, `zA` and `\` are mapped on the Neovim side, in `nvim/lua/custom/vscode/nbvim.lua`, which
nvim's VSCodium config requires. `<Esc>` clears a search highlight and then goes up to the cell list. `\`
calls `nbvim.top` in a cell, because `zt` reveals the line in the cell's own editor, which never scrolls inside a
notebook. `za` in a cell folds its code and goes up to the cell list, as `<S-Enter>` does, and `zA` folds every cell
and goes up as well; outside a cell both are Vim's own.

The `<leader>j` chords are mapped there too, for inside a cell, and in `keybindings/30-nbvim.jsonc` for the cell list,
where Neovim gets no keys. The cell list's are written as `space j`, so a different `mapleader` means changing those to
match. `<leader>js` splits the cell at the cursor, so it exists only in a cell.

## Commands

| Command             | Argument                      | Does                                          |
| ------------------- | ----------------------------- | --------------------------------------------- |
| `nbvim.down`, `.up` | `"output"` when in one        | Step to the next or previous stop, or scroll. |
| `nbvim.fold`        | `output`/`editor` when in one | Fold or unfold what `j`/`k` are on.           |
| `nbvim.foldAll`     | `"editor"` from a cell        | Fold every cell's code and its outputs.       |
| `nbvim.enter`       | `"output"` when in one        | Go down a focus level.                        |
| `nbvim.escape`      | `container`/`output`/`editor` | Go up a focus level, from the level named.    |
| `nbvim.topCell`     | `"output"` when in one        | Scroll what `j`/`k` are on to the top.        |
| `nbvim.top`         | `line`, `scrolloff`           | Scroll a cell editor's line to the top.       |

`nbvim.runCell`, `nbvim.foldCode`, `nbvim.unfoldCode` and `nbvim.clearOutputs` are the buttons in the cell toolbar.

## Moving and folding

`j`/`k` never move focus into an output. Outputs live in a webview that confirms focus by a late message, after
which VS Code moves focus back to that output even when `j`/`k` have moved on. So focus stays on the cell list and
the extension keeps the position itself, in the item `nerdninja420.neovim-codium.position`, as
`<cell> <code|output>`. `window/nbvim-bars.js` turns that into the row class the side bar CSS keys on. Cell and part
travel in one label, because the selection and the status bar reach the window separately, and pairing VS Code's
focused row with the part lit the wrong part for a frame on every move between cells.

`window/nbvim-act.js` takes requests through `nerdninja420.neovim-codium.request`, as `<seq> <verb> <args...>`,
where `seq` makes a repeated request a new label. The API reveals whole cells and has no geometry, and the list has
no scrolling API in the DOM either, so it scrolls with synthetic wheel events that also move sideways, which VS Code
applies at once instead of smoothing them like a mouse wheel. Whether a part is folded is known only in the window,
so `za` clicks the part's side bar, which toggles it.

`zA` (and `foldOnOpen`) folds the outputs of the cells that have any and unfolds the others. A folded output keeps a
28px row even when empty, and under the Interactive Window kernel ([iw](iw.md)) every output is. For the same
reason an output that is cleared while folded is unfolded. Under that kernel outputs are hidden altogether, and
`j`/`k` step from code to code.

Every scroll is made after a frame is painted, not inside one: VS Code redraws a cell's editor at the next animation
frame, and a scroll made inside one shows the list a frame ahead of the editor.

`j`, `k` and `za` run one at a time in a queue, so a fast `jza` folds where `j` went.

## Limits

Keys typed inside a nested iframe, like a 3D graph, never reach VSCodium: notebook webviews drop re-sent untrusted
key events.

A cell taller than the screen gets an editor cut to the screen, which VS Code moves along a frame late. `\` measures
the cursor once, at rest, and jumps to that spot; measuring during a scroll chases the late drawing.
