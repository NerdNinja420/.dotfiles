# lualine

lualine in the status bar: mode, branch and diff, file on the left; language servers, progress and location on the
right. Every other item in the bar is hidden.

## The sections

| Section  | Item id               | Shows                                                         |
| -------- | --------------------- | ------------------------------------------------------------- |
| mode     | `lualine.mode-<kind>` | `NORMAL`, `INSERT`, `VISUAL`, `V-LINE`, `REPLACE`, and so on. |
| branch   | `lualine.branch`      | The branch, then `+added ~changed -removed` lines.            |
| file     | `lualine.file`        | The file's name, with `[+]` when modified.                    |
| lsp      | `lualine.lsp`         | The language extensions active for the file.                  |
| progress | `lualine.progress`    | `Top`, `Bot`, or a percentage.                                |
| location | `lualine.location`    | `line:column`.                                                |

The sections show only while an editor is on screen. Item ids take the extension's id in front, so
`lualine.branch` is `nerdninja420.neovim-codium.lualine.branch` in the DOM, and `css/30-lualine.css` styles the bar
by those ids.

There is one mode item per colour, since CSS can tell items apart by id and not by their text.

The branch and diff come from `git` run in the file's folder, as Neovim does, because the git extension misses
repositories above the workspace. The diff counts `git diff -U0` hunks the way gitsigns reports them.

No API lists another extension's language servers, so `lsp` shows the active extensions that start for the file's
language, which is where those servers run, minus the Python ones that run none.

## The mode

vscode-neovim keeps the mode to itself, so Neovim sends it, from the `ModeChanged` autocmd in
`nvim/lua/custom/vscode/lualine.lua`, which nvim's VSCodium config requires.

| Command        | Argument                         | Does                |
| -------------- | -------------------------------- | ------------------- |
| `lualine.mode` | The mode, from `nvim_get_mode()` | Show it in the bar. |

## Fitting the bar to the editor

The status bar spans the window below the floating cards, while lualine belongs to a window. `window/lualine-offset.js`
measures the editor card, which CSS cannot, and sets `--lualine-left`, `--lualine-right`, `--lualine-lift` and
`--lualine-height`, so the stylesheet can lift the bar into the card as its bottom row and extend the sidebar card
down beside it. It also stacks collapsed panes on the icon row, since VSCodium gives each a fixed slot taller than
its header.

`data-lualine-card` on the root says where the bar went:

| Value    | When                    | Where the bar is                                    |
| -------- | ----------------------- | --------------------------------------------------- |
| `editor` | The panel is closed     | Under the editor card, in the status bar's own row. |
| `inset`  | The panel is open below | Inside the editor card's bottom edge.               |
| `panel`  | The panel is maximized  | Under the panel, as the editor is hidden.           |
